import 'dart:math';
import 'package:flutter/foundation.dart';
import '../models/auth_user_model.dart';
import '../models/module5_models.dart';
import 'api_config.dart';
import 'auth_api_service.dart';
import 'session_storage.dart';
import 'student_api_service.dart';
import 'student_repository.dart';
import 'user_session_controller.dart' as session;

class AuthFlowResult {
  final bool requiresVerification;
  final bool requiresTwoFactor;
  final bool mustChangePassword;
  final String? devCode;
  final String? message;

  const AuthFlowResult({
    this.requiresVerification = false,
    this.requiresTwoFactor = false,
    this.mustChangePassword = false,
    this.devCode,
    this.message,
  });
}

class AuthRepository extends ChangeNotifier {
  static final AuthRepository _instance = AuthRepository._internal();
  factory AuthRepository() => _instance;

  final AuthApiService _api = AuthApiService();
  final Random _random = Random();

  AuthRepository._internal() {
    _api.onUnauthorized = () {
      logout();
    };
    _initSeedData();
  }

  AuthUser? _currentUser;
  String? _token;
  String? _refreshToken;
  bool _isLoading = false;
  bool _isOfflineSession = false;
  String? _rememberedEmail;
  String? _appPin;

  final List<AuthUser> _users = [];
  final List<Filiere> _filieres = [];
  final List<AuditLogEntry> _auditLogs = [];
  final List<UserSessionInfo> _sessions = [];

  final Map<String, String> _offlinePasswords = {};
  final Map<String, String> _offlineVerificationCodes = {};
  final Map<String, String> _offlineResetCodes = {};
  final Map<String, int> _offlineFailedAttempts = {};

  AuthUser? get currentUser => _currentUser;
  String? get token => _token;
  String? get refreshToken => _refreshToken;
  bool get isAuthenticated => _currentUser != null && _token != null;
  bool get isAdmin => _currentUser?.role == UserRole.admin;
  bool get isScolariteOrAdmin =>
      _currentUser?.role == UserRole.admin ||
      _currentUser?.role == UserRole.scolarite;
  bool get isLoading => _isLoading;
  bool get isOfflineSession => _isOfflineSession;
  String? get rememberedEmail => _rememberedEmail;
  bool get hasAppPin => _appPin != null && _appPin!.isNotEmpty;

  List<AuthUser> get users => List.unmodifiable(_users);
  List<Filiere> get filieres => List.unmodifiable(_filieres);
  List<AuditLogEntry> get auditLogs => List.unmodifiable(_auditLogs);
  List<UserSessionInfo> get sessions => List.unmodifiable(_sessions);

  int get totalUsersCount => _users.length;
  int get activeUsersCount => _users.where((u) => u.active).length;
  int get adminCount => _users.where((u) => u.role == UserRole.admin).length;
  int get studentUsersCount =>
      _users.where((u) => u.role == UserRole.etudiant).length;

