package com.unimanager.backend.service;

import com.unimanager.backend.dto.*;
import com.unimanager.backend.model.User;
import com.unimanager.backend.model.UserRole;
import com.unimanager.backend.model.UserSession;
import com.unimanager.backend.repository.UserMongoRepository;
import com.unimanager.backend.repository.UserSessionMongoRepository;
import com.unimanager.backend.security.JwtService;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;

import java.security.SecureRandom;
import java.time.Duration;
import java.time.Instant;
import java.util.*;

@Service
public class AuthService {

    private static final int MAX_FAILED_ATTEMPTS = 5;
    private static final Duration LOCK_DURATION = Duration.ofMinutes(5);
    private static final Duration OTP_VALIDITY = Duration.ofMinutes(15);

    private final UserMongoRepository userRepository;
    private final UserSessionMongoRepository sessionRepository;
    private final PasswordEncoder passwordEncoder;
    private final JwtService jwtService;
    private final EmailService emailService;
    private final TotpService totpService;
    private final AuditLogService auditLogService;
    private final boolean exposeDevCodes;
    private final SecureRandom secureRandom = new SecureRandom();

    public AuthService(
            UserMongoRepository userRepository,
            UserSessionMongoRepository sessionRepository,
            PasswordEncoder passwordEncoder,
            JwtService jwtService,
            EmailService emailService,
            TotpService totpService,
            AuditLogService auditLogService,
            @Value("${app.auth.expose-dev-codes:true}") boolean exposeDevCodes
    ) {
        this.userRepository = userRepository;
        this.sessionRepository = sessionRepository;
        this.passwordEncoder = passwordEncoder;
        this.jwtService = jwtService;
        this.emailService = emailService;
        this.totpService = totpService;
        this.auditLogService = auditLogService;
        this.exposeDevCodes = exposeDevCodes;
    }

    public AuthResponse login(LoginRequest request, String deviceLabel) {
        String cleanEmail = request.getEmail().trim().toLowerCase();
        User user = userRepository.findByEmailIgnoreCase(cleanEmail)
                .orElseThrow(() -> {
                    auditLogService.log("LOGIN_FAILED", cleanEmail, cleanEmail, "Email inconnu");
                    return new IllegalArgumentException("Email ou mot de passe incorrect.");
                });

        if (!user.isActive()) {
            auditLogService.log("LOGIN_FAILED", cleanEmail, cleanEmail, "Compte désactivé");
            throw new IllegalArgumentException("Ce compte est désactivé. Contactez l'administrateur.");
        }

        if (user.isLocked()) {
            long secondsLeft = Duration.between(Instant.now(), user.getLockedUntil()).getSeconds();
            long minutesLeft = Math.max(1, (secondsLeft + 59) / 60);
            throw new IllegalArgumentException(
                    "Compte temporairement verrouillé après plusieurs tentatives. Réessayez dans " + minutesLeft + " min."
            );
        }

        if (!passwordEncoder.matches(request.getPassword(), user.getPassword())) {
            int attempts = user.getFailedLoginAttempts() + 1;
            user.setFailedLoginAttempts(attempts);
            if (attempts >= MAX_FAILED_ATTEMPTS) {
                user.setLockedUntil(Instant.now().plus(LOCK_DURATION));
                user.setFailedLoginAttempts(0);
                userRepository.save(user);
                auditLogService.log("ACCOUNT_LOCKED", cleanEmail, cleanEmail, "Verrouillé 5 min après 5 échecs");
                throw new IllegalArgumentException(
                        "Trop de tentatives échouées. Compte verrouillé pendant 5 minutes."
                );
            }
            userRepository.save(user);
            auditLogService.log("LOGIN_FAILED", cleanEmail, cleanEmail, "Mot de passe incorrect (" + attempts + "/5)");
            throw new IllegalArgumentException("Email ou mot de passe incorrect.");
        }

        user.setFailedLoginAttempts(0);
        user.setLockedUntil(null);

        if (!user.isEmailVerified()) {
            String code = generateSixDigitCode();
            user.setVerificationCode(code);
            user.setVerificationCodeExpiresAt(Instant.now().plus(OTP_VALIDITY));
            user = userRepository.save(user);
            emailService.sendVerificationCode(cleanEmail, user.getPrenom() + " " + user.getNom(), code);
            return AuthResponse.pendingVerification(
                    user,
                    exposeDevCodes ? code : null,
                    "Votre adresse email n'est pas encore vérifiée. Un code à 6 chiffres a été envoyé."
            );
        }

        if (user.isTwoFactorEnabled()) {
            userRepository.save(user);
            return AuthResponse.pendingTwoFactor(
                    user,
                    "Authentification à 2 facteurs requise. Saisissez le code à 6 chiffres."
            );
        }

        return issueSessionTokens(user, deviceLabel);
    }

