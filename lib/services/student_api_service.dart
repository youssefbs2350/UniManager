import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/student_model.dart';
import 'api_config.dart';

/// Exception métier renvoyée par le serveur Spring Boot (HTTP 4xx/5xx)
class ApiBusinessException implements Exception {
  final String message;
  ApiBusinessException(this.message);

  @override
  String toString() => message;
}

/// Client REST pour consommer le backend Spring Boot + MongoDB
class StudentApiService {
  static final StudentApiService _instance = StudentApiService._internal();
  factory StudentApiService() => _instance;
  StudentApiService._internal();

  Future<List<Student>> fetchStudents({bool includeArchived = false}) async {
    final uri = Uri.parse('${ApiConfig.studentsEndpoint}?includeArchived=$includeArchived');
    final response = await http.get(uri, headers: ApiConfig.headers).timeout(
      const Duration(seconds: 5),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final List<dynamic> data = jsonDecode(utf8.decode(response.bodyBytes));
      return data.map((item) => _fromSpringJson(item)).toList();
    } else {
      throw ApiBusinessException(_extractError(response.body, response.statusCode));
    }
  }

  Future<Student> createStudent(Student student) async {
    final uri = Uri.parse(ApiConfig.studentsEndpoint);
    final response = await http
        .post(
          uri,
          headers: ApiConfig.headers,
          body: jsonEncode(_toSpringJson(student)),
        )
        .timeout(const Duration(seconds: 5));

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return _fromSpringJson(jsonDecode(utf8.decode(response.bodyBytes)));
    } else {
      throw ApiBusinessException(_extractError(response.body, response.statusCode));
    }
  }

  Future<Student> updateStudent(Student student) async {
    final uri = Uri.parse('${ApiConfig.studentsEndpoint}/${student.id}');
    final response = await http
        .put(
          uri,
          headers: ApiConfig.headers,
          body: jsonEncode(_toSpringJson(student)),
        )
        .timeout(const Duration(seconds: 5));

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return _fromSpringJson(jsonDecode(utf8.decode(response.bodyBytes)));
    } else {
      throw ApiBusinessException(_extractError(response.body, response.statusCode));
    }
  }

  Future<Student> updateStatus(String id, StudentStatus newStatus) async {
    final uri = Uri.parse('${ApiConfig.studentsEndpoint}/$id/status');
    final response = await http
        .patch(
          uri,
          headers: ApiConfig.headers,
          body: jsonEncode({'statut': newStatus.name}),
        )
        .timeout(const Duration(seconds: 5));

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return _fromSpringJson(jsonDecode(utf8.decode(response.bodyBytes)));
    } else {
      throw ApiBusinessException(_extractError(response.body, response.statusCode));
    }
  }

  Future<Student> toggleArchive(String id, bool archived) async {
    final uri = Uri.parse('${ApiConfig.studentsEndpoint}/$id/archive');
    final response = await http
        .patch(
          uri,
          headers: ApiConfig.headers,
          body: jsonEncode({'archived': archived}),
        )
        .timeout(const Duration(seconds: 5));

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return _fromSpringJson(jsonDecode(utf8.decode(response.bodyBytes)));
    } else {
      throw ApiBusinessException(_extractError(response.body, response.statusCode));
    }
  }

  Future<Student> applyAnnualResult(String id, AcademicYearRecord record) async {
    final uri = Uri.parse('${ApiConfig.studentsEndpoint}/$id/academic-results');
    final response = await http
        .post(
          uri,
          headers: ApiConfig.headers,
          body: jsonEncode(record.toMap()),
        )
        .timeout(const Duration(seconds: 5));

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return _fromSpringJson(jsonDecode(utf8.decode(response.bodyBytes)));
    } else {
      throw ApiBusinessException(_extractError(response.body, response.statusCode));
    }
  }

  Future<void> deleteStudent(String id) async {
    final uri = Uri.parse('${ApiConfig.studentsEndpoint}/$id');
    final response = await http
        .delete(uri, headers: ApiConfig.headers)
        .timeout(const Duration(seconds: 5));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiBusinessException(_extractError(response.body, response.statusCode));
    }
  }

  Future<Map<String, dynamic>> askAiChat(String question) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/ai/chat');
    final headers = Map<String, String>.from(ApiConfig.headers);
    if (ApiConfig.geminiApiKey.isNotEmpty) {
      headers['X-Gemini-Key'] = ApiConfig.geminiApiKey;
    }

    final response = await http
        .post(
          uri,
          headers: headers,
          body: jsonEncode({'question': question}),
        )
        .timeout(const Duration(seconds: 25));

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    } else {
      throw ApiBusinessException(_extractError(response.body, response.statusCode));
    }
  }

  Future<Map<String, dynamic>> analyzeStudentWithAi(String studentId) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/ai/analyze-student/$studentId');
    final headers = Map<String, String>.from(ApiConfig.headers);
    if (ApiConfig.geminiApiKey.isNotEmpty) {
      headers['X-Gemini-Key'] = ApiConfig.geminiApiKey;
    }

    final response = await http
        .post(uri, headers: headers)
        .timeout(const Duration(seconds: 25));

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    } else {
      throw ApiBusinessException(_extractError(response.body, response.statusCode));
    }
  }

  Student _fromSpringJson(Map<String, dynamic> item) {
    return Student(
      id: item['id'] ?? '',
      matricule: item['matricule'] ?? '',
      studentType: StudentType.values.firstWhere(
        (t) => t.name == item['studentType'],
        orElse: () => StudentType.initial,
      ),
      matriculeHistory: (item['matriculeHistory'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      nom: item['nom'] ?? '',
      prenom: item['prenom'] ?? '',
      dateNaissance: DateTime.parse(item['dateNaissance']),
      email: item['email'] ?? '',
      telephone: item['telephone'] ?? '',
      filiere: item['filiere'] ?? '',
      niveau: item['niveau'] ?? '',
      classe: item['classe'] ?? '',
      currentYear: item['currentYear'] ?? 1,
      programDurationYears: item['programDurationYears'] ?? 3,
      statut: StudentStatus.values.firstWhere(
        (s) => s.name == item['statut'],
        orElse: () => StudentStatus.en_cours,
      ),
      isArchived: item['archived'] ?? false,
      avatarFileId: item['avatarFileId'],
      avatarUrl: item['avatarUrl'],
      genre: item['genre'] ?? 'M',
      adresse: item['adresse'] ?? 'Campus Universitaire',
      documents: (item['documents'] as List<dynamic>?)
              ?.map((d) => StudentDocument.fromMap(d))
              .toList() ??
          [],
      historique: (item['historique'] as List<dynamic>?)
              ?.map((h) => AcademicYearRecord.fromMap(h))
              .toList() ??
          [],
      dateCreation: item['dateCreation'] != null
          ? DateTime.parse(item['dateCreation'])
          : DateTime.now(),
    );
  }

  Map<String, dynamic> _toSpringJson(Student s) {
    return {
      'id': s.id,
      'matricule': s.matricule.isEmpty ? null : s.matricule,
      'studentType': s.studentType.name,
      'matriculeHistory': s.matriculeHistory,
      'nom': s.nom,
      'prenom': s.prenom,
      'dateNaissance': s.dateNaissance.toIso8601String().split('T')[0],
      'email': s.email,
      'telephone': s.telephone,
      'filiere': s.filiere,
      'niveau': s.niveau,
      'classe': s.classe,
      'currentYear': s.currentYear,
      'programDurationYears': s.programDurationYears,
      'statut': s.statut.name,
      'archived': s.isArchived,
      'avatarFileId': s.avatarFileId,
      'avatarUrl': s.avatarUrl,
      'genre': s.genre,
      'adresse': s.adresse,
      'documents': s.documents.map((d) => d.toMap()).toList(),
      'historique': s.historique.map((h) => h.toMap()).toList(),
    };
  }

  String _extractError(String body, int statusCode) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map && decoded.containsKey('error')) {
        return decoded['error'].toString();
      }
    } catch (_) {}
    return 'Erreur serveur Spring Boot ($statusCode)';
  }
}