  void _initSeedData() {
    _users.clear();
    _filieres.clear();
    _auditLogs.clear();
    _sessions.clear();
    _offlinePasswords.clear();
    _offlineVerificationCodes.clear();
    _offlineResetCodes.clear();
    _offlineFailedAttempts.clear();

    final seedUsers = [
      (
        AuthUser(
          id: 'usr_01',
          nom: 'Admin',
          prenom: 'Amani',
          email: 'admin@unimanager.edu',
          role: UserRole.admin,
          telephone: '+212 6 00 11 22 33',
          departement: 'Direction Générale & SI',
          active: true,
          emailVerified: true,
          createdAt: DateTime(2025, 9, 1),
          lastLoginAt: DateTime.now(),
        ),
        'Admin@2026',
      ),
      (
        AuthUser(
          id: 'usr_02',
          nom: 'Mansour',
          prenom: 'Chaima',
          email: 'prof.chaima@unimanager.edu',
          role: UserRole.enseignant,
          telephone: '+212 6 11 22 33 44',
          departement: 'Génie Logiciel',
          active: true,
          emailVerified: true,
          createdAt: DateTime(2025, 9, 5),
        ),
        'Prof@2026',
      ),
      (
        AuthUser(
          id: 'usr_03',
          nom: 'Haddad',
          prenom: 'Sami',
          email: 'scolarite@unimanager.edu',
          role: UserRole.scolarite,
          telephone: '+212 6 22 33 44 55',
          departement: 'Service Scolarité',
          active: true,
          emailVerified: true,
          createdAt: DateTime(2025, 9, 6),
        ),
        'Scol@2026',
      ),
      (
        AuthUser(
          id: 'usr_04',
          nom: 'Benali',
          prenom: 'Yasmine',
          email: 'yasmine.benali@unimanager.edu',
          role: UserRole.etudiant,
          telephone: '+212 6 12 34 56 78',
          departement: 'Génie Logiciel',
          matricule: 'INIT_GL_F_0001',
          active: true,
          emailVerified: true,
          createdAt: DateTime(2025, 9, 10),
        ),
        'Etud@2026',
      ),
      (
        AuthUser(
          id: 'usr_05',
          nom: 'El Amrani',
          prenom: 'Karim',
          email: 'karim.elamrani@unimanager.edu',
          role: UserRole.etudiant,
          telephone: '+212 6 98 76 54 32',
          departement: 'Intelligence Artificielle & Data',
          matricule: 'ALT_IAD_M_0002',
          active: true,
          emailVerified: true,
          createdAt: DateTime(2025, 9, 10),
        ),
        'Etud@2026',
      ),
      (
        AuthUser(
          id: 'usr_06',
          nom: 'Tazi',
          prenom: 'Salma',
          email: 'salma.tazi@unimanager.edu',
          role: UserRole.etudiant,
          telephone: '+212 6 55 44 33 22',
          departement: 'Systèmes & Réseaux Informatiques',
          matricule: 'INIT_SRI_F_0003',
          active: true,
          emailVerified: true,
          createdAt: DateTime(2025, 9, 10),
        ),
        'Etud@2026',
      ),
      (
        AuthUser(
          id: 'usr_07',
          nom: 'Mansouri',
          prenom: 'Omar',
          email: 'omar.mansouri@unimanager.edu',
          role: UserRole.etudiant,
          telephone: '+212 6 22 11 00 99',
          departement: 'Cybersécurité',
          matricule: 'ALT_CYBER_M_0004',
          active: true,
          emailVerified: true,
          createdAt: DateTime(2025, 9, 10),
        ),
        'Etud@2026',
      ),
      (
        AuthUser(
          id: 'usr_08',
          nom: 'Chraibi',
          prenom: 'Mehdi',
          email: 'mehdi.chraibi@unimanager.edu',
          role: UserRole.etudiant,
          telephone: '+212 6 77 88 99 00',
          departement: 'Génie Logiciel',
          matricule: 'INIT_GL_M_0005',
          active: true,
          emailVerified: true,
          createdAt: DateTime(2025, 9, 10),
        ),
        'Etud@2026',
      ),
      (
        AuthUser(
          id: 'usr_09',
          nom: 'Berrada',
          prenom: 'Amina',
          email: 'amina.berrada@unimanager.edu',
          role: UserRole.etudiant,
          telephone: '+212 6 43 21 87 65',
          departement: 'Management des SI',
          matricule: 'ALT_MSI_F_0006',
          active: true,
          emailVerified: true,
          createdAt: DateTime(2025, 9, 10),
        ),
        'Etud@2026',
      ),
      (
        AuthUser(
          id: 'usr_10',
          nom: 'Ben Salem',
          prenom: 'Nadia',
          email: 'nadia.bensalem@unimanager.edu',
          role: UserRole.enseignant,
          telephone: '+216 22 410 890',
          departement: 'Génie Logiciel',
          matricule: 'ENS_GL_PERM_0001',
          active: true,
          emailVerified: true,
          createdAt: DateTime(2025, 9, 5),
        ),
        'Prof@2026',
      ),
      (
        AuthUser(
          id: 'usr_11',
          nom: 'Khelifi',
          prenom: 'Mehdi',
          email: 'mehdi.khelifi@unimanager.edu',
          role: UserRole.enseignant,
          telephone: '+216 54 128 334',
          departement: 'Intelligence Artificielle & Data',
          matricule: 'ENS_IAD_PERM_0002',
          active: true,
          emailVerified: true,
          createdAt: DateTime(2025, 9, 5),
        ),
        'Prof@2026',
      ),
      (
        AuthUser(
          id: 'usr_12',
          nom: 'Gharbi',
          prenom: 'Sonia',
          email: 'sonia.gharbi@unimanager.edu',
          role: UserRole.enseignant,
          telephone: '+216 98 765 112',
          departement: 'Systèmes & Réseaux Informatiques',
          matricule: 'ENS_SRI_PERM_0003',
          active: true,
          emailVerified: true,
          createdAt: DateTime(2025, 9, 5),
        ),
        'Prof@2026',
      ),
      (
        AuthUser(
          id: 'usr_13',
          nom: 'Trabelsi',
          prenom: 'Yassine',
          email: 'yassine.trabelsi@unimanager.edu',
          role: UserRole.enseignant,
          telephone: '+216 29 551 774',
          departement: 'Cybersécurité',
          matricule: 'ENS_CYB_VAC_0004',
          active: true,
          emailVerified: true,
          createdAt: DateTime(2025, 9, 5),
        ),
        'Prof@2026',
      ),
      (
        AuthUser(
          id: 'usr_14',
          nom: 'Haddad',
          prenom: 'Ines',
          email: 'ines.haddad@unimanager.edu',
          role: UserRole.enseignant,
          telephone: '+216 51 890 442',
          departement: 'Génie Logiciel',
          matricule: 'ENS_GL_CONT_0005',
          active: true,
          emailVerified: true,
          createdAt: DateTime(2025, 9, 5),
        ),
        'Prof@2026',
      ),
      (
        AuthUser(
          id: 'usr_15',
          nom: 'Bouazizi',
          prenom: 'Rami',
          email: 'rami.bouazizi@unimanager.edu',
          role: UserRole.enseignant,
          telephone: '+216 97 320 651',
          departement: 'Management des SI',
          matricule: 'ENS_MSI_PERM_0006',
          active: true,
          emailVerified: true,
          createdAt: DateTime(2025, 9, 5),
        ),
        'Prof@2026',
      ),
    ];

    for (final (user, pwd) in seedUsers) {
      _users.add(user);
      _offlinePasswords[user.email.toLowerCase()] = pwd;
    }

    _filieres.addAll(const [
      Filiere(
        id: 'fil_01',
        code: 'GL',
        nom: 'Génie Logiciel',
        departement: 'Informatique & Génie Logiciel',
        dureeAnnees: 3,
        responsable: 'Pr. Chaima Mansour',
      ),
      Filiere(
        id: 'fil_02',
        code: 'IAD',
        nom: 'Intelligence Artificielle & Data',
        departement: 'Data Science & IA',
        dureeAnnees: 2,
        responsable: 'Pr. Karim Alami',
      ),
      Filiere(
        id: 'fil_03',
        code: 'SRI',
        nom: 'Systèmes & Réseaux Informatiques',
        departement: 'Réseaux & Télécoms',
        dureeAnnees: 3,
        responsable: 'Pr. Nadia Bennani',
      ),
      Filiere(
        id: 'fil_04',
        code: 'CYBER',
        nom: 'Cybersécurité',
        departement: 'Sécurité des Systèmes',
        dureeAnnees: 2,
        responsable: 'Pr. Omar Mansouri',
      ),
      Filiere(
        id: 'fil_05',
        code: 'MSI',
        nom: 'Management des SI',
        departement: 'Management & SI',
        dureeAnnees: 2,
        responsable: 'Pr. Amina Berrada',
      ),
    ]);
  }