    public AuthResponse verifyTwoFactorLogin(String email, String code, String deviceLabel) {
        String cleanEmail = email.trim().toLowerCase();
        User user = userRepository.findByEmailIgnoreCase(cleanEmail)
                .orElseThrow(() -> new IllegalArgumentException("Compte introuvable."));

        if (!user.isTwoFactorEnabled() || !totpService.verifyCode(user.getTwoFactorSecret(), code)) {
            auditLogService.log("LOGIN_FAILED", cleanEmail, cleanEmail, "Code 2FA TOTP invalide");
            throw new IllegalArgumentException("Code d'authentification 2FA invalide.");
        }

        return issueSessionTokens(user, deviceLabel);
    }

    public AuthResponse refreshToken(String refreshToken, String deviceLabel) {
        if (refreshToken == null || !jwtService.isTokenValid(refreshToken)
                || !"REFRESH".equals(jwtService.extractTokenType(refreshToken))) {
            throw new IllegalArgumentException("Refresh token invalide ou expiré.");
        }

        String email = jwtService.extractEmail(refreshToken);
        Integer tokenVersion = jwtService.extractTokenVersion(refreshToken);
        User user = getCurrentUser(email);

        if (!user.isActive() || (tokenVersion != null && !tokenVersion.equals(user.getTokenVersion()))) {
            throw new IllegalArgumentException("Session révoquée. Veuillez vous reconnecter.");
        }

        String sessionId = jwtService.extractSessionId(refreshToken);
        if (sessionId == null || sessionId.isBlank()) {
            sessionId = UUID.randomUUID().toString();
            sessionRepository.save(new UserSession(sessionId, user.getEmail(), deviceLabel));
        }

        String newAccess = jwtService.generateToken(user, sessionId);
        String newRefresh = jwtService.generateRefreshToken(user, sessionId);
        return AuthResponse.withTokens(newAccess, newRefresh, jwtService.getExpirationMs(), user);
    }

    public AuthResponse register(RegisterRequest request) {
        String cleanEmail = request.getEmail().trim().toLowerCase();
        if (userRepository.existsByEmailIgnoreCase(cleanEmail)) {
            throw new IllegalArgumentException("Un compte existe déjà avec l'adresse email : " + cleanEmail);
        }

        String code = generateSixDigitCode();

        User user = new User();
        user.setNom(request.getNom().trim());
        user.setPrenom(request.getPrenom().trim());
        user.setEmail(cleanEmail);
        user.setPassword(passwordEncoder.encode(request.getPassword()));
        user.setRole(request.getRole() != null ? request.getRole() : UserRole.ETUDIANT);
        user.setTelephone(request.getTelephone());
        user.setDepartement(request.getDepartement());
        user.setMatricule(request.getMatricule());
        user.setActive(true);
        user.setEmailVerified(false);
        user.setVerificationCode(code);
        user.setVerificationCodeExpiresAt(Instant.now().plus(OTP_VALIDITY));
        user.setCreatedAt(Instant.now());

        user = userRepository.save(user);
        emailService.sendVerificationCode(cleanEmail, user.getPrenom() + " " + user.getNom(), code);
        auditLogService.log("USER_REGISTERED", cleanEmail, cleanEmail, "Rôle : " + user.getRole());

        return AuthResponse.pendingVerification(
                user,
                exposeDevCodes ? code : null,
                "Compte créé ! Veuillez saisir le code de vérification à 6 chiffres."
        );
    }

    public AuthResponse verifyEmail(VerifyEmailRequest request, String deviceLabel) {
        String cleanEmail = request.getEmail().trim().toLowerCase();
        User user = userRepository.findByEmailIgnoreCase(cleanEmail)
                .orElseThrow(() -> new IllegalArgumentException("Aucun compte trouvé pour cet email."));

        if (user.isEmailVerified()) {
            return issueSessionTokens(user, deviceLabel);
        }

        if (user.getVerificationCode() == null || user.getVerificationCodeExpiresAt() == null) {
            throw new IllegalArgumentException("Aucun code de vérification actif. Demandez un nouveau code.");
        }

        if (user.getVerificationCodeExpiresAt().isBefore(Instant.now())) {
            throw new IllegalArgumentException("Ce code a expiré. Veuillez demander un nouveau code.");
        }

        if (!user.getVerificationCode().equals(request.getCode().trim())) {
            throw new IllegalArgumentException("Code de vérification invalide.");
        }

        user.setEmailVerified(true);
        user.setVerificationCode(null);
        user.setVerificationCodeExpiresAt(null);
        user = userRepository.save(user);
        auditLogService.log("EMAIL_VERIFIED", cleanEmail, cleanEmail, "Email vérifié par code OTP");

        return issueSessionTokens(user, deviceLabel);
    }

