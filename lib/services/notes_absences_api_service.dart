import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/notes_absences_models.dart';
import 'api_config.dart';
import 'student_api_service.dart';

class NotesAbsencesApiService {
  static const Duration _timeout = ApiConfig.requestTimeout;

  String _extractError(http.Response response, String fallback) {
    if (response.body.isNotEmpty) {
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          return decoded['message']?.toString() ??
              decoded['error']?.toString() ??
              fallback;
        }
      } catch (_) {}
    }
    return '$fallback (${response.statusCode})';
  }

  Future<List<NoteRecordModel>> fetchNotes({
    String? studentId,
    String? classe,
    String? matiere,
  }) async {
    final params = <String, String>{
      if (studentId != null && studentId.isNotEmpty) 'studentId': studentId,
      if (classe != null && classe.isNotEmpty) 'classe': classe,
      if (matiere != null && matiere.isNotEmpty) 'matiere': matiere,
    };
    final uri = Uri.parse(ApiConfig.notesEndpoint)
        .replace(queryParameters: params.isEmpty ? null : params);
    final res = await http.get(uri, headers: ApiConfig.headers).timeout(_timeout);
    if (res.statusCode == 200) {
      final list = jsonDecode(utf8.decode(res.bodyBytes)) as List<dynamic>;
      return list
          .map((e) => NoteRecordModel.fromMap(e as Map<String, dynamic>))
          .toList();
    }
    throw Exception(_extractError(res, 'Erreur lors du chargement des notes'));
  }

  Future<NoteRecordModel> createNote(NoteRecordModel note) async {
    final res = await http
        .post(
          Uri.parse(ApiConfig.notesEndpoint),
          headers: ApiConfig.headers,
          body: jsonEncode(note.toMap()),
        )
        .timeout(_timeout);
    if (res.statusCode == 200 || res.statusCode == 201) {
      return NoteRecordModel.fromMap(
          jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>);
    }
    if (res.statusCode == 400 || res.statusCode == 403 || res.statusCode == 409) {
      throw ApiBusinessException(
          _extractError(res, 'Règle métier non respectée'));
    }
    throw Exception(_extractError(res, 'Erreur création note'));
  }

  Future<NoteRecordModel> updateNote(NoteRecordModel note) async {
    final res = await http
        .put(
          Uri.parse('${ApiConfig.notesEndpoint}/${note.id}'),
          headers: ApiConfig.headers,
          body: jsonEncode(note.toMap()),
        )
        .timeout(_timeout);
    if (res.statusCode == 200) {
      return NoteRecordModel.fromMap(
          jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>);
    }
    if (res.statusCode == 400 || res.statusCode == 403 || res.statusCode == 409) {
      throw ApiBusinessException(
          _extractError(res, 'Règle métier non respectée'));
    }
    throw Exception(_extractError(res, 'Erreur mise à jour note'));
  }

  Future<void> deleteNote(String id) async {
    final res = await http
        .delete(
          Uri.parse('${ApiConfig.notesEndpoint}/$id'),
          headers: ApiConfig.headers,
        )
        .timeout(_timeout);
    if (res.statusCode != 200 && res.statusCode != 204) {
      if (res.statusCode == 400 || res.statusCode == 403) {
        throw ApiBusinessException(_extractError(res, 'Suppression refusée'));
      }
      throw Exception(_extractError(res, 'Erreur suppression note'));
    }
  }

  Future<void> publishAnnualResult(
    String studentId, {
    String academicYear = '2025-2026',
  }) async {
    final uri = Uri.parse(
            '${ApiConfig.notesEndpoint}/publish-annual-result/$studentId')
        .replace(queryParameters: {'academicYear': academicYear});
    final res =
        await http.post(uri, headers: ApiConfig.headers).timeout(_timeout);
    if (res.statusCode == 200) {
      return;
    }
    if (res.statusCode == 400 || res.statusCode == 403) {
      throw ApiBusinessException(_extractError(res, 'Publication refusée'));
    }
    throw Exception(_extractError(res, 'Erreur publication résultat annuel'));
  }

  Future<List<AbsenceRecordModel>> fetchAbsences({
    String? studentId,
    String? classe,
    String? statut,
  }) async {
    final params = <String, String>{
      if (studentId != null && studentId.isNotEmpty) 'studentId': studentId,
      if (classe != null && classe.isNotEmpty) 'classe': classe,
      if (statut != null && statut.isNotEmpty) 'statut': statut,
    };
    final uri = Uri.parse(ApiConfig.absencesEndpoint)
        .replace(queryParameters: params.isEmpty ? null : params);
    final res = await http.get(uri, headers: ApiConfig.headers).timeout(_timeout);
    if (res.statusCode == 200) {
      final list = jsonDecode(utf8.decode(res.bodyBytes)) as List<dynamic>;
      return list
          .map((e) => AbsenceRecordModel.fromMap(e as Map<String, dynamic>))
          .toList();
    }
    throw Exception(_extractError(res, 'Erreur chargement des absences'));
  }

  Future<AbsenceRecordModel> createAbsence(AbsenceRecordModel absence) async {
    final res = await http
        .post(
          Uri.parse(ApiConfig.absencesEndpoint),
          headers: ApiConfig.headers,
          body: jsonEncode(absence.toMap()),
        )
        .timeout(_timeout);
    if (res.statusCode == 200 || res.statusCode == 201) {
      return AbsenceRecordModel.fromMap(
          jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>);
    }
    if (res.statusCode == 400 || res.statusCode == 403) {
      throw ApiBusinessException(
          _extractError(res, 'Enregistrement absence refusé'));
    }
    throw Exception(_extractError(res, 'Erreur création absence'));
  }

  Future<AbsenceRecordModel> justifyAbsence(
    String id, {
    required AbsenceStatut statut,
    String? motif,
  }) async {
    final res = await http
        .patch(
          Uri.parse('${ApiConfig.absencesEndpoint}/$id/justify'),
          headers: ApiConfig.headers,
          body: jsonEncode({
            'statut': statut.name,
            if (motif != null) 'motifJustification': motif,
          }),
        )
        .timeout(_timeout);
    if (res.statusCode == 200) {
      return AbsenceRecordModel.fromMap(
          jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>);
    }
    throw Exception(_extractError(res, 'Erreur justification absence'));
  }

  Future<void> deleteAbsence(String id) async {
    final res = await http
        .delete(
          Uri.parse('${ApiConfig.absencesEndpoint}/$id'),
          headers: ApiConfig.headers,
        )
        .timeout(_timeout);
    if (res.statusCode != 200 && res.statusCode != 204) {
      throw Exception(_extractError(res, 'Erreur suppression absence'));
    }
  }
}
