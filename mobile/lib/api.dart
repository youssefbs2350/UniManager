import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'auth/auth_service.dart';

// Web : localhost. Émulateur Android : 10.0.2.2. Téléphone réel : IP de votre PC.
const base = kIsWeb ? 'http://localhost:8081/api' : 'http://10.0.2.2:8081/api';

class ApiException implements Exception {
  final int? statusCode;
  final String message;
  final bool isNetwork;

  const ApiException({this.statusCode, required this.message, this.isNetwork = false});

  bool get isUnauthorized => statusCode == 401;
  bool get isForbidden => statusCode == 403;

  @override
  String toString() => message;
}

String? _extractServerMessage(http.Response res) {
  if (res.bodyBytes.isEmpty) return null;
  try {
    final decoded = jsonDecode(utf8.decode(res.bodyBytes));
    if (decoded is Map && decoded['message'] is String && (decoded['message'] as String).isNotEmpty) {
      return decoded['message'] as String;
    }
  } catch (_) {}
  return null;
}

Future<dynamic> api(String method, String path, [Map<String, dynamic>? body]) async {
  final req = http.Request(method, Uri.parse('$base$path'));
  final token = AuthService.instance.token;
  if (token != null && token.isNotEmpty) {
    req.headers['Authorization'] = 'Bearer $token';
  }
  if (body != null) {
    req.headers['content-type'] = 'application/json';
    req.body = jsonEncode(body);
  }

  http.Response res;
  try {
    res = await http.Response.fromStream(await req.send().timeout(const Duration(seconds: 40)));
  } on TimeoutException {
    throw const ApiException(
      isNetwork: true,
      message: 'Délai dépassé : le serveur met trop de temps à répondre.',
    );
  } on http.ClientException {
    throw const ApiException(
      isNetwork: true,
      message: 'Serveur injoignable. Vérifiez que Spring Boot est lancé sur le port 8081.',
    );
  } catch (_) {
    throw const ApiException(
      isNetwork: true,
      message: 'Problème réseau : impossible de contacter le serveur.',
    );
  }

  if (res.statusCode == 401) {
    final serverMsg = _extractServerMessage(res);
    final isLoginCall = path == '/auth/login';
    if (!isLoginCall && AuthService.instance.isAuthenticated) {
      await AuthService.instance.clearSession();
    }
    throw ApiException(
      statusCode: 401,
      message: serverMsg ?? (isLoginCall ? 'Email ou mot de passe incorrect.' : 'Session expirée. Veuillez vous reconnecter.'),
    );
  }
  if (res.statusCode == 403) {
    throw ApiException(
      statusCode: 403,
      message: _extractServerMessage(res) ?? 'Accès refusé : cette ressource ne vous est pas attribuée.',
    );
  }
  if (res.statusCode >= 300) {
    throw ApiException(
      statusCode: res.statusCode,
      message: _extractServerMessage(res) ?? 'Erreur serveur (${res.statusCode}).',
    );
  }
  return res.bodyBytes.isEmpty ? null : jsonDecode(utf8.decode(res.bodyBytes));
}