  /// Restaure la session JWT persistée (si présente et valide) au lancement de l'app.
  Future<bool> tryRestoreSession() async {
    try {
      _rememberedEmail = await SessionStorage.read('remembered_email');
      _appPin = await SessionStorage.read('app_pin');
      final savedToken = await SessionStorage.read('auth_token');
      final savedRefresh = await SessionStorage.read('refresh_token');
      if (savedToken == null || savedToken.isEmpty) {
        return false;
      }

      if (ApiConfig.isOnline && !savedToken.startsWith('offline-jwt-')) {
        ApiConfig.authToken = savedToken;
        try {
          final user = await _api.fetchCurrentUser();
          _currentUser = user;
          _token = savedToken;
          _refreshToken = savedRefresh;
          _isOfflineSession = false;
          _syncUserInList(user);
          if (user.role == UserRole.admin) {
            await refreshUsers();
          }
          notifyListeners();
          return true;
        } catch (_) {
          if (savedRefresh != null && savedRefresh.isNotEmpty) {
            try {
              final refreshed = await _api.refreshTokens(savedRefresh);
              if (refreshed.token != null) {
                await _setSession(
                  refreshed.user,
                  refreshed.token!,
                  refreshToken: refreshed.refreshToken,
                  offline: false,
                );
                return true;
              }
            } catch (_) {}
          }
        }
      }
      ApiConfig.authToken = null;
      await SessionStorage.delete('auth_token');
      await SessionStorage.delete('refresh_token');
      return false;
    } catch (_) {
      return false;
    }
  }

  Future<void> setRememberedEmail(String? email) async {
    _rememberedEmail = email?.trim();
    if (_rememberedEmail != null && _rememberedEmail!.isNotEmpty) {
      await SessionStorage.write('remembered_email', _rememberedEmail!);
    } else {
      await SessionStorage.delete('remembered_email');
    }
  }

  Future<void> setAppPin(String? pin) async {
    _appPin = pin?.trim();
    if (_appPin != null && _appPin!.isNotEmpty) {
      await SessionStorage.write('app_pin', _appPin!);
    } else {
      await SessionStorage.delete('app_pin');
    }
    notifyListeners();
  }

  bool verifyAppPin(String pin) => _appPin != null && _appPin == pin.trim();