    public Map<String, String> resendVerificationCode(String email) {
        String cleanEmail = email.trim().toLowerCase();
        User user = userRepository.findByEmailIgnoreCase(cleanEmail)
                .orElseThrow(() -> new IllegalArgumentException("Aucun compte trouvé pour cet email."));

        if (user.isEmailVerified()) {
            throw new IllegalArgumentException("Cet email est déjà vérifié.");
        }

        String code = generateSixDigitCode();
        user.setVerificationCode(code);
        user.setVerificationCodeExpiresAt(Instant.now().plus(OTP_VALIDITY));
        userRepository.save(user);

        emailService.sendVerificationCode(cleanEmail, user.getPrenom() + " " + user.getNom(), code);
        Map<String, String> res = new HashMap<>();
        res.put("message", "Un nouveau code de vérification a été envoyé.");
        if (exposeDevCodes) {
            res.put("devVerificationCode", code);
        }
        return res;
    }

    public Map<String, String> forgotPassword(String email) {
        String cleanEmail = email.trim().toLowerCase();
        User user = userRepository.findByEmailIgnoreCase(cleanEmail)
                .orElseThrow(() -> new IllegalArgumentException("Aucun compte associé à cette adresse email."));

        String code = generateSixDigitCode();
        user.setResetPasswordCode(code);
        user.setResetPasswordCodeExpiresAt(Instant.now().plus(OTP_VALIDITY));
        userRepository.save(user);

        emailService.sendPasswordResetCode(cleanEmail, user.getPrenom() + " " + user.getNom(), code);
        auditLogService.log("PASSWORD_RESET_REQUESTED", cleanEmail, cleanEmail, "Code de réinitialisation généré");

        Map<String, String> res = new HashMap<>();
        res.put("message", "Un code de réinitialisation à 6 chiffres a été envoyé.");
        if (exposeDevCodes) {
            res.put("devResetCode", code);
        }
        return res;
    }

    public void resetPassword(ResetPasswordRequest request) {
        String cleanEmail = request.getEmail().trim().toLowerCase();
        User user = userRepository.findByEmailIgnoreCase(cleanEmail)
                .orElseThrow(() -> new IllegalArgumentException("Aucun compte associé à cette adresse email."));

        if (user.getResetPasswordCode() == null || user.getResetPasswordCodeExpiresAt() == null) {
            throw new IllegalArgumentException("Aucune demande de réinitialisation en cours.");
        }

        if (user.getResetPasswordCodeExpiresAt().isBefore(Instant.now())) {
            throw new IllegalArgumentException("Ce code a expiré. Demandez un nouveau code.");
        }

        if (!user.getResetPasswordCode().equals(request.getCode().trim())) {
            throw new IllegalArgumentException("Code de réinitialisation invalide.");
        }

        user.setPassword(passwordEncoder.encode(request.getNewPassword()));
        user.setResetPasswordCode(null);
        user.setResetPasswordCodeExpiresAt(null);
        user.setFailedLoginAttempts(0);
        user.setLockedUntil(null);
        user.setMustChangePassword(false);
        userRepository.save(user);
        auditLogService.log("PASSWORD_RESET", cleanEmail, cleanEmail, "Mot de passe réinitialisé");
    }

    public Map<String, String> setupTwoFactor(String email) {
        User user = getCurrentUser(email);
        String secret = totpService.generateSecret();
        user.setTwoFactorSecret(secret);
        userRepository.save(user);
        String uri = totpService.buildOtpAuthUri(user.getEmail(), secret);
        return Map.of("secret", secret, "otpauthUri", uri);
    }

    public User enableTwoFactor(String email, String code) {
        User user = getCurrentUser(email);
        if (!totpService.verifyCode(user.getTwoFactorSecret(), code)) {
            throw new IllegalArgumentException("Code TOTP invalide. Vérifiez votre application Authenticator.");
        }
        user.setTwoFactorEnabled(true);
        User saved = userRepository.save(user);
        auditLogService.log("TWO_FACTOR_ENABLED", email, email, "2FA TOTP activé");
        return saved;
    }

