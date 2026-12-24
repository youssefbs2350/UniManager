package com.unimanager.backend.controller;

import com.unimanager.backend.dto.*;
import com.unimanager.backend.model.AuditLog;
import com.unimanager.backend.model.User;
import com.unimanager.backend.model.UserRole;
import com.unimanager.backend.model.UserSession;
import com.unimanager.backend.service.AuditLogService;
import com.unimanager.backend.service.AuthService;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/auth")
@CrossOrigin(origins = "*")
public class AuthController {

    private final AuthService authService;
    private final AuditLogService auditLogService;

    public AuthController(AuthService authService, AuditLogService auditLogService) {
        this.authService = authService;
        this.auditLogService = auditLogService;
    }

    @PostMapping("/login")
    public ResponseEntity<AuthResponse> login(
            @Valid @RequestBody LoginRequest request,
            @RequestHeader(value = "X-Device-Name", required = false) String deviceLabel
    ) {
        return ResponseEntity.ok(authService.login(request, deviceLabel));
    }

    @PostMapping("/register")
    public ResponseEntity<AuthResponse> register(@Valid @RequestBody RegisterRequest request) {
        return ResponseEntity.status(HttpStatus.CREATED).body(authService.register(request));
    }

    @PostMapping("/verify-email")
    public ResponseEntity<AuthResponse> verifyEmail(
            @Valid @RequestBody VerifyEmailRequest request,
            @RequestHeader(value = "X-Device-Name", required = false) String deviceLabel
    ) {
        return ResponseEntity.ok(authService.verifyEmail(request, deviceLabel));
    }

    @PostMapping("/resend-verification")
    public ResponseEntity<Map<String, String>> resendVerification(@Valid @RequestBody EmailOnlyRequest request) {
        return ResponseEntity.ok(authService.resendVerificationCode(request.getEmail()));
    }

    @PostMapping("/forgot-password")
    public ResponseEntity<Map<String, String>> forgotPassword(@Valid @RequestBody EmailOnlyRequest request) {
        return ResponseEntity.ok(authService.forgotPassword(request.getEmail()));
    }

    @PostMapping("/reset-password")
    public ResponseEntity<Map<String, String>> resetPassword(@Valid @RequestBody ResetPasswordRequest request) {
        authService.resetPassword(request);
        return ResponseEntity.ok(Map.of("message", "Mot de passe réinitialisé avec succès."));
    }

    @PostMapping("/refresh")
    public ResponseEntity<AuthResponse> refresh(
            @RequestBody Map<String, String> payload,
            @RequestHeader(value = "X-Device-Name", required = false) String deviceLabel
    ) {
        return ResponseEntity.ok(authService.refreshToken(payload.get("refreshToken"), deviceLabel));
    }

    @PostMapping("/2fa/verify-login")
    public ResponseEntity<AuthResponse> verifyTwoFactorLogin(
            @Valid @RequestBody VerifyEmailRequest request,
            @RequestHeader(value = "X-Device-Name", required = false) String deviceLabel
    ) {
        return ResponseEntity.ok(authService.verifyTwoFactorLogin(request.getEmail(), request.getCode(), deviceLabel));
    }

    @PostMapping("/2fa/setup")
    public ResponseEntity<Map<String, String>> setupTwoFactor(Authentication authentication) {
        return ResponseEntity.ok(authService.setupTwoFactor(authentication.getName()));
    }

    @PostMapping("/2fa/enable")
    public ResponseEntity<User> enableTwoFactor(
            Authentication authentication,
            @RequestBody Map<String, String> payload
    ) {
        return ResponseEntity.ok(authService.enableTwoFactor(authentication.getName(), payload.get("code")));
    }

    @PostMapping("/2fa/disable")
    public ResponseEntity<User> disableTwoFactor(Authentication authentication) {
        return ResponseEntity.ok(authService.disableTwoFactor(authentication.getName()));
    }

    @GetMapping("/sessions")
    public ResponseEntity<List<UserSession>> getSessions(Authentication authentication) {
        return ResponseEntity.ok(authService.getActiveSessions(authentication.getName()));
    }