  Future<AuthFlowResult> login(String email, String password) async {
    _setLoading(true);
    try {
      final cleanEmail = email.trim().toLowerCase();
      if (ApiConfig.isOnline) {
        try {
          final result = await _api.login(cleanEmail, password);
          if (result.requiresVerification) {
            return AuthFlowResult(
              requiresVerification: true,
              devCode: result.devVerificationCode,
              message: result.message,
            );
          }
          if (result.requiresTwoFactor) {
            return AuthFlowResult(
              requiresTwoFactor: true,
              message: result.message,
            );
          }
          await _setSession(
            result.user,
            result.token ?? '',
            refreshToken: result.refreshToken,
            offline: false,
          );
          if (result.user.role == UserRole.admin) {
            await refreshUsers();
          }
          return AuthFlowResult(mustChangePassword: result.mustChangePassword);
        } on ApiBusinessException {
          rethrow;
        } catch (e) {
          debugPrint('Backend auth indisponible, bascule mode hors-ligne : $e');
        }
      }

      // Fallback hors-ligne / test
      final idx = _users.indexWhere((u) => u.email.toLowerCase() == cleanEmail);
      if (idx == -1 || _offlinePasswords[cleanEmail] != password) {
        if (idx != -1) {
          final count = (_offlineFailedAttempts[cleanEmail] ?? 0) + 1;
          _offlineFailedAttempts[cleanEmail] = count;
          _logOffline('LOGIN_FAILED', cleanEmail, cleanEmail, 'Échec ($count/5)');
          if (count >= 5) {
            _users[idx] = _users[idx].copyWith(locked: true);
            _logOffline('ACCOUNT_LOCKED', cleanEmail, cleanEmail, 'Compte verrouillé');
            throw ApiBusinessException(
                'Trop de tentatives échouées. Compte verrouillé pendant 5 minutes.');
          }
        }
        throw ApiBusinessException('Email ou mot de passe incorrect.');
      }

      final user = _users[idx];
      if (user.locked) {
        throw ApiBusinessException(
            'Compte temporairement verrouillé. Contactez l\'administrateur.');
      }
      _offlineFailedAttempts.remove(cleanEmail);
      if (!user.active) {
        throw ApiBusinessException(
            'Ce compte est désactivé. Contactez l\'administrateur.');
      }

      if (!user.emailVerified) {
        final code = _generateSixDigitCode();
        _offlineVerificationCodes[cleanEmail] = code;
        return AuthFlowResult(
          requiresVerification: true,
          devCode: code,
          message:
              'Votre adresse email n\'est pas encore vérifiée. Saisissez le code à 6 chiffres.',
        );
      }

      final updated = user.copyWith(lastLoginAt: DateTime.now());
      _users[idx] = updated;
      await _setSession(
        updated,
        'offline-jwt-${updated.id}-${updated.role.apiValue}',
        offline: true,
      );
      _logOffline('LOGIN_SUCCESS', cleanEmail, cleanEmail, 'Connexion locale');
      return AuthFlowResult(mustChangePassword: updated.mustChangePassword);
    } finally {
      _setLoading(false);
    }
  }

  Future<void> verifyTwoFactorLogin(String email, String code) async {
    _setLoading(true);
    try {
      final result = await _api.verifyTwoFactorLogin(email, code);
      await _setSession(
        result.user,
        result.token ?? '',
        refreshToken: result.refreshToken,
        offline: false,
      );
    } finally {
      _setLoading(false);
    }
  }

  Future<AuthFlowResult> register({
    required String nom,
    required String prenom,
    required String email,
    required String password,
    required UserRole role,
    String? telephone,
    String? departement,
    String? matricule,
  }) async {
    _setLoading(true);
    try {
      final cleanEmail = email.trim().toLowerCase();
      if (ApiConfig.isOnline) {
        try {
          final result = await _api.register(
            nom: nom,
            prenom: prenom,
            email: cleanEmail,
            password: password,
            role: role,
            telephone: telephone,
            departement: departement,
            matricule: matricule,
          );
          if (result.requiresVerification) {
            _syncUserInList(result.user);
            return AuthFlowResult(
              requiresVerification: true,
              devCode: result.devVerificationCode,
              message: result.message,
            );
          }
          await _setSession(
            result.user,
            result.token ?? '',
            refreshToken: result.refreshToken,
            offline: false,
          );
          return const AuthFlowResult();
        } on ApiBusinessException {
          rethrow;
        } catch (e) {
          debugPrint('Backend register indisponible, mode hors-ligne : $e');
        }
      }

      if (_users.any((u) => u.email.toLowerCase() == cleanEmail)) {
        throw ApiBusinessException(
            'Un compte existe déjà avec l\'adresse email : $cleanEmail');
      }

      final code = _generateSixDigitCode();
      final newUser = AuthUser(
        id: 'usr_${DateTime.now().millisecondsSinceEpoch}',
        nom: nom.trim(),
        prenom: prenom.trim(),
        email: cleanEmail,
        role: role,
        telephone: telephone?.trim(),
        departement: departement?.trim(),
        matricule: matricule?.trim(),
        active: true,
        emailVerified: false,
        createdAt: DateTime.now(),
      );
      _users.add(newUser);
      _offlinePasswords[cleanEmail] = password;
      _offlineVerificationCodes[cleanEmail] = code;
      _logOffline('USER_REGISTERED', cleanEmail, cleanEmail, 'Rôle : ${role.label}');
      notifyListeners();

      return AuthFlowResult(
        requiresVerification: true,
        devCode: code,
        message:
            'Compte créé ! Veuillez saisir le code de vérification à 6 chiffres.',
      );
    } finally {
      _setLoading(false);
    }
  }

