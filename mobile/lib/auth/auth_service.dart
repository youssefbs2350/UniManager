import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../api.dart';

class EnseignantSession {
  final String id;
  final String nom;
  final String email;
  final List<String> classes;

  const EnseignantSession({
    required this.id,
    required this.nom,
    required this.email,
    required this.classes,
  });

  factory EnseignantSession.fromJson(Map<String, dynamic> j) => EnseignantSession(
        id: '${j['id'] ?? ''}',
        nom: '${j['nom'] ?? ''}',
        email: '${j['email'] ?? ''}',
        classes: (j['classes'] as List? ?? []).map((e) => '$e').toList(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'nom': nom,
        'email': email,
        'classes': classes,
      };
}

/// Service d'authentification isolé dans lib/auth pour être remplacé facilement.
class AuthService extends ChangeNotifier {
  AuthService._();
  static final AuthService instance = AuthService._();

  static const _tokenKey = 'auth_token';
  static const _userKey = 'auth_user';

  String? _token;
  EnseignantSession? _user;
  bool _initialized = false;

  String? get token => _token;
  EnseignantSession? get user => _user;
  bool get isInitialized => _initialized;
  bool get isAuthenticated => _token != null && _token!.isNotEmpty && _user != null;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final savedToken = prefs.getString(_tokenKey);
    final savedUser = prefs.getString(_userKey);
    if (savedToken != null && savedToken.isNotEmpty && savedUser != null) {
      try {
        _token = savedToken;
        _user = EnseignantSession.fromJson(jsonDecode(savedUser) as Map<String, dynamic>);
      } catch (_) {
        _token = null;
        _user = null;
      }
    }
    _initialized = true;
    notifyListeners();
  }

  Future<void> login(String email, String motDePasse) async {
    final res = await api('POST', '/auth/login', {
      'email': email.trim(),
      'motDePasse': motDePasse,
    }) as Map<String, dynamic>;
    _token = '${res['token']}';
    _user = EnseignantSession.fromJson(res['enseignant'] as Map<String, dynamic>);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, _token!);
    await prefs.setString(_userKey, jsonEncode(_user!.toJson()));
    notifyListeners();
  }

  Future<void> logout() async {
    try {
      if (_token != null) {
        await api('POST', '/auth/logout');
      }
    } catch (_) {
      // Déconnexion locale garantie même si le serveur est injoignable.
    }
    await clearSession();
  }

  Future<void> clearSession() async {
    _token = null;
    _user = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_userKey);
    notifyListeners();
  }
}
