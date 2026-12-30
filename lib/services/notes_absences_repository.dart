import 'package:flutter/foundation.dart';
import '../models/course_schedule_models.dart';
import '../models/notes_absences_models.dart';
import '../models/student_model.dart';
import 'api_config.dart';
import 'notes_absences_api_service.dart';
import 'student_api_service.dart';
import 'student_repository.dart';

class NotesAbsencesRepository extends ChangeNotifier {
  static final NotesAbsencesRepository _instance =
      NotesAbsencesRepository._internal();
  factory NotesAbsencesRepository() => _instance;

  final NotesAbsencesApiService _api = NotesAbsencesApiService();

  NotesAbsencesRepository._internal() {
    _initSeedData();
    if (ApiConfig.isOnline) {
      syncWithBackend();
    }
  }

  final List<NoteRecordModel> _notes = [];
  final List<AbsenceRecordModel> _absences = [];
  bool _isSyncing = false;

  bool get isSyncing => _isSyncing;
  List<NoteRecordModel> get notes => List.unmodifiable(_notes);
  List<AbsenceRecordModel> get absences => List.unmodifiable(_absences);

  Future<void> syncWithBackend() async {
    if (!ApiConfig.isOnline) return;
    _isSyncing = true;
    notifyListeners();
    try {
      final results = await Future.wait([
        _api.fetchNotes(),
        _api.fetchAbsences(),
      ]);
      _notes
        ..clear()
        ..addAll(results[0] as List<NoteRecordModel>);
      _absences
        ..clear()
        ..addAll(results[1] as List<AbsenceRecordModel>);
    } catch (e) {
      debugPrint('Module 4 mode hors-ligne / Erreur Spring Boot : $e');
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  // --- CRUD Notes ---

  Future<void> addNote(NoteRecordModel note) async {
    if (note.valeur < 0 || note.valeur > 20) {
      throw Exception('La note doit être comprise entre 0 et 20.');
    }
    var toSave = note;
    if (ApiConfig.isOnline) {
      try {
        toSave = await _api.createNote(note);
      } on ApiBusinessException {
        rethrow;
      } catch (e) {
        debugPrint('Création note locale : $e');
      }
    }
    _notes.insert(0, toSave);
    notifyListeners();
  }

  Future<void> updateNote(NoteRecordModel note) async {
    if (note.valeur < 0 || note.valeur > 20) {
      throw Exception('La note doit être comprise entre 0 et 20.');
    }
    final index = _notes.indexWhere((n) => n.id == note.id);
    if (index == -1) throw Exception('Note introuvable.');
    var toSave = note;
    if (ApiConfig.isOnline) {
      try {
        toSave = await _api.updateNote(note);
      } on ApiBusinessException {
        rethrow;
      } catch (e) {
        debugPrint('Mise à jour note locale : $e');
      }
    }
    _notes[index] = toSave;
    notifyListeners();
  }

  Future<void> deleteNote(String id) async {
    if (ApiConfig.isOnline) {
      try {
        await _api.deleteNote(id);
      } on ApiBusinessException {
        rethrow;
      } catch (e) {
        debugPrint('Suppression note locale : $e');
      }
    }
    _notes.removeWhere((n) => n.id == id);
    notifyListeners();
  }

  // --- CRUD Absences & Appel depuis Module 3 ---

  Future<void> addAbsence(AbsenceRecordModel absence) async {
    var toSave = absence;
    if (ApiConfig.isOnline) {
      try {
        toSave = await _api.createAbsence(absence);
      } on ApiBusinessException {
        rethrow;
      } catch (e) {
        debugPrint('Enregistrement absence locale : $e');
      }
    }
    _absences.insert(0, toSave);
    notifyListeners();
  }

  /// Enregistre les absences pour une séance du module Planning (Module 3)
  Future<int> recordSessionRollCall({
    required ScheduleSessionModel session,
    required List<Student> absentStudents,
  }) async {
    int count = 0;
    final heureRange = '${session.heureDebut} - ${session.heureFin}';
    final matiereLabel = session.matiereLibelle.isNotEmpty
        ? session.matiereLibelle
        : session.matiereCode;

    for (final student in absentStudents) {
      final alreadyRecorded = _absences.any((a) =>
          a.studentId == student.id &&
          (a.sessionId == session.id ||
              (a.matiereNom == matiereLabel &&
                  a.date.year == session.date.year &&
                  a.date.month == session.date.month &&
                  a.date.day == session.date.day &&
                  a.heure == heureRange)));
      if (alreadyRecorded) continue;

      final abs = AbsenceRecordModel(
        id: 'abs_${DateTime.now().microsecondsSinceEpoch}_$count',
        studentId: student.id,
        studentNom: student.nomComplet,
        sessionId: session.id,
        matiereNom: matiereLabel,
        classe: session.classe,
        date: session.date,
        heure: heureRange,
        statut: AbsenceStatut.non_justifiee,
        enseignantNom: session.enseignantNom,
      );
      await addAbsence(abs);
      count++;
    }
    return count;
  }

  Future<void> updateAbsenceJustification(
    String id, {
    required AbsenceStatut statut,
    String? motif,
  }) async {
    final index = _absences.indexWhere((a) => a.id == id);
    if (index == -1) throw Exception('Absence introuvable.');
    var updated = _absences[index].copyWith(
      statut: statut,
      motifJustification: motif,
    );
    if (ApiConfig.isOnline) {
      try {
        updated = await _api.justifyAbsence(id, statut: statut, motif: motif);
      } catch (e) {
        debugPrint('Justification locale : $e');
      }
    }
    _absences[index] = updated;
    notifyListeners();
  }

  Future<void> deleteAbsence(String id) async {
    if (ApiConfig.isOnline) {
      try {
        await _api.deleteAbsence(id);
      } catch (e) {
        debugPrint('Suppression absence locale : $e');
      }
    }
    _absences.removeWhere((a) => a.id == id);
    notifyListeners();
  }

  // --- Calculs Moyennes, Classements & Synchronisation Module 1 ---

  double computeStudentAverage(String studentId, {String? semestre}) {
    final list = _notes.where((n) =>
        n.studentId == studentId &&
        (semestre == null || semestre == 'Tous' || n.semestre == semestre));
    if (list.isEmpty) {
      final student = StudentRepository()
          .activeDirectoryStudents
          .where((s) => s.id == studentId)
          .firstOrNull;
      return student?.latestRecord?.average ?? 0.0;
    }
    double weightedSum = 0;
    double totalCoef = 0;
    for (final n in list) {
      weightedSum += n.valeur * n.coefficient;
      totalCoef += n.coefficient;
    }
    if (totalCoef == 0) return 0.0;
    return double.parse((weightedSum / totalCoef).toStringAsFixed(2));
  }

  Map<String, double> computeStudentSubjectAverages(String studentId,
      {String? semestre}) {
    final list = _notes.where((n) =>
        n.studentId == studentId &&
        (semestre == null || semestre == 'Tous' || n.semestre == semestre));
    final bySubject = <String, List<NoteRecordModel>>{};
    for (final n in list) {
      bySubject.putIfAbsent(n.matiereNom, () => []).add(n);
    }
    final result = <String, double>{};
    bySubject.forEach((subj, entries) {
      final sum = entries.fold<double>(
          0, (acc, e) => acc + e.valeur * e.coefficient);
      final coef = entries.fold<double>(0, (acc, e) => acc + e.coefficient);
      result[subj] = double.parse((sum / (coef > 0 ? coef : 1)).toStringAsFixed(2));
    });
    return result;
  }

  List<StudentAcademicRankingEntry> computeClassRankings(String? classeFilter) {
    final students = StudentRepository().activeDirectoryStudents.where((s) {
      if (classeFilter == null || classeFilter == 'Toutes') return true;
      return s.classe == classeFilter;
    }).toList();

    final byClass = <String, List<Student>>{};
    for (final s in students) {
      byClass.putIfAbsent(s.classe, () => []).add(s);
    }

    final rankings = <StudentAcademicRankingEntry>[];
    byClass.forEach((cls, group) {
      final scored = group.map((s) {
        final avg = computeStudentAverage(s.id);
        final unj = _absences
            .where((a) =>
                a.studentId == s.id &&
                a.statut == AbsenceStatut.non_justifiee)
            .length;
        return (student: s, avg: avg, unj: unj);
      }).toList()
        ..sort((a, b) => b.avg.compareTo(a.avg));

      for (int i = 0; i < scored.length; i++) {
        rankings.add(StudentAcademicRankingEntry(
          studentId: scored[i].student.id,
          matricule: scored[i].student.matricule,
          studentNom: scored[i].student.nomComplet,
          classe: cls,
          average: scored[i].avg,
          rank: i + 1,
          totalClassmates: scored.length,
          unjustifiedAbsences: scored[i].unj,
        ));
      }
    });
    return rankings..sort((a, b) => b.average.compareTo(a.average));
  }

  /// Classement dans toute la faculté (toutes classes confondues)
  List<StudentAcademicRankingEntry> computeFacultyRankings() {
    final students = StudentRepository().activeDirectoryStudents;
    final scored = students.map((s) {
      final avg = computeStudentAverage(s.id);
      final unj = _absences
          .where((a) =>
              a.studentId == s.id && a.statut == AbsenceStatut.non_justifiee)
          .length;
      return (student: s, avg: avg, unj: unj);
    }).toList()
      ..sort((a, b) => b.avg.compareTo(a.avg));

    return [
      for (int i = 0; i < scored.length; i++)
        StudentAcademicRankingEntry(
          studentId: scored[i].student.id,
          matricule: scored[i].student.matricule,
          studentNom: scored[i].student.nomComplet,
          classe: scored[i].student.classe,
          average: scored[i].avg,
          rank: i + 1,
          totalClassmates: scored.length,
          unjustifiedAbsences: scored[i].unj,
        ),
    ];
  }

  /// Résumé anonyme du classement (classe + toute la fac) pour un étudiant
  StudentRankingSummary getStudentRankingSummary(Student student) {
    final classList = computeClassRankings(student.classe);
    final classEntry =
        classList.where((r) => r.studentId == student.id).firstOrNull;
    final classAvgMean = classList.isEmpty
        ? computeStudentAverage(student.id)
        : double.parse((classList.fold<double>(0, (s, r) => s + r.average) /
                classList.length)
            .toStringAsFixed(2));

    final facList = computeFacultyRankings();
    final facEntry =
        facList.where((r) => r.studentId == student.id).firstOrNull;
    final facAvgMean = facList.isEmpty
        ? computeStudentAverage(student.id)
        : double.parse((facList.fold<double>(0, (s, r) => s + r.average) /
                facList.length)
            .toStringAsFixed(2));

    final myAvg = computeStudentAverage(student.id);
    return StudentRankingSummary(
      studentId: student.id,
      classe: student.classe,
      average: myAvg,
      classRank: classEntry?.rank ?? 1,
      classTotal: classEntry?.totalClassmates ?? 1,
      classAverage: classAvgMean,
      facultyRank: facEntry?.rank ?? 1,
      facultyTotal: facEntry?.totalClassmates ?? 1,
      facultyAverage: facAvgMean,
    );
  }

  /// Publie les notes agrégées vers Module 1 (Student.historique & statut)
  Future<void> publishAnnualResultToStudent(
    Student student, {
    String academicYear = '2025-2026',
  }) async {
    final studentNotes =
        _notes.where((n) => n.studentId == student.id).toList();
    if (studentNotes.isEmpty) {
      throw Exception(
          'Aucune note saisie pour ${student.nomComplet} afin de publier son relevé.');
    }

    if (ApiConfig.isOnline) {
      try {
        await _api.publishAnnualResult(student.id, academicYear: academicYear);
        await StudentRepository().syncWithBackend();
        notifyListeners();
        return;
      } on ApiBusinessException {
        rethrow;
      } catch (e) {
        debugPrint('Publication locale (backend indisponible) : $e');
      }
    }

    final bySubject = <String, List<NoteRecordModel>>{};
    for (final n in studentNotes) {
      bySubject.putIfAbsent(n.matiereNom, () => []).add(n);
    }

    final grades = <SubjectGrade>[];
    double weightedTotal = 0;
    double coefTotal = 0;
    bySubject.forEach((subj, entries) {
      final sSum =
          entries.fold<double>(0, (acc, e) => acc + e.valeur * e.coefficient);
      final sCoef = entries.fold<double>(0, (acc, e) => acc + e.coefficient);
      final sAvg = double.parse(
          (sSum / (sCoef > 0 ? sCoef : 1)).toStringAsFixed(2));
      final code = entries.first.matiereCode ??
          subj.substring(0, subj.length >= 4 ? 4 : subj.length).toUpperCase();
      grades.add(SubjectGrade(
        subjectCode: code,
        subjectName: subj,
        coefficient: sCoef,
        grade: sAvg,
      ));
      weightedTotal += sAvg * sCoef;
      coefTotal += sCoef;
    });

    final overallAvg = double.parse(
        (weightedTotal / (coefTotal > 0 ? coefTotal : 1)).toStringAsFixed(2));
    final rankings = computeClassRankings(student.classe);
    final entry =
        rankings.where((r) => r.studentId == student.id).firstOrNull;
    final annualResult =
        overallAvg >= 10.0 ? AnnualResult.admis : AnnualResult.redoublant;
    final mention = overallAvg >= 16
        ? 'Très Bien'
        : (overallAvg >= 14
            ? 'Bien'
            : (overallAvg >= 12
                ? 'Assez Bien'
                : (overallAvg >= 10 ? 'Passable' : 'Insuffisant')));
    final decision = annualResult == AnnualResult.admis
        ? (student.currentYear >= student.programDurationYears
            ? 'Diplômé'
            : 'Admis année suivante')
        : 'Redoublant';

    final record = AcademicYearRecord(
      academicYear: academicYear,
      yearNumber: student.currentYear,
      level: student.niveau,
      className: student.classe,
      average: overallAvg,
      rank: entry?.rank ?? 1,
      totalStudents: entry?.totalClassmates ?? 1,
      annualResult: annualResult,
      mention: mention,
      decision: decision,
      grades: grades,
    );

    await StudentRepository().applyAnnualResult(student.id, record);
    notifyListeners();
  }

  int get pendingJustificationsCount =>
      _absences.where((a) => a.statut == AbsenceStatut.en_attente).length;

  int get unjustifiedAbsencesCount =>
      _absences.where((a) => a.statut == AbsenceStatut.non_justifiee).length;

  void _initSeedData() {
    final now = DateTime.now();
    _notes.addAll([
      NoteRecordModel(
        id: 'note_01',
        studentId: 'std_01',
        studentNom: 'Yasmine Benali',
        matiereCode: 'GL301',
        matiereNom: 'Architecture Microservices',
        classe: 'L3-GL-A',
        valeur: 16.5,
        coefficient: 3.0,
        type: 'Examen',
        semestre: 'S1',
        academicYear: '2025-2026',
        yearNumber: 3,
        date: now.subtract(const Duration(days: 12)),
        enseignantNom: 'Dr. Nadia Benjelloun',
      ),
      NoteRecordModel(
        id: 'note_02',
        studentId: 'std_01',
        studentNom: 'Yasmine Benali',
        matiereCode: 'GL302',
        matiereNom: 'Développement Mobile Flutter',
        classe: 'L3-GL-A',
        valeur: 17.25,
        coefficient: 2.5,
        type: 'TP',
        semestre: 'S1',
        academicYear: '2025-2026',
        yearNumber: 3,
        date: now.subtract(const Duration(days: 8)),
        enseignantNom: 'Pr. Youssef El Fassi',
      ),
      NoteRecordModel(
        id: 'note_03',
        studentId: 'std_02',
        studentNom: 'Karim El Amrani',
        matiereCode: 'IA401',
        matiereNom: 'Machine Learning & NLP',
        classe: 'M1-DS',
        valeur: 15.0,
        coefficient: 3.0,
        type: 'DS',
        semestre: 'S1',
        academicYear: '2025-2026',
        yearNumber: 1,
        date: now.subtract(const Duration(days: 6)),
        enseignantNom: 'Pr. Mehdi Khelifi',
      ),
      NoteRecordModel(
        id: 'note_04',
        studentId: 'std_03',
        studentNom: 'Salma Tazi',
        matiereCode: 'SRI301',
        matiereNom: 'Administration Réseaux & Cloud',
        classe: 'L3-SRI-A',
        valeur: 9.25,
        coefficient: 2.0,
        type: 'Examen',
        semestre: 'S1',
        academicYear: '2025-2026',
        yearNumber: 3,
        date: now.subtract(const Duration(days: 4)),
        enseignantNom: 'Ing. Hicham Berrada',
      ),
      NoteRecordModel(
        id: 'note_05',
        studentId: 'std_01',
        studentNom: 'Yasmine Benali',
        matiereCode: 'GL303',
        matiereNom: 'Tests Logiciels & Qualité',
        classe: 'L3-GL-A',
        valeur: 16.0,
        coefficient: 2.5,
        type: 'Examen',
        semestre: 'S1',
        academicYear: '2025-2026',
        yearNumber: 3,
        date: now.subtract(const Duration(days: 2)),
        enseignantNom: 'Pr. Chaima Mansour',
      ),
    ]);

    _absences.addAll([
      AbsenceRecordModel(
        id: 'abs_01',
        studentId: 'std_01',
        studentNom: 'Yasmine Benali',
        matiereNom: 'Architecture Microservices',
        classe: 'L3-GL-A',
        date: now.subtract(const Duration(days: 5)),
        heure: '08:30 - 10:30',
        statut: AbsenceStatut.justifiee,
        motifJustification: 'Certificat médical déposé',
        enseignantNom: 'Dr. Nadia Benjelloun',
      ),
      AbsenceRecordModel(
        id: 'abs_02',
        studentId: 'std_03',
        studentNom: 'Salma Tazi',
        matiereNom: 'Administration Réseaux & Cloud',
        classe: 'L3-SRI-A',
        date: now.subtract(const Duration(days: 3)),
        heure: '10:45 - 12:45',
        statut: AbsenceStatut.en_attente,
        motifJustification: 'Convocation administrative',
        enseignantNom: 'Ing. Hicham Berrada',
      ),
      AbsenceRecordModel(
        id: 'abs_03',
        studentId: 'std_04',
        studentNom: 'Omar Benjelloun',
        matiereNom: 'Cybersécurité Offensive',
        classe: 'M2-CYBER',
        date: now.subtract(const Duration(days: 2)),
        heure: '14:00 - 16:00',
        statut: AbsenceStatut.non_justifiee,
        enseignantNom: 'Dr. Salma Alaoui',
      ),
      AbsenceRecordModel(
        id: 'abs_04',
        studentId: 'std_01',
        studentNom: 'Yasmine Benali',
        sessionId: 'ses_08',
        matiereNom: 'Tests Logiciels & Qualité',
        classe: 'L3-GL-A',
        date: now.subtract(const Duration(days: 1)),
        heure: '10:45 - 12:45',
        statut: AbsenceStatut.non_justifiee,
        enseignantNom: 'Pr. Chaima Mansour',
      ),
    ]);
  }
}
