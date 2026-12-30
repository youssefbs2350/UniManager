import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../models/course_schedule_models.dart';
import 'api_config.dart';
import 'browser_download_stub.dart'
    if (dart.library.html) 'browser_download_web.dart';
import 'course_schedule_api_service.dart';
import 'course_schedule_repository.dart';

class TimetableExportHelper {
  static Future<Uint8List> buildExportBytes({
    required bool isTeacher,
    String? target,
    DateTime? startDate,
    DateTime? endDate,
    String format = 'pdf',
  }) async {
    if (ApiConfig.isOnline) {
      try {
        return await CourseScheduleApiService().exportTimetableBytes(
          isTeacher: isTeacher,
          target: target,
          startDate: startDate,
          endDate: endDate,
          format: format,
        );
      } catch (e) {
        debugPrint('Export local (backend indisponible) : $e');
      }
    }

    final sessions = CourseScheduleRepository().getSessionsForExport(
      isTeacher: isTeacher,
      target: target,
      startDate: startDate,
      endDate: endDate,
    );

    if (format == 'csv') {
      return generateCsvBytes(sessions);
    }
    return generatePdfBytes(
      scopeLabel: isTeacher ? 'Enseignant' : 'Classe',
      targetName: (target == null || target.isEmpty)
          ? (isTeacher ? 'Tous les enseignants' : 'Toutes les classes')
          : target,
      startDate: startDate,
      endDate: endDate,
      sessions: sessions,
    );
  }

  static Future<String?> saveExportFile({
    required bool isTeacher,
    String? target,
    DateTime? startDate,
    DateTime? endDate,
    String format = 'pdf',
  }) async {
    final bytes = await buildExportBytes(
      isTeacher: isTeacher,
      target: target,
      startDate: startDate,
      endDate: endDate,
      format: format,
    );

    final prefix = isTeacher ? 'emploi_enseignant' : 'emploi_classe';
    final rawSlug = (target == null || target.isEmpty) ? 'tous' : target;
    final safeSlug = rawSlug.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
    final fileName = '${prefix}_$safeSlug.$format';

    if (kIsWeb) {
      final mime = format == 'csv' ? 'text/csv;charset=utf-8' : 'application/pdf';
      return triggerBrowserDownload(bytes, fileName, mime);
    }

    return FilePicker.platform.saveFile(
      dialogTitle: 'Enregistrer l\'emploi du temps ($format)',
      fileName: fileName,
      type: FileType.custom,
      allowedExtensions: [format],
      bytes: bytes,
    );
  }

  static Future<Uint8List> generatePdfBytes({
    required String scopeLabel,
    required String targetName,
    DateTime? startDate,
    DateTime? endDate,
    required List<ScheduleSessionModel> sessions,
  }) async {
    final doc = pw.Document();
    final primary = PdfColor.fromInt(0xFF1E3A8A);
    final headerBg = PdfColor.fromInt(0xFFF1F5F9);
    final borderColor = PdfColor.fromInt(0xFFCBD5E1);

    String fmtDate(DateTime d) =>
        '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

    final totalHours =
        sessions.fold<double>(0.0, (acc, s) => acc + s.durationHours);
    final periodText = (startDate != null && endDate != null)
        ? 'Période : ${fmtDate(startDate)} au ${fmtDate(endDate)}'
        : 'Planning complet';

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(24),
        build: (context) => [
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.all(14),
            decoration: pw.BoxDecoration(
              color: primary,
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'UniManager - Emploi du temps ($scopeLabel)',
                  style: pw.TextStyle(
                    color: PdfColors.white,
                    fontSize: 16,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  '$targetName   |   $periodText',
                  style: const pw.TextStyle(
                    color: PdfColors.lightBlue100,
                    fontSize: 10.5,
                  ),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 12),
          pw.Text(
            'Séances : ${sessions.length}   |   Volume horaire total : ${totalHours.toStringAsFixed(1)} h',
            style: pw.TextStyle(
              fontSize: 10.5,
              fontWeight: pw.FontWeight.bold,
              color: PdfColor.fromInt(0xFF0F172A),
            ),
          ),
          pw.SizedBox(height: 10),
          if (sessions.isEmpty)
            pw.Text('Aucune séance programmée pour cette sélection.')
          else
            pw.TableHelper.fromTextArray(
              border: pw.TableBorder.all(color: borderColor, width: 0.6),
              headerStyle: pw.TextStyle(
                color: PdfColors.white,
                fontWeight: pw.FontWeight.bold,
                fontSize: 9.5,
              ),
              headerDecoration: pw.BoxDecoration(color: primary),
              cellStyle: const pw.TextStyle(fontSize: 9),
              oddRowDecoration: pw.BoxDecoration(color: headerBg),
              cellPadding:
                  const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
              headers: [
                'Date',
                'Horaires',
                'Type',
                'Matière',
                'Classe / Groupe',
                'Enseignant',
                'Salle',
              ],
              data: sessions.map((s) {
                final subj = s.matiereCode.isNotEmpty
                    ? '[${s.matiereCode}] ${s.matiereLibelle}'
                    : s.matiereLibelle;
                return [
                  fmtDate(s.date),
                  '${s.heureDebut} - ${s.heureFin}',
                  s.typeSeance.label,
                  subj,
                  '${s.classe} (${s.groupe})',
                  s.enseignantNom,
                  s.salleNom.isNotEmpty ? s.salleNom : s.salleId,
                ];
              }).toList(),
            ),
        ],
      ),
    );

    return doc.save();
  }

  static Uint8List generateCsvBytes(List<ScheduleSessionModel> sessions) {
    final buffer = StringBuffer('\uFEFF');
    buffer.writeln(
        'Date;HeureDebut;HeureFin;Type;CodeMatiere;Matiere;Classe;Groupe;Enseignant;Salle;Statut');
    for (final s in sessions) {
      final dateStr =
          '${s.date.day.toString().padLeft(2, '0')}/${s.date.month.toString().padLeft(2, '0')}/${s.date.year}';
      buffer.writeln([
        dateStr,
        s.heureDebut,
        s.heureFin,
        s.typeSeance.label,
        s.matiereCode.replaceAll(';', ','),
        s.matiereLibelle.replaceAll(';', ','),
        s.classe.replaceAll(';', ','),
        s.groupe.replaceAll(';', ','),
        s.enseignantNom.replaceAll(';', ','),
        s.salleNom.replaceAll(';', ','),
        s.statut.label,
      ].join(';'));
    }
    return Uint8List.fromList(utf8.encode(buffer.toString()));
  }
}