  Future<void> verifyEmail(String email, String code) async {
    _setLoading(true);
    try {
      final cleanEmail = email.trim().toLowerCase();
      if (ApiConfig.isOnline) {
        try {
          final result = await _api.verifyEmail(cleanEmail, code);
          await _setSession(
            result.user,
            result.token ?? '',
            refreshToken: result.refreshToken,
            offline: false,
          );
          if (result.user.role == UserRole.admin) {
            await refreshUsers();
          }
          return;
        } on ApiBusinessException {
          rethrow;
        } catch (e) {
          debugPrint('Backend verifyEmail indisponible, mode hors-ligne : $e');
        }
      }

      final idx = _users.indexWhere((u) => u.email.toLowerCase() == cleanEmail);
      if (idx == -1) {
        throw ApiBusinessException('Aucun compte trouvé pour cet email.');
      }
      final expected = _offlineVerificationCodes[cleanEmail];
      if (expected == null || expected != code.trim()) {
        throw ApiBusinessException('Code de vérification invalide.');
      }

      _offlineVerificationCodes.remove(cleanEmail);
      final verifiedUser = _users[idx].copyWith(
        emailVerified: true,
        lastLoginAt: DateTime.now(),
      );
      _users[idx] = verifiedUser;
      await _setSession(
        verifiedUser,
        'offline-jwt-${verifiedUser.id}-${verifiedUser.role.apiValue}',
        offline: true,
      );
      _logOffline('EMAIL_VERIFIED', cleanEmail, cleanEmail, 'Email vérifié');
    } finally {
      _setLoading(false);
    }
  }

  Future<({String message, String? devCode})> resendVerificationCode(
      String email) async {
    final cleanEmail = email.trim().toLowerCase();
    if (ApiConfig.isOnline) {
      try {
        return await _api.resendVerificationCode(cleanEmail);
      } on ApiBusinessException {
        rethrow;
      } catch (e) {
        debugPrint('Backend resendVerification indisponible : $e');
      }
    }

    final idx = _users.indexWhere((u) => u.email.toLowerCase() == cleanEmail);
    if (idx == -1) {
      throw ApiBusinessException('Aucun compte trouvé pour cet email.');
    }
    final code = _generateSixDigitCode();
    _offlineVerificationCodes[cleanEmail] = code;
    return (
      message: 'Un nouveau code de vérification a été généré.',
      devCode: code,
    );
  }

  Future<({String message, String? devCode})> forgotPassword(
      String email) async {
    final cleanEmail = email.trim().toLowerCase();
    if (ApiConfig.isOnline) {
      try {
        return await _api.forgotPassword(cleanEmail);
      } on ApiBusinessException {
        rethrow;
      } catch (e) {
        debugPrint('Backend forgotPassword indisponible : $e');
      }
    }

    final idx = _users.indexWhere((u) => u.email.toLowerCase() == cleanEmail);
    if (idx == -1) {
      throw ApiBusinessException(
          'Aucun compte associé à cette adresse email.');
    }
    final code = _generateSixDigitCode();
    _offlineResetCodes[cleanEmail] = code;
    return (
      message: 'Un code de réinitialisation à 6 chiffres a été généré.',
      devCode: code,
    );
  }

  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    if (ApiConfig.isOnline) {
      try {
        await _api.resetPassword(
          email: cleanEmail,
          code: code,
          newPassword: newPassword,
        );
        return;
      } on ApiBusinessException {
        rethrow;
      } catch (e) {
        debugPrint('Backend resetPassword indisponible : $e');
      }
    }

