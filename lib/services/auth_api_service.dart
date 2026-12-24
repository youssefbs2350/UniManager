import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform;
import 'package:http/http.dart' as http;
import '../models/auth_user_model.dart';
import '../models/module5_models.dart';
import 'api_config.dart';
import 'student_api_service.dart';

class AuthApiResult {
  final String? token;
  final String? refreshToken;
  final int expiresIn;
  final AuthUser user;
  final bool requiresVerification;
  final bool requiresTwoFactor;
  final bool mustChangePassword;
  final String? devVerificationCode;
  final String? message;

  const AuthApiResult({
    this.token,
    this.refreshToken,
    required this.expiresIn,
    required this.user,
    this.requiresVerification = false,
    this.requiresTwoFactor = false,
    this.mustChangePassword = false,
    this.devVerificationCode,
    this.message,
  });

  factory AuthApiResult.fromJson(Map<String, dynamic> data) {
    return AuthApiResult(
      token: data['token']?.toString(),
      refreshToken: data['refreshToken']?.toString(),
      expiresIn: (data['expiresIn'] as num?)?.toInt() ?? 86400000,
      user: AuthUser.fromJson(data['user'] as Map<String, dynamic>),
      requiresVerification: data['requiresVerification'] == true,
      requiresTwoFactor: data['requiresTwoFactor'] == true,
      mustChangePassword: data['mustChangePassword'] == true,
      devVerificationCode: data['devVerificationCode']?.toString(),
      message: data['message']?.toString(),
    );
  }
}

/// Client REST pour l'authentification JWT, 2FA, Sessions, Filières & Audit (Module 5)
class AuthApiService {
  static final AuthApiService _instance = AuthApiService._internal();
  factory AuthApiService() => _instance;
  AuthApiService._internal();

  void Function()? onUnauthorized;

  Map<String, String> get _deviceHeaders => {
        ...ApiConfig.headers,
        'X-Device-Name': kIsWeb
            ? 'Navigateur Web'
            : defaultTargetPlatform.name.toUpperCase(),
      };

  void _checkUnauthorized(http.Response response) {
    if (response.statusCode == 401 && ApiConfig.authToken != null) {
      onUnauthorized?.call();
    }
  }