    public User disableTwoFactor(String email) {
        User user = getCurrentUser(email);
        user.setTwoFactorEnabled(false);
        user.setTwoFactorSecret(null);
        User saved = userRepository.save(user);
        auditLogService.log("TWO_FACTOR_DISABLED", email, email, "2FA TOTP désactivé");
        return saved;
    }

    public List<UserSession> getActiveSessions(String email) {
        return sessionRepository.findByUserEmailIgnoreCaseAndRevokedFalseOrderByLastActiveAtDesc(email);
    }

    public void revokeSession(String email, String sessionId) {
        UserSession session = sessionRepository.findById(sessionId)
                .orElseThrow(() -> new IllegalArgumentException("Session introuvable."));
        if (!session.getUserEmail().equalsIgnoreCase(email)) {
            throw new IllegalArgumentException("Accès non autorisé à cette session.");
        }
        session.setRevoked(true);
        sessionRepository.save(session);
        auditLogService.log("SESSION_REVOKED", email, email, "Session révoquée : " + session.getDeviceLabel());
    }

    public void revokeAllSessions(String email) {
        User user = getCurrentUser(email);
        user.setTokenVersion(user.getTokenVersion() + 1);
        userRepository.save(user);

        List<UserSession> sessions = sessionRepository.findByUserEmailIgnoreCaseAndRevokedFalseOrderByLastActiveAtDesc(email);
        sessions.forEach(s -> s.setRevoked(true));
        sessionRepository.saveAll(sessions);
        auditLogService.log("SESSION_REVOKED", email, email, "Toutes les sessions révoquées");
    }

    public User getCurrentUser(String email) {
        return userRepository.findByEmailIgnoreCase(email)
                .orElseThrow(() -> new IllegalArgumentException("Utilisateur introuvable."));
    }

    public User updateProfile(String email, UpdateProfileRequest request) {
        User user = getCurrentUser(email);
        user.setNom(request.getNom().trim());
        user.setPrenom(request.getPrenom().trim());
        user.setTelephone(request.getTelephone());
        user.setDepartement(request.getDepartement());
        return userRepository.save(user);
    }

    public User updateAvatar(String email, String avatarFileId) {
        User user = getCurrentUser(email);
        user.setAvatarFileId(avatarFileId);
        return userRepository.save(user);
    }

    public void changePassword(String email, ChangePasswordRequest request) {
        User user = getCurrentUser(email);
        if (!passwordEncoder.matches(request.getCurrentPassword(), user.getPassword())) {
            throw new IllegalArgumentException("Le mot de passe actuel est incorrect.");
        }
        user.setPassword(passwordEncoder.encode(request.getNewPassword()));
        user.setMustChangePassword(false);
        userRepository.save(user);
        auditLogService.log("PASSWORD_CHANGED", email, email, "Mot de passe modifié par l'utilisateur");
    }

    public List<User> getAllUsers(UserRole roleFilter, String query) {
        List<User> users = userRepository.findAll();

        if (roleFilter != null) {
            users = users.stream().filter(u -> u.getRole() == roleFilter).toList();
        }

        if (query != null && !query.isBlank()) {
            String q = query.trim().toLowerCase();
            users = users.stream().filter(u ->
                    (u.getNom() != null && u.getNom().toLowerCase().contains(q)) ||
                    (u.getPrenom() != null && u.getPrenom().toLowerCase().contains(q)) ||
                    (u.getEmail() != null && u.getEmail().toLowerCase().contains(q))
            ).toList();
        }

        return users.stream()
                .sorted(Comparator.comparing(User::getNom, String.CASE_INSENSITIVE_ORDER))
                .toList();
    }

    public User toggleUserActive(String userId, boolean active, String currentAdminEmail) {
        User user = userRepository.findById(userId)
                .orElseThrow(() -> new IllegalArgumentException("Compte introuvable."));
        if (user.getEmail().equalsIgnoreCase(currentAdminEmail) && !active) {
            throw new IllegalArgumentException("Vous ne pouvez pas désactiver votre propre compte administrateur.");
        }
        user.setActive(active);
        User saved = userRepository.save(user);
        auditLogService.log("USER_STATUS_CHANGED", currentAdminEmail, user.getEmail(),
                active ? "Compte activé" : "Compte désactivé");
        return saved;
    }

    public User unlockUser(String userId, String currentAdminEmail) {
        User user = userRepository.findById(userId)
                .orElseThrow(() -> new IllegalArgumentException("Compte introuvable."));
        user.setFailedLoginAttempts(0);
        user.setLockedUntil(null);
        User saved = userRepository.save(user);
        auditLogService.log("USER_UNLOCKED", currentAdminEmail, user.getEmail(), "Compte déverrouillé par Admin");
        return saved;
    }

