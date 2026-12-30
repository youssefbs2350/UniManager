import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../models/course_schedule_models.dart';
import 'api_config.dart';
import 'student_api_service.dart';

class CourseScheduleApiService {
  static final CourseScheduleApiService _instance =
      CourseScheduleApiService._internal();
  factory CourseScheduleApiService() => _instance;
  CourseScheduleApiService._internal();

  // --- MATIÈRES ---

  Future<List<SubjectModel>> fetchSubjects() async {
    final uri = Uri.parse(ApiConfig.subjectsEndpoint);
    final res = await http
        .get(uri, headers: ApiConfig.headers)
        .timeout(const Duration(seconds: 5));
    if (res.statusCode >= 200 && res.statusCode < 300) {
      final List<dynamic> data = jsonDecode(utf8.decode(res.bodyBytes));
      return data
          .map((e) => SubjectModel.fromMap(Map<String, dynamic>.from(e)))
          .toList();
    }
    throw ApiBusinessException(_extractError(res.body, res.statusCode));
  }

  Future<SubjectModel> createSubject(SubjectModel subject) async {
    final uri = Uri.parse(ApiConfig.subjectsEndpoint);
    final res = await http
        .post(uri,
            headers: ApiConfig.headers, body: jsonEncode(subject.toMap()))
        .timeout(const Duration(seconds: 5));
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return SubjectModel.fromMap(
          Map<String, dynamic>.from(jsonDecode(utf8.decode(res.bodyBytes))));
    }
    throw ApiBusinessException(_extractError(res.body, res.statusCode));
  }

  Future<SubjectModel> updateSubject(SubjectModel subject) async {
    final uri = Uri.parse('${ApiConfig.subjectsEndpoint}/${subject.id}');
    final res = await http
        .put(uri, headers: ApiConfig.headers, body: jsonEncode(subject.toMap()))
        .timeout(const Duration(seconds: 5));
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return SubjectModel.fromMap(
          Map<String, dynamic>.from(jsonDecode(utf8.decode(res.bodyBytes))));
    }
    throw ApiBusinessException(_extractError(res.body, res.statusCode));
  }

  Future<void> deleteSubject(String id) async {
    final uri = Uri.parse('${ApiConfig.subjectsEndpoint}/$id');
    final res = await http
        .delete(uri, headers: ApiConfig.headers)
        .timeout(const Duration(seconds: 5));
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiBusinessException(_extractError(res.body, res.statusCode));
    }
  }

  // --- SALLES ---

  Future<List<RoomModel>> fetchRooms() async {
    final uri = Uri.parse(ApiConfig.roomsEndpoint);
    final res = await http
        .get(uri, headers: ApiConfig.headers)
        .timeout(const Duration(seconds: 5));
    if (res.statusCode >= 200 && res.statusCode < 300) {
      final List<dynamic> data = jsonDecode(utf8.decode(res.bodyBytes));
      return data
          .map((e) => RoomModel.fromMap(Map<String, dynamic>.from(e)))
          .toList();
    }
    throw ApiBusinessException(_extractError(res.body, res.statusCode));
  }

  Future<RoomModel> createRoom(RoomModel room) async {
    final uri = Uri.parse(ApiConfig.roomsEndpoint);
    final res = await http
        .post(uri, headers: ApiConfig.headers, body: jsonEncode(room.toMap()))
        .timeout(const Duration(seconds: 5));
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return RoomModel.fromMap(
          Map<String, dynamic>.from(jsonDecode(utf8.decode(res.bodyBytes))));
    }
    throw ApiBusinessException(_extractError(res.body, res.statusCode));
  }

  Future<RoomModel> updateRoom(RoomModel room) async {
    final uri = Uri.parse('${ApiConfig.roomsEndpoint}/${room.id}');
    final res = await http
        .put(uri, headers: ApiConfig.headers, body: jsonEncode(room.toMap()))
        .timeout(const Duration(seconds: 5));
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return RoomModel.fromMap(
          Map<String, dynamic>.from(jsonDecode(utf8.decode(res.bodyBytes))));
    }
    throw ApiBusinessException(_extractError(res.body, res.statusCode));
  }

  Future<void> deleteRoom(String id) async {
    final uri = Uri.parse('${ApiConfig.roomsEndpoint}/$id');
    final res = await http
        .delete(uri, headers: ApiConfig.headers)
        .timeout(const Duration(seconds: 5));
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiBusinessException(_extractError(res.body, res.statusCode));
    }
  }

  // --- COURS ---

  Future<List<CourseModel>> fetchCourses() async {
    final uri = Uri.parse(ApiConfig.coursesEndpoint);
    final res = await http
        .get(uri, headers: ApiConfig.headers)
        .timeout(const Duration(seconds: 5));
    if (res.statusCode >= 200 && res.statusCode < 300) {
      final List<dynamic> data = jsonDecode(utf8.decode(res.bodyBytes));
      return data
          .map((e) => CourseModel.fromMap(Map<String, dynamic>.from(e)))
          .toList();
    }
    throw ApiBusinessException(_extractError(res.body, res.statusCode));
  }

  Future<CourseModel> createCourse(CourseModel course) async {
    final uri = Uri.parse(ApiConfig.coursesEndpoint);
    final res = await http
        .post(uri, headers: ApiConfig.headers, body: jsonEncode(course.toMap()))
        .timeout(const Duration(seconds: 5));
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return CourseModel.fromMap(
          Map<String, dynamic>.from(jsonDecode(utf8.decode(res.bodyBytes))));
    }
    throw ApiBusinessException(_extractError(res.body, res.statusCode));
  }

  Future<CourseModel> updateCourse(CourseModel course) async {
    final uri = Uri.parse('${ApiConfig.coursesEndpoint}/${course.id}');
    final res = await http
        .put(uri, headers: ApiConfig.headers, body: jsonEncode(course.toMap()))
        .timeout(const Duration(seconds: 5));
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return CourseModel.fromMap(
          Map<String, dynamic>.from(jsonDecode(utf8.decode(res.bodyBytes))));
    }
    throw ApiBusinessException(_extractError(res.body, res.statusCode));
  }

  Future<void> deleteCourse(String id) async {
    final uri = Uri.parse('${ApiConfig.coursesEndpoint}/$id');
    final res = await http
        .delete(uri, headers: ApiConfig.headers)
        .timeout(const Duration(seconds: 5));
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiBusinessException(_extractError(res.body, res.statusCode));
    }
  }

  // --- SÉANCES & EMPLOI DU TEMPS ---

  Future<List<ScheduleSessionModel>> fetchSessions({
    String? studentId,
    String? classe,
    String? enseignant,
    String? salleId,
  }) async {
    final queryParams = <String, String>{};
    if (studentId != null && studentId.isNotEmpty) {
      queryParams['studentId'] = studentId;
    }
    if (classe != null && classe.isNotEmpty) queryParams['classe'] = classe;
    if (enseignant != null && enseignant.isNotEmpty) {
      queryParams['enseignant'] = enseignant;
    }
    if (salleId != null && salleId.isNotEmpty) queryParams['salleId'] = salleId;

    final uri = Uri.parse('${ApiConfig.timetableEndpoint}/sessions')
        .replace(queryParameters: queryParams.isEmpty ? null : queryParams);
    final res = await http
        .get(uri, headers: ApiConfig.headers)
        .timeout(const Duration(seconds: 5));
    if (res.statusCode >= 200 && res.statusCode < 300) {
      final List<dynamic> data = jsonDecode(utf8.decode(res.bodyBytes));
      return data
          .map(
              (e) => ScheduleSessionModel.fromMap(Map<String, dynamic>.from(e)))
          .toList();
    }
    throw ApiBusinessException(_extractError(res.body, res.statusCode));
  }

  Future<ScheduleSessionModel> createSession(
      ScheduleSessionModel session) async {
    final uri = Uri.parse('${ApiConfig.timetableEndpoint}/sessions');
    final res = await http
        .post(uri,
            headers: ApiConfig.headers, body: jsonEncode(session.toMap()))
        .timeout(const Duration(seconds: 5));
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return ScheduleSessionModel.fromMap(
          Map<String, dynamic>.from(jsonDecode(utf8.decode(res.bodyBytes))));
    }
    throw ApiBusinessException(_extractError(res.body, res.statusCode));
  }

  Future<ScheduleSessionModel> updateSession(
      ScheduleSessionModel session) async {
    final uri =
        Uri.parse('${ApiConfig.timetableEndpoint}/sessions/${session.id}');
    final res = await http
        .put(uri, headers: ApiConfig.headers, body: jsonEncode(session.toMap()))
        .timeout(const Duration(seconds: 5));
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return ScheduleSessionModel.fromMap(
          Map<String, dynamic>.from(jsonDecode(utf8.decode(res.bodyBytes))));
    }
    throw ApiBusinessException(_extractError(res.body, res.statusCode));
  }

  Future<void> deleteSession(String id) async {
    final uri = Uri.parse('${ApiConfig.timetableEndpoint}/sessions/$id');
    final res = await http
        .delete(uri, headers: ApiConfig.headers)
        .timeout(const Duration(seconds: 5));
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiBusinessException(_extractError(res.body, res.statusCode));
    }
  }

  Future<Map<String, dynamic>> checkConflicts(
    ScheduleSessionModel candidate, {
    String? excludeId,
  }) async {
    final uri =
        Uri.parse('${ApiConfig.timetableEndpoint}/sessions/check-conflicts')
            .replace(
      queryParameters:
          excludeId != null && excludeId.isNotEmpty ? {'excludeId': excludeId} : null,
    );
    final res = await http
        .post(uri,
            headers: ApiConfig.headers, body: jsonEncode(candidate.toMap()))
        .timeout(const Duration(seconds: 5));
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return Map<String, dynamic>.from(
          jsonDecode(utf8.decode(res.bodyBytes)));
    }
    throw ApiBusinessException(_extractError(res.body, res.statusCode));
  }

  Future<Map<String, dynamic>> generateAssistedSchedule({
    required DateTime startDate,
    required DateTime endDate,
    required List<String> courseIds,
    List<Map<String, String>> unavailabilities = const [],
    bool dryRun = true,
  }) async {
    final uri = Uri.parse('${ApiConfig.timetableEndpoint}/generate');
    String fmt(DateTime d) =>
        '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    final res = await http
        .post(
          uri,
          headers: ApiConfig.headers,
          body: jsonEncode({
            'startDate': fmt(startDate),
            'endDate': fmt(endDate),
            'courseIds': courseIds,
            'unavailabilities': unavailabilities,
            'dryRun': dryRun,
          }),
        )
        .timeout(const Duration(seconds: 10));
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return Map<String, dynamic>.from(
          jsonDecode(utf8.decode(res.bodyBytes)));
    }
    throw ApiBusinessException(_extractError(res.body, res.statusCode));
  }

  Future<Map<String, dynamic>> fetchRoomsAvailability({
    required DateTime date,
    String? heureDebut,
    String? heureFin,
  }) async {
    String fmt(DateTime d) =>
        '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    final params = <String, String>{'date': fmt(date)};
    if (heureDebut != null && heureDebut.isNotEmpty) {
      params['heureDebut'] = heureDebut;
    }
    if (heureFin != null && heureFin.isNotEmpty) {
      params['heureFin'] = heureFin;
    }
    final uri = Uri.parse('${ApiConfig.timetableEndpoint}/rooms-availability')
        .replace(queryParameters: params);
    final res = await http
        .get(uri, headers: ApiConfig.headers)
        .timeout(const Duration(seconds: 5));
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return Map<String, dynamic>.from(
          jsonDecode(utf8.decode(res.bodyBytes)));
    }
    throw ApiBusinessException(_extractError(res.body, res.statusCode));
  }

  Future<Uint8List> exportTimetableBytes({
    required bool isTeacher,
    String? target,
    DateTime? startDate,
    DateTime? endDate,
    String format = 'pdf',
  }) async {
    String fmt(DateTime d) =>
        '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    final params = <String, String>{'format': format};
    if (target != null && target.isNotEmpty) {
      params[isTeacher ? 'enseignant' : 'classe'] = target;
    }
    if (startDate != null) params['startDate'] = fmt(startDate);
    if (endDate != null) params['endDate'] = fmt(endDate);

    final path = isTeacher ? 'export/teacher' : 'export/class';
    final uri = Uri.parse('${ApiConfig.timetableEndpoint}/$path')
        .replace(queryParameters: params);
    final res = await http
        .get(uri, headers: ApiConfig.headers)
        .timeout(const Duration(seconds: 10));
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return res.bodyBytes;
    }
    throw ApiBusinessException(_extractError(res.body, res.statusCode));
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