  Future<AuthApiResult> login(String email, String password) async {
    final uri = Uri.parse('${ApiConfig.authEndpoint}/login');
    final response = await http
        .post(
          uri,
          headers: _deviceHeaders,
          body: jsonEncode({'email': email.trim(), 'password': password}),
        )
        .timeout(const Duration(seconds: 5));

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return AuthApiResult.fromJson(
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>);
    } else {
      throw ApiBusinessException(_extractError(response.body, response.statusCode));
    }
  }

  Future<AuthApiResult> verifyTwoFactorLogin(String email, String code) async {
    final uri = Uri.parse('${ApiConfig.authEndpoint}/2fa/verify-login');
    final response = await http
        .post(
          uri,
          headers: _deviceHeaders,
          body: jsonEncode({'email': email.trim(), 'code': code.trim()}),
        )
        .timeout(const Duration(seconds: 5));

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return AuthApiResult.fromJson(
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>);
    } else {
      throw ApiBusinessException(_extractError(response.body, response.statusCode));
    }
  }

  Future<AuthApiResult> refreshTokens(String refreshToken) async {
    final uri = Uri.parse('${ApiConfig.authEndpoint}/refresh');
    final response = await http
        .post(
          uri,
          headers: _deviceHeaders,
          body: jsonEncode({'refreshToken': refreshToken}),
        )
        .timeout(const Duration(seconds: 5));

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return AuthApiResult.fromJson(
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>);
    } else {
      throw ApiBusinessException(_extractError(response.body, response.statusCode));
    }
  }

  Future<AuthApiResult> register({
    required String nom,
    required String prenom,
    required String email,
    required String password,
    required UserRole role,
    String? telephone,
    String? departement,
    String? matricule,
  }) async {
    final uri = Uri.parse('${ApiConfig.authEndpoint}/register');
    final response = await http
        .post(
          uri,
          headers: _deviceHeaders,
          body: jsonEncode({
            'nom': nom.trim(),
            'prenom': prenom.trim(),
            'email': email.trim(),
            'password': password,
            'role': role.apiValue,
            if (telephone != null && telephone.trim().isNotEmpty)
              'telephone': telephone.trim(),
            if (departement != null && departement.trim().isNotEmpty)
              'departement': departement.trim(),
            if (matricule != null && matricule.trim().isNotEmpty)
              'matricule': matricule.trim(),
          }),
        )
        .timeout(const Duration(seconds: 5));

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return AuthApiResult.fromJson(
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>);
    } else {
      throw ApiBusinessException(_extractError(response.body, response.statusCode));
    }
  }

  Future<AuthApiResult> verifyEmail(String email, String code) async {
    final uri = Uri.parse('${ApiConfig.authEndpoint}/verify-email');
    final response = await http
        .post(
          uri,
          headers: _deviceHeaders,
          body: jsonEncode({'email': email.trim(), 'code': code.trim()}),
        )
        .timeout(const Duration(seconds: 5));

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return AuthApiResult.fromJson(
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>);
    } else {
      throw ApiBusinessException(_extractError(response.body, response.statusCode));
    }
  }

  Future<({String message, String? devCode})> resendVerificationCode(String email) async {
    final uri = Uri.parse('${ApiConfig.authEndpoint}/resend-verification');
    final response = await http
        .post(uri, headers: ApiConfig.headers, body: jsonEncode({'email': email.trim()}))
        .timeout(const Duration(seconds: 5));

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final data = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      return (
        message: (data['message'] ?? 'Code envoyé.').toString(),
        devCode: data['devVerificationCode']?.toString(),
      );
    } else {
      throw ApiBusinessException(_extractError(response.body, response.statusCode));
    }
  }

  Future<({String message, String? devCode})> forgotPassword(String email) async {
    final uri = Uri.parse('${ApiConfig.authEndpoint}/forgot-password');
    final response = await http
        .post(uri, headers: ApiConfig.headers, body: jsonEncode({'email': email.trim()}))
        .timeout(const Duration(seconds: 5));

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final data = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      return (
        message: (data['message'] ?? 'Code envoyé.').toString(),
        devCode: data['devResetCode']?.toString(),
      );
    } else {
      throw ApiBusinessException(_extractError(response.body, response.statusCode));
    }
  }

  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    final uri = Uri.parse('${ApiConfig.authEndpoint}/reset-password');
    final response = await http
        .post(
          uri,
          headers: ApiConfig.headers,
          body: jsonEncode({
            'email': email.trim(),
            'code': code.trim(),
            'newPassword': newPassword,
          }),
        )
        .timeout(const Duration(seconds: 5));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiBusinessException(_extractError(response.body, response.statusCode));
    }
  }

  Future<AuthUser> fetchCurrentUser() async {
    final uri = Uri.parse('${ApiConfig.authEndpoint}/me');
    final response = await http.get(uri, headers: ApiConfig.headers).timeout(const Duration(seconds: 5));
    _checkUnauthorized(response);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return AuthUser.fromJson(jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>);
    } else {
      throw ApiBusinessException(_extractError(response.body, response.statusCode));
    }
  }

  Future<AuthUser> updateProfile({
    required String nom,
    required String prenom,
    String? telephone,
    String? departement,
  }) async {
    final uri = Uri.parse('${ApiConfig.authEndpoint}/profile');
    final response = await http
        .put(
          uri,
          headers: ApiConfig.headers,
          body: jsonEncode({
            'nom': nom.trim(),
            'prenom': prenom.trim(),
            'telephone': telephone?.trim(),
            'departement': departement?.trim(),
          }),
        )
        .timeout(const Duration(seconds: 5));
    _checkUnauthorized(response);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return AuthUser.fromJson(jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>);
    } else {
      throw ApiBusinessException(_extractError(response.body, response.statusCode));
    }
  }

  Future<String> uploadAvatarBytes(Uint8List bytes, String filename) async {
    final uri = Uri.parse('${ApiConfig.filesEndpoint}/upload');
    final req = http.MultipartRequest('POST', uri);
    req.files.add(http.MultipartFile.fromBytes('file', bytes, filename: filename));
    final streamed = await req.send().timeout(const Duration(seconds: 10));
    final response = await http.Response.fromStream(streamed);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      final data = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      return data['fileId'].toString();
    }
    throw ApiBusinessException(_extractError(response.body, response.statusCode));
  }

  Future<AuthUser> updateAvatar(String avatarFileId) async {
    final uri = Uri.parse('${ApiConfig.authEndpoint}/profile/avatar');
    final response = await http
        .patch(
          uri,
          headers: ApiConfig.headers,
          body: jsonEncode({'avatarFileId': avatarFileId}),
        )
        .timeout(const Duration(seconds: 5));
    _checkUnauthorized(response);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return AuthUser.fromJson(jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>);
    }
    throw ApiBusinessException(_extractError(response.body, response.statusCode));
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final uri = Uri.parse('${ApiConfig.authEndpoint}/change-password');
    final response = await http
        .post(
          uri,
          headers: ApiConfig.headers,
          body: jsonEncode({'currentPassword': currentPassword, 'newPassword': newPassword}),
        )
        .timeout(const Duration(seconds: 5));
    _checkUnauthorized(response);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiBusinessException(_extractError(response.body, response.statusCode));
    }
  }

  Future<({String secret, String otpauthUri})> setupTwoFactor() async {
    final uri = Uri.parse('${ApiConfig.authEndpoint}/2fa/setup');
    final response = await http.post(uri, headers: ApiConfig.headers).timeout(const Duration(seconds: 5));
    _checkUnauthorized(response);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      final data = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      return (secret: data['secret'].toString(), otpauthUri: data['otpauthUri'].toString());
    }
    throw ApiBusinessException(_extractError(response.body, response.statusCode));
  }

  Future<AuthUser> enableTwoFactor(String code) async {
    final uri = Uri.parse('${ApiConfig.authEndpoint}/2fa/enable');
    final response = await http
        .post(uri, headers: ApiConfig.headers, body: jsonEncode({'code': code.trim()}))
        .timeout(const Duration(seconds: 5));
    _checkUnauthorized(response);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return AuthUser.fromJson(jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>);
    }
    throw ApiBusinessException(_extractError(response.body, response.statusCode));
  }

  Future<AuthUser> disableTwoFactor() async {
    final uri = Uri.parse('${ApiConfig.authEndpoint}/2fa/disable');
    final response = await http.post(uri, headers: ApiConfig.headers).timeout(const Duration(seconds: 5));
    _checkUnauthorized(response);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return AuthUser.fromJson(jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>);
    }
    throw ApiBusinessException(_extractError(response.body, response.statusCode));
  }

  Future<List<UserSessionInfo>> fetchSessions() async {
    final uri = Uri.parse('${ApiConfig.authEndpoint}/sessions');
    final response = await http.get(uri, headers: ApiConfig.headers).timeout(const Duration(seconds: 5));
    _checkUnauthorized(response);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      final list = jsonDecode(utf8.decode(response.bodyBytes)) as List<dynamic>;
      return list.map((e) => UserSessionInfo.fromJson(e as Map<String, dynamic>)).toList();
    }
    throw ApiBusinessException(_extractError(response.body, response.statusCode));
  }

  Future<void> revokeSession(String sessionId) async {
    final uri = Uri.parse('${ApiConfig.authEndpoint}/sessions/$sessionId');
    final response = await http.delete(uri, headers: ApiConfig.headers).timeout(const Duration(seconds: 5));
    _checkUnauthorized(response);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiBusinessException(_extractError(response.body, response.statusCode));
    }
  }

  Future<void> revokeAllSessions() async {
    final uri = Uri.parse('${ApiConfig.authEndpoint}/sessions/revoke-all');
    final response = await http.post(uri, headers: ApiConfig.headers).timeout(const Duration(seconds: 5));
    _checkUnauthorized(response);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiBusinessException(_extractError(response.body, response.statusCode));
    }
  }

  Future<List<AuthUser>> fetchAllUsers({UserRole? role, String? query}) async {
    final params = <String, String>{};
    if (role != null) params['role'] = role.apiValue;
    if (query != null && query.trim().isNotEmpty) params['query'] = query.trim();

    final uri = Uri.parse('${ApiConfig.authEndpoint}/users')
        .replace(queryParameters: params.isEmpty ? null : params);
    final response = await http.get(uri, headers: ApiConfig.headers).timeout(const Duration(seconds: 5));
    _checkUnauthorized(response);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final list = jsonDecode(utf8.decode(response.bodyBytes)) as List<dynamic>;
      return list.map((item) => AuthUser.fromJson(item as Map<String, dynamic>)).toList();
    }
    throw ApiBusinessException(_extractError(response.body, response.statusCode));
  }

  Future<AuthUser> toggleUserStatus(String userId, bool active) async {
    final uri = Uri.parse('${ApiConfig.authEndpoint}/users/$userId/status');
    final response = await http
        .patch(uri, headers: ApiConfig.headers, body: jsonEncode({'active': active}))
        .timeout(const Duration(seconds: 5));
    _checkUnauthorized(response);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return AuthUser.fromJson(jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>);
    }
    throw ApiBusinessException(_extractError(response.body, response.statusCode));
  }

  Future<AuthUser> unlockUser(String userId) async {
    final uri = Uri.parse('${ApiConfig.authEndpoint}/users/$userId/unlock');
    final response = await http.post(uri, headers: ApiConfig.headers).timeout(const Duration(seconds: 5));
    _checkUnauthorized(response);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return AuthUser.fromJson(jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>);
    }
    throw ApiBusinessException(_extractError(response.body, response.statusCode));
  }

  Future<AuthUser> updateUserRole(String userId, UserRole role) async {
    final uri = Uri.parse('${ApiConfig.authEndpoint}/users/$userId/role');
    final response = await http
        .patch(uri, headers: ApiConfig.headers, body: jsonEncode({'role': role.apiValue}))
        .timeout(const Duration(seconds: 5));
    _checkUnauthorized(response);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return AuthUser.fromJson(jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>);
    }
    throw ApiBusinessException(_extractError(response.body, response.statusCode));
  }

  Future<({int created, int skipped, List<AuthUser> users})> bulkImportUsers(
      List<Map<String, dynamic>> payload) async {
    final uri = Uri.parse('${ApiConfig.authEndpoint}/users/bulk-import');
    final response = await http
        .post(uri, headers: ApiConfig.headers, body: jsonEncode(payload))
        .timeout(const Duration(seconds: 10));
    _checkUnauthorized(response);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      final data = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      final list = (data['users'] as List<dynamic>? ?? [])
          .map((e) => AuthUser.fromJson(e as Map<String, dynamic>))
          .toList();
      return (
        created: (data['created'] as num?)?.toInt() ?? 0,
        skipped: (data['skipped'] as num?)?.toInt() ?? 0,
        users: list,
      );
    }
    throw ApiBusinessException(_extractError(response.body, response.statusCode));
  }

  Future<void> deleteUser(String userId) async {
    final uri = Uri.parse('${ApiConfig.authEndpoint}/users/$userId');
    final response = await http.delete(uri, headers: ApiConfig.headers).timeout(const Duration(seconds: 5));
    _checkUnauthorized(response);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiBusinessException(_extractError(response.body, response.statusCode));
    }
  }

  Future<List<AuditLogEntry>> fetchAuditLogs({String? action, String? query}) async {
    final params = <String, String>{};
    if (action != null && action.isNotEmpty) params['action'] = action;
    if (query != null && query.trim().isNotEmpty) params['query'] = query.trim();
    final uri = Uri.parse('${ApiConfig.authEndpoint}/audit-logs')
        .replace(queryParameters: params.isEmpty ? null : params);
    final response = await http.get(uri, headers: ApiConfig.headers).timeout(const Duration(seconds: 5));
    _checkUnauthorized(response);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      final list = jsonDecode(utf8.decode(response.bodyBytes)) as List<dynamic>;
      return list.map((e) => AuditLogEntry.fromJson(e as Map<String, dynamic>)).toList();
    }
    throw ApiBusinessException(_extractError(response.body, response.statusCode));
  }

  Future<List<Filiere>> fetchFilieres() async {
    final uri = Uri.parse(ApiConfig.filieresEndpoint);
    final response = await http.get(uri, headers: ApiConfig.headers).timeout(const Duration(seconds: 5));
    if (response.statusCode >= 200 && response.statusCode < 300) {
      final list = jsonDecode(utf8.decode(response.bodyBytes)) as List<dynamic>;
      return list.map((e) => Filiere.fromJson(e as Map<String, dynamic>)).toList();
    }
    throw ApiBusinessException(_extractError(response.body, response.statusCode));
  }

  Future<Filiere> createFiliere(Filiere filiere) async {
    final uri = Uri.parse(ApiConfig.filieresEndpoint);
    final response = await http
        .post(uri, headers: ApiConfig.headers, body: jsonEncode(filiere.toJson()))
        .timeout(const Duration(seconds: 5));
    _checkUnauthorized(response);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return Filiere.fromJson(jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>);
    }
    throw ApiBusinessException(_extractError(response.body, response.statusCode));
  }

  Future<Filiere> updateFiliere(Filiere filiere) async {
    final uri = Uri.parse('${ApiConfig.filieresEndpoint}/${filiere.id}');
    final response = await http
        .put(uri, headers: ApiConfig.headers, body: jsonEncode(filiere.toJson()))
        .timeout(const Duration(seconds: 5));
    _checkUnauthorized(response);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return Filiere.fromJson(jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>);
    }
    throw ApiBusinessException(_extractError(response.body, response.statusCode));
  }

  Future<void> deleteFiliere(String id) async {
    final uri = Uri.parse('${ApiConfig.filieresEndpoint}/$id');
    final response = await http.delete(uri, headers: ApiConfig.headers).timeout(const Duration(seconds: 5));
    _checkUnauthorized(response);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiBusinessException(_extractError(response.body, response.statusCode));
    }
  }

  String _extractError(String body, int statusCode) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map && decoded.containsKey('error')) {
        return decoded['error'].toString();
      }
    } catch (_) {}
    return 'Erreur serveur (HTTP $statusCode)';
  }
}