    @DeleteMapping("/sessions/{id}")
    public ResponseEntity<Void> revokeSession(Authentication authentication, @PathVariable String id) {
        authService.revokeSession(authentication.getName(), id);
        return ResponseEntity.noContent().build();
    }

    @PostMapping("/sessions/revoke-all")
    public ResponseEntity<Map<String, String>> revokeAllSessions(Authentication authentication) {
        authService.revokeAllSessions(authentication.getName());
        return ResponseEntity.ok(Map.of("message", "Toutes les sessions ont été déconnectées."));
    }

    @GetMapping("/me")
    public ResponseEntity<User> getCurrentUser(Authentication authentication) {
        return ResponseEntity.ok(authService.getCurrentUser(authentication.getName()));
    }

    @PutMapping("/profile")
    public ResponseEntity<User> updateProfile(
            Authentication authentication,
            @Valid @RequestBody UpdateProfileRequest request
    ) {
        return ResponseEntity.ok(authService.updateProfile(authentication.getName(), request));
    }

    @PatchMapping("/profile/avatar")
    public ResponseEntity<User> updateAvatar(
            Authentication authentication,
            @RequestBody Map<String, String> payload
    ) {
        return ResponseEntity.ok(authService.updateAvatar(authentication.getName(), payload.get("avatarFileId")));
    }

    @PostMapping("/change-password")
    public ResponseEntity<Map<String, String>> changePassword(
            Authentication authentication,
            @Valid @RequestBody ChangePasswordRequest request
    ) {
        authService.changePassword(authentication.getName(), request);
        return ResponseEntity.ok(Map.of("message", "Mot de passe modifié avec succès."));
    }

    @GetMapping("/users")
    public ResponseEntity<List<User>> getAllUsers(
            @RequestParam(required = false) UserRole role,
            @RequestParam(required = false) String query
    ) {
        return ResponseEntity.ok(authService.getAllUsers(role, query));
    }

    @PatchMapping("/users/{id}/status")
    public ResponseEntity<User> toggleUserStatus(
            @PathVariable String id,
            @RequestBody Map<String, Boolean> payload,
            Authentication authentication
    ) {
        boolean active = Boolean.TRUE.equals(payload.get("active"));
        return ResponseEntity.ok(authService.toggleUserActive(id, active, authentication.getName()));
    }

    @PostMapping("/users/{id}/unlock")
    public ResponseEntity<User> unlockUser(@PathVariable String id, Authentication authentication) {
        return ResponseEntity.ok(authService.unlockUser(id, authentication.getName()));
    }

    @PatchMapping("/users/{id}/role")
    public ResponseEntity<User> updateUserRole(
            @PathVariable String id,
            @RequestBody Map<String, String> payload,
            Authentication authentication
    ) {
        String roleStr = payload.get("role");
        if (roleStr == null) {
            throw new IllegalArgumentException("Le champ 'role' est requis.");
        }
        UserRole newRole = UserRole.valueOf(roleStr.toUpperCase());
        return ResponseEntity.ok(authService.updateUserRole(id, newRole, authentication.getName()));
    }

    @PostMapping("/users/bulk-import")
    public ResponseEntity<Map<String, Object>> bulkImport(
            @RequestBody List<RegisterRequest> requests,
            Authentication authentication
    ) {
        return ResponseEntity.ok(authService.bulkImportUsers(requests, authentication.getName()));
    }

    @DeleteMapping("/users/{id}")
    public ResponseEntity<Void> deleteUser(@PathVariable String id, Authentication authentication) {
        authService.deleteUser(id, authentication.getName());
        return ResponseEntity.noContent().build();
    }

    @GetMapping("/stats")
    public ResponseEntity<Map<String, Long>> getAuthStats() {
        return ResponseEntity.ok(authService.getAuthStats());
    }

    @GetMapping("/audit-logs")
    public ResponseEntity<List<AuditLog>> getAuditLogs(
            @RequestParam(required = false) String action,
            @RequestParam(required = false) String query
    ) {
        return ResponseEntity.ok(auditLogService.getRecentLogs(action, query));
    }
}
