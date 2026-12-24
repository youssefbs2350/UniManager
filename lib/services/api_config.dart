import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;

/// Configuration de connexion au Backend Spring Boot + MongoDB
class ApiConfig {
  /// Mettre à true pour consommer le backend Spring Boot en direct
  static const bool useOnlineBackend = true;
  static bool forceOfflineMode = false;

  static bool get isOnline => useOnlineBackend && !forceOfflineMode;

  /// Port du serveur Spring Boot (8082 pour éviter le conflit avec Oracle sur 8080/8081)
  static const int port = 8082;

  /// Pour tester sur un téléphone physique en Wi-Fi, mettez l'IP locale du PC (ex: '10.179.173.173')
  static const String customHostIp = '';

  /// URL de base adaptée automatiquement à la plateforme :
  /// - Téléphone physique (Wi-Fi) : customHostIp si renseigné
  /// - Émulateur Android : 10.0.2.2
  /// - Web / Windows / iOS : localhost
  static String get baseUrl {
    if (customHostIp.isNotEmpty) {
      return 'http://$customHostIp:$port/api';
    }
    if (kIsWeb) {
      final host = Uri.base.host.isNotEmpty ? Uri.base.host : 'localhost';
      return 'http://$host:$port/api';
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:$port/api';
    }
    return 'http://localhost:$port/api';
  }

  static String? authToken;

  static String get studentsEndpoint => '$baseUrl/students';
  static String get authEndpoint => '$baseUrl/auth';
  static String get filieresEndpoint => '$baseUrl/filieres';
  static String get filesEndpoint => '$baseUrl/files';

  static Map<String, String> get headers => {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (authToken != null && authToken!.isNotEmpty)
          'Authorization': 'Bearer $authToken',
      };
}
