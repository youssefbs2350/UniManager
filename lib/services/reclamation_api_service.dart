import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../models/reclamation_model.dart';
import 'api_config.dart';

class ReclamationApiService {
  static final ReclamationApiService _instance = ReclamationApiService._internal();
  factory ReclamationApiService() => _instance;
  ReclamationApiService._internal();

  Map<String, String> headers({required String userId, required String role, String name = ''}) =>
      {...ApiConfig.headers, 'X-User-Id': userId, 'X-User-Role': role, 'X-User-Name': name};

  Future<List<ReclamationModel>> search({
    required String userId,
    required String role,
    String? query,
    ReclamationStatus? status,
    ReclamationCategory? category,
    ReclamationPriority? priority,
  }) async {
    final params = <String, String>{};
    if (query?.isNotEmpty == true) params['query'] = query!;
    if (status != null) params['status'] = status.name;
    if (category != null) params['category'] = category.name;
    if (priority != null) params['priority'] = priority.name;
    final uri = Uri.parse(ApiConfig.reclamationsEndpoint).replace(queryParameters: params);
    final response = await http.get(uri, headers: headers(userId: userId, role: role)).timeout(const Duration(seconds: 8));
    return _list(response, (json) => ReclamationModel.fromJson(json));
  }

  Future<ReclamationModel> create(ReclamationModel reclamation, {required String userId, required String role}) async {
    final response = await http.post(
      Uri.parse(ApiConfig.reclamationsEndpoint),
      headers: headers(userId: userId, role: role, name: reclamation.requesterName),
      body: jsonEncode(reclamation.toCreateJson()),
    ).timeout(const Duration(seconds: 8));
    return _object(response, ReclamationModel.fromJson);
  }

  Future<ReclamationModel> update(String id, ReclamationModel reclamation, {required String userId}) async {
    final response = await http.put(
      Uri.parse('${ApiConfig.reclamationsEndpoint}/$id'),
      headers: headers(userId: userId, role: 'ETUDIANT', name: reclamation.requesterName),
      body: jsonEncode(reclamation.toCreateJson()),
    ).timeout(const Duration(seconds: 8));
    return _object(response, ReclamationModel.fromJson);
  }

  Future<ReclamationModel> action(String id, String action, Map<String, dynamic> payload,
      {required String userId, required String role, String name = ''}) async {
    final response = await http.patch(
      Uri.parse('${ApiConfig.reclamationsEndpoint}/$id/$action'),
      headers: headers(userId: userId, role: role, name: name),
      body: jsonEncode(payload),
    ).timeout(const Duration(seconds: 8));
    return _object(response, ReclamationModel.fromJson);
  }

  Future<ReclamationResponseModel> respond(String id, String message, bool requestInfo,
      {required String userId, required String role, String name = ''}) async {
    final response = await http.post(
      Uri.parse('${ApiConfig.reclamationsEndpoint}/$id/${requestInfo ? 'request-information' : 'responses'}'),
      headers: headers(userId: userId, role: role, name: name),
      body: jsonEncode({'message': message, 'additionalInfoRequest': requestInfo}),
    ).timeout(const Duration(seconds: 8));
    return _object(response, ReclamationResponseModel.fromJson);
  }

  Future<List<ReclamationResponseModel>> responses(String id, {required String userId, required String role}) async =>
      _list(await http.get(Uri.parse('${ApiConfig.reclamationsEndpoint}/$id/responses'),
          headers: headers(userId: userId, role: role)).timeout(const Duration(seconds: 8)),
          (json) => ReclamationResponseModel.fromJson(json));

  Future<List<ReclamationHistoryModel>> history(String id, {required String userId, required String role}) async =>
      _list(await http.get(Uri.parse('${ApiConfig.reclamationsEndpoint}/$id/history'),
          headers: headers(userId: userId, role: role)).timeout(const Duration(seconds: 8)),
          (json) => ReclamationHistoryModel.fromJson(json));

  Future<Map<String, dynamic>> stats({required String userId, required String role}) async {
    final response = await http.get(Uri.parse('${ApiConfig.reclamationsEndpoint}/stats'),
        headers: headers(userId: userId, role: role)).timeout(const Duration(seconds: 8));
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    }
    throw Exception(_error(response));
  }

  Future<List<ReclamationNotificationModel>> notifications({required String userId}) async =>
      _list(await http.get(Uri.parse('${ApiConfig.reclamationsEndpoint}/notifications'),
          headers: headers(userId: userId, role: 'ETUDIANT')).timeout(const Duration(seconds: 8)),
          (json) => ReclamationNotificationModel.fromJson(json));

  Future<Map<String, String>> uploadAttachment(Uint8List bytes, String fileName) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/files/upload');
    final request = http.MultipartRequest('POST', uri);
    request.fields['category'] = 'reclamation';
    request.files.add(http.MultipartFile.fromBytes('file', bytes, filename: fileName));
    final streamed = await request.send().timeout(const Duration(seconds: 15));
    final body = await streamed.stream.bytesToString();
    if (streamed.statusCode >= 200 && streamed.statusCode < 300) {
      final decoded = jsonDecode(body) as Map<String, dynamic>;
      return {'fileId': decoded['fileId']?.toString() ?? '', 'fileName': decoded['fileName']?.toString() ?? fileName};
    }
    throw Exception(_extractError(body));
  }

  T _object<T>(http.Response response, T Function(Map<String, dynamic>) parser) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return parser(jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>);
    }
    throw Exception(_extractError(response.body));
  }

  List<T> _list<T>(http.Response response, T Function(Map<String, dynamic>) parser) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      final data = jsonDecode(utf8.decode(response.bodyBytes)) as List<dynamic>;
      return data.map((item) => parser(item as Map<String, dynamic>)).toList();
    }
    throw Exception(_extractError(response.body));
  }

  String _extractError(String body) {
    try {
      final json = jsonDecode(body);
      if (json is Map && json['error'] != null) return json['error'].toString();
    } catch (_) {}
    return body.isEmpty ? 'Erreur serveur' : body;
  }

  String _error(http.Response response) => _extractError(response.body);
}