    public User updateUserRole(String userId, UserRole newRole, String currentAdminEmail) {
        User user = userRepository.findById(userId)
                .orElseThrow(() -> new IllegalArgumentException("Compte introuvable."));
        if (user.getEmail().equalsIgnoreCase(currentAdminEmail) && newRole != UserRole.ADMIN) {
            throw new IllegalArgumentException("Vous ne pouvez pas retirer votre propre rôle administrateur.");
        }
        UserRole oldRole = user.getRole();
        user.setRole(newRole);
        User saved = userRepository.save(user);
        auditLogService.log("ROLE_CHANGED", currentAdminEmail, user.getEmail(),
                oldRole + " -> " + newRole);
        return saved;
    }

    public Map<String, Object> bulkImportUsers(List<RegisterRequest> requests, String adminEmail) {
        int created = 0;
        int skipped = 0;
        List<User> importedUsers = new ArrayList<>();

        for (RegisterRequest req : requests) {
            if (req.getEmail() == null || req.getEmail().isBlank()) {
                skipped++;
                continue;
            }
            String cleanEmail = req.getEmail().trim().toLowerCase();
            if (userRepository.existsByEmailIgnoreCase(cleanEmail)) {
                skipped++;
                continue;
            }

            User user = new User();
            user.setNom(req.getNom() != null ? req.getNom().trim() : "Nom");
            user.setPrenom(req.getPrenom() != null ? req.getPrenom().trim() : "Prénom");
            user.setEmail(cleanEmail);
            String tempPwd = (req.getPassword() != null && req.getPassword().length() >= 6)
                    ? req.getPassword()
                    : "UniTemp@2026";
            user.setPassword(passwordEncoder.encode(tempPwd));
            user.setRole(req.getRole() != null ? req.getRole() : UserRole.ETUDIANT);
            user.setDepartement(req.getDepartement());
            user.setTelephone(req.getTelephone());
            user.setMatricule(req.getMatricule());
            user.setActive(true);
            user.setEmailVerified(true);
            user.setMustChangePassword(true);
            user.setCreatedAt(Instant.now());

            importedUsers.add(userRepository.save(user));
            created++;
        }

        auditLogService.log("BULK_IMPORT", adminEmail, "multiple",
                created + " créés, " + skipped + " ignorés");
        return Map.of(
                "created", created,
                "skipped", skipped,
                "users", importedUsers
        );
    }

    public void deleteUser(String userId, String currentAdminEmail) {
        User user = userRepository.findById(userId)
                .orElseThrow(() -> new IllegalArgumentException("Compte introuvable."));
        if (user.getEmail().equalsIgnoreCase(currentAdminEmail)) {
            throw new IllegalArgumentException("Vous ne pouvez pas supprimer votre propre compte connecté.");
        }
        userRepository.deleteById(userId);
        auditLogService.log("USER_DELETED", currentAdminEmail, user.getEmail(), "Compte supprimé");
    }

    public Map<String, Long> getAuthStats() {
        return Map.of(
                "total", userRepository.count(),
                "actifs", userRepository.countByActiveTrue(),
                "admins", userRepository.countByRole(UserRole.ADMIN),
                "enseignants", userRepository.countByRole(UserRole.ENSEIGNANT),
                "scolarite", userRepository.countByRole(UserRole.SCOLARITE),
                "etudiants", userRepository.countByRole(UserRole.ETUDIANT)
        );
    }

    private AuthResponse issueSessionTokens(User user, String deviceLabel) {
        user.setLastLoginAt(Instant.now());
        user = userRepository.save(user);

        String sessionId = UUID.randomUUID().toString();
        String label = (deviceLabel != null && !deviceLabel.isBlank()) ? deviceLabel : "Navigateur / Mobile";
        sessionRepository.save(new UserSession(sessionId, user.getEmail(), label));

        String accessToken = jwtService.generateToken(user, sessionId);
        String refreshToken = jwtService.generateRefreshToken(user, sessionId);
        auditLogService.log("LOGIN_SUCCESS", user.getEmail(), user.getEmail(), "Connexion (" + label + ")");
        return AuthResponse.withTokens(accessToken, refreshToken, jwtService.getExpirationMs(), user);
    }

    private String generateSixDigitCode() {
        int number = 100000 + secureRandom.nextInt(900000);
        return String.valueOf(number);
    }
}
