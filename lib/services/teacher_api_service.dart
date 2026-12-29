import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../models/teacher_model.dart';
import 'api_config.dart';
import 'student_api_service.dart';

/// Client REST pour consommer les endpoints Enseignants du backend Spring Boot + MongoDB
class TeacherApiService {
  static final TeacherApiService _instance = TeacherApiService._internal();
  factory TeacherApiService() => _instance;
  TeacherApiService._internal();

  Future<List<Teacher>> fetchTeachers({bool includeArchived = false}) async {
    final uri = Uri.parse(
        '${ApiConfig.teachersEndpoint}?includeArchived=$includeArchived');
    final response = await http
        .get(uri, headers: ApiConfig.headers)
        .timeout(const Duration(seconds: 5));

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final List<dynamic> data = jsonDecode(utf8.decode(response.bodyBytes));
      return data
          .map((item) => Teacher.fromMap(item as Map<String, dynamic>))
          .toList();
    } else {
      throw ApiBusinessException(
          _extractError(response.body, response.statusCode));
    }
  }

  Future<Teacher> createTeacher(Teacher teacher) async {
    final uri = Uri.parse(ApiConfig.teachersEndpoint);
    final response = await http
        .post(
          uri,
          headers: ApiConfig.headers,
          body: jsonEncode(teacher.toMap()),
        )
        .timeout(const Duration(seconds: 5));

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return Teacher.fromMap(
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>);
    } else {
      throw ApiBusinessException(
          _extractError(response.body, response.statusCode));
    }
  }

  Future<Teacher> updateTeacher(Teacher teacher) async {
    final uri = Uri.parse('${ApiConfig.teachersEndpoint}/${teacher.id}');
    final response = await http
        .put(
          uri,
          headers: ApiConfig.headers,
          body: jsonEncode(teacher.toMap()),
        )
        .timeout(const Duration(seconds: 5));

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return Teacher.fromMap(
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>);
    } else {
      throw ApiBusinessException(
          _extractError(response.body, response.statusCode));
    }
  }

  Future<void> deleteTeacher(String id) async {
    final uri = Uri.parse('${ApiConfig.teachersEndpoint}/$id');
    final response = await http
        .delete(uri, headers: ApiConfig.headers)
        .timeout(const Duration(seconds: 5));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiBusinessException(
          _extractError(response.body, response.statusCode));
    }
  }

  Future<Map<String, String>> uploadFileBytes({
    required Uint8List bytes,
    required String fileName,
    String? teacherId,
    String category = 'document',
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/files/upload');
    final request = http.MultipartRequest('POST', uri);
    if (teacherId != null) {
      request.fields['teacherId'] = teacherId;
    }
    request.fields['category'] = category;
    request.files.add(http.MultipartFile.fromBytes(
      'file',
      bytes,
      filename: fileName,
    ));

    final streamed = await request.send().timeout(const Duration(seconds: 15));
    final body = await streamed.stream.bytesToString();
    if (streamed.statusCode >= 200 && streamed.statusCode < 300) {
      final decoded = jsonDecode(body) as Map<String, dynamic>;
      return {
        'fileId': decoded['fileId']?.toString() ?? '',
        'fileName': decoded['fileName']?.toString() ?? fileName,
      };
    } else {
      throw ApiBusinessException(_extractError(body, streamed.statusCode));
    }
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
