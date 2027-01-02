import 'package:flutter/foundation.dart'
    show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'user_session_controller.dart';

/// Configuration de connexion unifiée au Backend Spring Boot + MongoDB
class ApiConfig {
  /// Mettre à true pour consommer le backend Spring Boot en direct
  static const bool useOnlineBackend = true;
  static bool forceOfflineMode = false;

  static bool get isOnline => useOnlineBackend && !forceOfflineMode;

  /// Port unifié du serveur Spring Boot (8081 pour éviter le conflit avec Oracle sur 8080)
  static const int port = 8081;

  /// Timeout réseau adapté aux hébergements Cloud (démarrage à froid Render + MongoDB Atlas)
  static const Duration requestTimeout = Duration(seconds: 30);

  /// URL de production injectée au build (--dart-define=API_BASE_URL=https://.../api)
  static const String envApiBaseUrl = String.fromEnvironment('API_BASE_URL');

  /// Pour tester sur un téléphone physique en Wi-Fi, mettez l'IP locale du PC
  static const String customHostIp = '';

  static String? authToken;

  static String get baseUrl {
    if (envApiBaseUrl.isNotEmpty) {
      return envApiBaseUrl.endsWith('/')
          ? envApiBaseUrl.substring(0, envApiBaseUrl.length - 1)
          : envApiBaseUrl;
    }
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

  static String get studentsEndpoint => '$baseUrl/students';
  static String get teachersEndpoint => '$baseUrl/teachers';
  static String get subjectsEndpoint => '$baseUrl/subjects';
  static String get roomsEndpoint => '$baseUrl/rooms';
  static String get coursesEndpoint => '$baseUrl/courses';
  static String get timetableEndpoint => '$baseUrl/timetable';
  static String get notesEndpoint => '$baseUrl/notes';
  static String get absencesEndpoint => '$baseUrl/absences';
  static String get evaluationsEndpoint => '$baseUrl/evaluations';
  static String get notesDashboardEndpoint => '$baseUrl/notes-dashboard';
  static String get authEndpoint => '$baseUrl/auth';
  static String get filieresEndpoint => '$baseUrl/filieres';
  static String get filesEndpoint => '$baseUrl/files';
  static String get reclamationsEndpoint => '$baseUrl/reclamations';

  static Map<String, String> get headers {
    final session = UserSessionController();
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (authToken != null && authToken!.isNotEmpty)
        'Authorization': 'Bearer $authToken',
      'X-User-Role': session.role.headerValue,
      'X-User-Identity': session.identityHeaderValue,
    };
  }
}