    final expected = _offlineResetCodes[cleanEmail];
    if (expected == null || expected != code.trim()) {
      throw ApiBusinessException('Code de réinitialisation invalide.');
    }
    _offlineResetCodes.remove(cleanEmail);
    _offlinePasswords[cleanEmail] = newPassword;
    _offlineFailedAttempts.remove(cleanEmail);
    _logOffline('PASSWORD_RESET', cleanEmail, cleanEmail, 'Mot de passe réinitialisé');
  }

  Future<({String secret, String otpauthUri})> setupTwoFactor() async {
    if (ApiConfig.isOnline && !_isOfflineSession) {
      return await _api.setupTwoFactor();
    }
    return (
      secret: 'JBSWY3DPEHPK3PXP',
      otpauthUri: 'otpauth://totp/UniManager:${_currentUser?.email}?secret=JBSWY3DPEHPK3PXP&issuer=UniManager',
    );
  }

  Future<void> enableTwoFactor(String code) async {
    if (ApiConfig.isOnline && !_isOfflineSession) {
      final updated = await _api.enableTwoFactor(code);
      _currentUser = updated;
      _syncUserInList(updated);
      notifyListeners();
      return;
    }
    if (_currentUser != null) {
      _currentUser = _currentUser!.copyWith(twoFactorEnabled: true);
      _syncUserInList(_currentUser!);
      notifyListeners();
    }
  }

  Future<void> disableTwoFactor() async {
    if (ApiConfig.isOnline && !_isOfflineSession) {
      final updated = await _api.disableTwoFactor();
      _currentUser = updated;
      _syncUserInList(updated);
      notifyListeners();
      return;
    }
    if (_currentUser != null) {
      _currentUser = _currentUser!.copyWith(twoFactorEnabled: false);
      _syncUserInList(_currentUser!);
      notifyListeners();
    }
  }

  Future<void> refreshSessions() async {
    if (ApiConfig.isOnline && !_isOfflineSession) {
      try {
        final list = await _api.fetchSessions();
        _sessions
          ..clear()
          ..addAll(list);
        notifyListeners();
        return;
      } catch (e) {
        debugPrint('Erreur fetchSessions : $e');
      }
    }
    if (_currentUser != null && _sessions.isEmpty) {
      _sessions.add(UserSessionInfo(
        id: 'local_sess_1',
        userEmail: _currentUser!.email,
        deviceLabel: kIsWeb ? 'Navigateur Web (Actuel)' : 'Appareil Local (Actuel)',
        createdAt: DateTime.now(),
        lastActiveAt: DateTime.now(),
      ));
      notifyListeners();
    }
  }

  Future<void> revokeSession(String sessionId) async {
    if (ApiConfig.isOnline && !_isOfflineSession) {
      await _api.revokeSession(sessionId);
    }
    _sessions.removeWhere((s) => s.id == sessionId);
    notifyListeners();
  }

  Future<void> revokeAllSessions() async {
    if (ApiConfig.isOnline && !_isOfflineSession) {
      await _api.revokeAllSessions();
    }
    logout();
  }

  Future<void> uploadAndSetAvatar(Uint8List bytes, String filename) async {
    if (_currentUser == null) return;
    if (ApiConfig.isOnline && !_isOfflineSession) {
      final fileId = await _api.uploadAvatarBytes(bytes, filename);
      final updated = await _api.updateAvatar(fileId);
      _currentUser = updated;
      _syncUserInList(updated);
      notifyListeners();
    }
  }

  Future<void> updateProfile({
    required String nom,
    required String prenom,
    String? telephone,
    String? departement,
  }) async {
    if (_currentUser == null) return;
    _setLoading(true);
    try {
      if (ApiConfig.isOnline && !_isOfflineSession) {
        try {
          final updated = await _api.updateProfile(
            nom: nom,
            prenom: prenom,
            telephone: telephone,
            departement: departement,
          );
          _currentUser = updated;
          _syncUserInList(updated);
          notifyListeners();
          return;
        } on ApiBusinessException {
          rethrow;
        } catch (e) {
          debugPrint('Erreur updateProfile backend : $e');
        }
      }

      final updated = _currentUser!.copyWith(
        nom: nom.trim(),
        prenom: prenom.trim(),
        telephone: telephone?.trim(),
        departement: departement?.trim(),
      );
      _currentUser = updated;
      _syncUserInList(updated);
      notifyListeners();
    } finally {
      _setLoading(false);
    }
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    if (_currentUser == null) return;
    _setLoading(true);
    try {
      if (ApiConfig.isOnline && !_isOfflineSession) {
        try {
          await _api.changePassword(
            currentPassword: currentPassword,
            newPassword: newPassword,
          );
          _currentUser = _currentUser!.copyWith(mustChangePassword: false);
          notifyListeners();
          return;
        } on ApiBusinessException {
          rethrow;
        } catch (e) {
          debugPrint('Erreur changePassword backend : $e');
        }
      }

      final cleanEmail = _currentUser!.email.toLowerCase();
      if (_offlinePasswords[cleanEmail] != currentPassword) {
        throw ApiBusinessException('Le mot de passe actuel est incorrect.');
      }
      _offlinePasswords[cleanEmail] = newPassword;
      _currentUser = _currentUser!.copyWith(mustChangePassword: false);
      _logOffline('PASSWORD_CHANGED', cleanEmail, cleanEmail, 'Mot de passe modifié');
      notifyListeners();
    } finally {
      _setLoading(false);
    }
  }

  Future<void> refreshUsers({UserRole? role, String? query}) async {
    if (ApiConfig.isOnline && !_isOfflineSession) {
      try {
        final remote = await _api.fetchAllUsers(role: role, query: query);
        _users
          ..clear()
          ..addAll(remote);
        notifyListeners();
        return;
      } catch (e) {
        debugPrint('Erreur fetchAllUsers backend : $e');
      }
    }
  }

  List<AuthUser> filterUsers({UserRole? role, String query = ''}) {
    Iterable<AuthUser> result = _users;
    if (role != null) {
      result = result.where((u) => u.role == role);
    }
    if (query.trim().isNotEmpty) {
      final q = query.trim().toLowerCase();
      result = result.where((u) =>
          u.nom.toLowerCase().contains(q) ||
          u.prenom.toLowerCase().contains(q) ||
          u.email.toLowerCase().contains(q));
    }
    final list = result.toList()
      ..sort((a, b) => a.nom.toLowerCase().compareTo(b.nom.toLowerCase()));
    return list;
  }

  Future<void> toggleUserStatus(String userId, bool active) async {
    if (_currentUser?.id == userId && !active) {
      throw ApiBusinessException(
          'Vous ne pouvez pas désactiver votre propre compte administrateur.');
    }

    if (ApiConfig.isOnline && !_isOfflineSession) {
      try {
        final updated = await _api.toggleUserStatus(userId, active);
        _syncUserInList(updated);
        notifyListeners();
        return;
      } on ApiBusinessException {
        rethrow;
      } catch (e) {
        debugPrint('Erreur toggleUserStatus backend : $e');
      }
    }

    final idx = _users.indexWhere((u) => u.id == userId);
    if (idx != -1) {
      _users[idx] = _users[idx].copyWith(active: active);
      notifyListeners();
    }
  }

  Future<void> unlockUser(String userId) async {
    if (ApiConfig.isOnline && !_isOfflineSession) {
      try {
        final updated = await _api.unlockUser(userId);
        _syncUserInList(updated);
        notifyListeners();
        return;
      } on ApiBusinessException {
        rethrow;
      } catch (e) {
        debugPrint('Erreur unlockUser backend : $e');
      }
    }

    final idx = _users.indexWhere((u) => u.id == userId);
    if (idx != -1) {
      _offlineFailedAttempts.remove(_users[idx].email.toLowerCase());
      _users[idx] = _users[idx].copyWith(locked: false);
      _logOffline('USER_UNLOCKED', _currentUser?.email ?? 'admin',
          _users[idx].email, 'Compte déverrouillé');
      notifyListeners();
    }
  }

  Future<void> updateUserRole(String userId, UserRole newRole) async {
    if (_currentUser?.id == userId && newRole != UserRole.admin) {
      throw ApiBusinessException(
          'Vous ne pouvez pas retirer votre propre rôle administrateur.');
    }

    if (ApiConfig.isOnline && !_isOfflineSession) {
      try {
        final updated = await _api.updateUserRole(userId, newRole);
        _syncUserInList(updated);
        notifyListeners();
        return;
      } on ApiBusinessException {
        rethrow;
      } catch (e) {
        debugPrint('Erreur updateUserRole backend : $e');
      }
    }

    final idx = _users.indexWhere((u) => u.id == userId);
    if (idx != -1) {
      _users[idx] = _users[idx].copyWith(role: newRole);
      notifyListeners();
    }
  }

  Future<({int created, int skipped})> bulkImportCsv(String csvText) async {
    final lines = csvText
        .split(RegExp(r'\r?\n'))
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    final payload = <Map<String, dynamic>>[];
    for (final line in lines) {
      if (line.toLowerCase().startsWith('prenom,') ||
          line.toLowerCase().startsWith('nom,')) {
        continue;
      }
      final parts = line.split(RegExp(r'[,;]')).map((e) => e.trim()).toList();
      if (parts.length < 3) continue;
      payload.add({
        'prenom': parts[0],
        'nom': parts[1],
        'email': parts[2],
        'role': parts.length > 3 ? UserRole.fromApi(parts[3]).apiValue : 'ETUDIANT',
        'departement': parts.length > 4 ? parts[4] : '',
      });
    }

    if (ApiConfig.isOnline && !_isOfflineSession) {
      final res = await _api.bulkImportUsers(payload);
      for (final u in res.users) {
        _syncUserInList(u);
      }
      notifyListeners();
      return (created: res.created, skipped: res.skipped);
    }

    int created = 0;
    int skipped = 0;
    for (final item in payload) {
      final email = item['email'].toString().toLowerCase();
      if (_users.any((u) => u.email.toLowerCase() == email)) {
        skipped++;
        continue;
      }
      final u = AuthUser(
        id: 'usr_${DateTime.now().millisecondsSinceEpoch}_$created',
        nom: item['nom'].toString(),
        prenom: item['prenom'].toString(),
        email: email,
        role: UserRole.fromApi(item['role']?.toString()),
        departement: item['departement']?.toString(),
        active: true,
        emailVerified: true,
        mustChangePassword: true,
        createdAt: DateTime.now(),
      );
      _users.add(u);
      _offlinePasswords[email] = 'UniTemp@2026';
      created++;
    }
    notifyListeners();
    return (created: created, skipped: skipped);
  }

  Future<void> deleteUser(String userId) async {
    if (_currentUser?.id == userId) {
      throw ApiBusinessException(
          'Vous ne pouvez pas supprimer votre propre compte connecté.');
    }

    if (ApiConfig.isOnline && !_isOfflineSession) {
      try {
        await _api.deleteUser(userId);
        _users.removeWhere((u) => u.id == userId);
        notifyListeners();
        return;
      } on ApiBusinessException {
        rethrow;
      } catch (e) {
        debugPrint('Erreur deleteUser backend : $e');
      }
    }

    final idx = _users.indexWhere((u) => u.id == userId);
    if (idx != -1) {
      final email = _users[idx].email.toLowerCase();
      _users.removeAt(idx);
      _offlinePasswords.remove(email);
      notifyListeners();
    }
  }

  Future<void> refreshFilieres() async {
    if (ApiConfig.isOnline) {
      try {
        final remote = await _api.fetchFilieres();
        if (remote.isNotEmpty) {
          _filieres
            ..clear()
            ..addAll(remote);
          notifyListeners();
        }
      } catch (e) {
        debugPrint('Erreur fetchFilieres : $e');
      }
    }
  }

  Future<void> createFiliere(Filiere filiere) async {
    if (ApiConfig.isOnline && !_isOfflineSession) {
      final saved = await _api.createFiliere(filiere);
      _filieres.add(saved);
      notifyListeners();
      return;
    }
    if (_filieres.any((f) => f.code.toUpperCase() == filiere.code.toUpperCase())) {
      throw ApiBusinessException('Code filière déjà utilisé.');
    }
    _filieres.add(Filiere(
      id: 'fil_${DateTime.now().millisecondsSinceEpoch}',
      code: filiere.code.toUpperCase(),
      nom: filiere.nom,
      departement: filiere.departement,
      dureeAnnees: filiere.dureeAnnees,
      responsable: filiere.responsable,
    ));
    notifyListeners();
  }

  Future<void> updateFiliere(Filiere filiere) async {
    if (ApiConfig.isOnline && !_isOfflineSession) {
      final saved = await _api.updateFiliere(filiere);
      final idx = _filieres.indexWhere((f) => f.id == saved.id);
      if (idx != -1) _filieres[idx] = saved;
      notifyListeners();
      return;
    }
    final idx = _filieres.indexWhere((f) => f.id == filiere.id);
    if (idx != -1) {
      _filieres[idx] = filiere;
      notifyListeners();
    }
  }

  Future<void> deleteFiliere(String id) async {
    if (ApiConfig.isOnline && !_isOfflineSession) {
      await _api.deleteFiliere(id);
    }
    _filieres.removeWhere((f) => f.id == id);
    notifyListeners();
  }

  Future<void> refreshAuditLogs({String? action, String? query}) async {
    if (ApiConfig.isOnline && !_isOfflineSession) {
      try {
        final logs = await _api.fetchAuditLogs(action: action, query: query);
        _auditLogs
          ..clear()
          ..addAll(logs);
        notifyListeners();
        return;
      } catch (e) {
        debugPrint('Erreur fetchAuditLogs : $e');
      }
    }
  }

  void logout() {
    _currentUser = null;
    _token = null;
    _refreshToken = null;
    _isOfflineSession = false;
    _sessions.clear();
    ApiConfig.authToken = null;
    session.UserSessionController().setRole(session.UserRole.administrateur);
    SessionStorage.delete('auth_token');
    SessionStorage.delete('refresh_token');
    notifyListeners();
  }

  Future<void> _setSession(
    AuthUser user,
    String token, {
    String? refreshToken,
    required bool offline,
  }) async {
    _currentUser = user;
    _token = token;
    _refreshToken = refreshToken;
    _isOfflineSession = offline;
    ApiConfig.authToken = token;
    _syncSessionController(user);
    _syncUserInList(user);
    if (!offline) {
      await SessionStorage.write('auth_token', token);
      if (refreshToken != null) {
        await SessionStorage.write('refresh_token', refreshToken);
      }
    }
    notifyListeners();
  }

  void _syncSessionController(AuthUser user) {
    final ctrl = session.UserSessionController();
    switch (user.role) {
      case UserRole.admin:
        ctrl.setRole(session.UserRole.administrateur);
        break;
      case UserRole.scolarite:
        ctrl.setRole(session.UserRole.responsablePedagogique);
        break;
      case UserRole.enseignant:
        ctrl.setRole(session.UserRole.enseignant);
        ctrl.setTeacherDemoIdentity(user.fullName);
        break;
      case UserRole.etudiant:
        ctrl.setRole(session.UserRole.etudiant);
        final matchedStudent = StudentRepository().students.where((s) {
          final emailMatch =
              s.email.toLowerCase() == user.email.toLowerCase();
          final matMatch = user.matricule != null &&
              user.matricule!.isNotEmpty &&
              s.matricule.toUpperCase() == user.matricule!.toUpperCase();
          return emailMatch || matMatch;
        }).firstOrNull;
        ctrl.setStudentDemoIdentity(
          id: matchedStudent?.id ??
              (user.matricule != null && user.matricule!.isNotEmpty
                  ? 'std_01'
                  : user.id),
          name: matchedStudent?.nomComplet ?? user.fullName,
          classe: matchedStudent?.classe ?? 'L3-GL-A',
        );
        break;
    }
  }

  void _syncUserInList(AuthUser user) {
    final idx = _users.indexWhere((u) => u.id == user.id);
    if (idx != -1) {
      _users[idx] = user;
    } else {
      _users.add(user);
    }
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void _logOffline(String action, String actor, String target, String details) {
    _auditLogs.insert(
      0,
      AuditLogEntry(
        id: 'log_${DateTime.now().millisecondsSinceEpoch}',
        action: action,
        actorEmail: actor,
        targetEmail: target,
        details: details,
        timestamp: DateTime.now(),
      ),
    );
  }

  String _generateSixDigitCode() {
    return (100000 + _random.nextInt(900000)).toString();
  }
}
