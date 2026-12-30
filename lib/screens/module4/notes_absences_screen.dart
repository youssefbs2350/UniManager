import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../../models/course_schedule_models.dart';
import '../../models/notes_absences_models.dart';
import '../../models/student_model.dart';
import '../../services/course_schedule_repository.dart';
import '../../services/notes_absences_repository.dart';
import '../../services/student_repository.dart';
import '../../services/user_session_controller.dart';
import '../../theme/app_theme.dart';
import '../../widgets/stat_card.dart';

class NotesAbsencesScreen extends StatefulWidget {
  const NotesAbsencesScreen({super.key});

  @override
  State<NotesAbsencesScreen> createState() => _NotesAbsencesScreenState();
}

class _NotesAbsencesScreenState extends State<NotesAbsencesScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final NotesAbsencesRepository _repo = NotesAbsencesRepository();
  final StudentRepository _studentRepo = StudentRepository();
  final CourseScheduleRepository _scheduleRepo = CourseScheduleRepository();
  final UserSessionController _session = UserSessionController();
  final ThemeController _themeController = ThemeController();

  String _selectedClasse = 'Toutes';
  String _selectedSemestre = 'Tous';
  String _selectedEvalType = 'Tous';
  String? _selectedStudentId;
  AbsenceStatut? _absenceStatusFilter;

  bool get _canManage => !_session.isStudentOnly;

  List<SubjectModel> get _visibleSubjects {
    if (_session.isTeacherOnly) {
      return _scheduleRepo.subjectsForTeacher(_session.teacherName);
    }
    return _scheduleRepo.subjects;
  }

  List<String> get _teacherAllowedClasses =>
      _scheduleRepo.classesForTeacher(_session.teacherName);

  bool _isNoteVisible(NoteRecordModel n) {
    if (_session.isStudentOnly &&
        _session.studentId.isNotEmpty &&
        n.studentId != _session.studentId) {
      return false;
    }
    if (_session.isTeacherOnly) {
      final allowedSubjects = _visibleSubjects;
      final matchesCreator = n.enseignantNom != null &&
          _scheduleRepo.teacherMatches(
              n.enseignantNom!, _session.teacherName);
      final matchesSubject = allowedSubjects.any((s) =>
          (n.matiereCode != null &&
              s.code.toUpperCase() == n.matiereCode!.toUpperCase()) ||
          s.libelle.toLowerCase() == n.matiereNom.toLowerCase());
      if (!matchesCreator && !matchesSubject) return false;
    }
    return true;
  }

  bool _isAbsenceVisible(AbsenceRecordModel a) {
    if (_session.isStudentOnly &&
        _session.studentId.isNotEmpty &&
        a.studentId != _session.studentId) {
      return false;
    }
    if (_session.isTeacherOnly) {
      final allowedSubjects = _visibleSubjects;
      final matchesCreator = a.enseignantNom != null &&
          _scheduleRepo.teacherMatches(
              a.enseignantNom!, _session.teacherName);
      final matchesSubject = allowedSubjects.any(
          (s) => s.libelle.toLowerCase() == a.matiereNom.toLowerCase());
      if (!matchesCreator && !matchesSubject) return false;
    }
    return true;
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  List<Student> get _visibleStudents {
    final all = _studentRepo.activeDirectoryStudents;
    if (_session.isStudentOnly && _session.studentId.isNotEmpty) {
      final own = all.where((s) => s.id == _session.studentId).toList();
      if (own.isNotEmpty) return own;
    }
    List<Student> scoped = all;
    if (_session.isTeacherOnly) {
      final teacherClasses = _teacherAllowedClasses;
      scoped = all.where((s) => teacherClasses.contains(s.classe)).toList();
    }
    if (_selectedClasse == 'Toutes') return scoped;
    return scoped.where((s) => s.classe == _selectedClasse).toList();
  }

  Student? get _activeStudent {
    final list = _visibleStudents;
    if (list.isEmpty) return null;
    if (_selectedStudentId != null) {
      final found = list.where((s) => s.id == _selectedStudentId).firstOrNull;
      if (found != null) return found;
    }
    return list.first;
  }

  Future<void> _exportTranscriptPdf(Student student) async {
    final doc = pw.Document();
    final subjectAvgs = _repo.computeStudentSubjectAverages(
      student.id,
      semestre: _selectedSemestre,
    );
    final overallAvg =
        _repo.computeStudentAverage(student.id, semestre: _selectedSemestre);
    final rankings = _repo.computeClassRankings(student.classe);
    final rankEntry =
        rankings.where((r) => r.studentId == student.id).firstOrNull;
    final notes = _repo.notes.where((n) => n.studentId == student.id).toList();

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (context) => [
          pw.Header(
            level: 0,
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('UniManager — Relevé de Notes',
                    style: pw.TextStyle(
                        fontSize: 18, fontWeight: pw.FontWeight.bold)),
                pw.Text('Année 2025-2026',
                    style: const pw.TextStyle(fontSize: 12)),
              ],
            ),
          ),
          pw.SizedBox(height: 8),
          pw.Text('Étudiant : ${student.nomComplet} (${student.matricule})'),
          pw.Text(
              'Filière : ${student.filiere}  |  Niveau : ${student.niveau}  |  Classe : ${student.classe}'),
          pw.Text(
              'Moyenne pondérée : ${overallAvg.toStringAsFixed(2)} / 20  |  Classement : ${rankEntry != null ? "${rankEntry.rank} / ${rankEntry.totalClassmates}" : "-"}'),
          pw.SizedBox(height: 14),
          pw.Text('Moyennes par matière',
              style:
                  pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 6),
          pw.TableHelper.fromTextArray(
            headers: const ['Matière', 'Moyenne / 20'],
            data: subjectAvgs.entries
                .map((e) => [e.key, e.value.toStringAsFixed(2)])
                .toList(),
          ),
          pw.SizedBox(height: 16),
          pw.Text('Détail des évaluations',
              style:
                  pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 6),
          pw.TableHelper.fromTextArray(
            headers: const ['Matière', 'Type', 'Sem.', 'Note', 'Coef.'],
            data: notes
                .map((n) => [
                      n.matiereNom,
                      n.type,
                      n.semestre,
                      n.valeur.toStringAsFixed(2),
                      n.coefficient.toStringAsFixed(1),
                    ])
                .toList(),
          ),
        ],
      ),
    );

    final bytes = await doc.save();
    await FilePicker.platform.saveFile(
      dialogTitle: 'Enregistrer le relevé PDF',
      fileName: 'releve_${student.matricule}.pdf',
      type: FileType.custom,
      allowedExtensions: ['pdf'],
      bytes: bytes,
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Relevé de notes PDF généré avec succès.'),
          backgroundColor: AppTheme.statusActive,
        ),
      );
    }
  }

  Future<void> _publishToModule1(Student student) async {
    try {
      await _repo.publishAnnualResultToStudent(student);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                'Résultat annuel publié & synchronisé avec le dossier de ${student.nomComplet} (Module 1).'),
            backgroundColor: AppTheme.statusActive,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceAll('Exception: ', '')),
            backgroundColor: AppTheme.statusError,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AnimatedBuilder(
      animation:
          Listenable.merge([_repo, _studentRepo, _scheduleRepo, _session]),
      builder: (context, _) {
        final classes = _session.isTeacherOnly
            ? ['Toutes', ..._teacherAllowedClasses]
            : [
                'Toutes',
                ...{
                  ..._studentRepo.activeDirectoryStudents.map((s) => s.classe),
                  ..._scheduleRepo.availableClasses,
                }
              ];

        return Scaffold(
          appBar: AppBar(
            leading: IconButton(
              icon: const Icon(Icons.menu),
              onPressed: () => Scaffold.of(context).openDrawer(),
            ),
            title: Row(
              children: [
                const Icon(Icons.fact_check_rounded, color: AppTheme.primaryBlue),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                      _session.isTeacherOnly
                          ? 'Notes, Examens & Absences'
                          : 'Notes, Moyennes & Absences',
                      overflow: TextOverflow.ellipsis),
                ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: _themeController.isDarkMode
                    ? 'Passer en mode jour'
                    : 'Passer en mode nuit',
                icon: Icon(
                  _themeController.isDarkMode
                      ? Icons.light_mode_outlined
                      : Icons.dark_mode_outlined,
                ),
                onPressed: _themeController.toggleTheme,
              ),
              IconButton(
                tooltip: 'Synchroniser',
                icon: const Icon(Icons.refresh_rounded),
                onPressed: () async {
                  await Future.wait([
                    _repo.syncWithBackend(),
                    _studentRepo.syncWithBackend(),
                    _scheduleRepo.syncAllWithBackend(),
                  ]);
                },
              ),
            ],
            bottom: TabBar(
              controller: _tabController,
              isScrollable: true,
              labelColor: isDark ? AppTheme.secondaryCyan : AppTheme.primaryBlue,
              indicatorColor:
                  isDark ? AppTheme.secondaryCyan : AppTheme.primaryBlue,
              tabs: const [
                Tab(icon: Icon(Icons.grading_rounded), text: 'Notes & Relevés'),
                Tab(
                    icon: Icon(Icons.event_busy_rounded),
                    text: 'Absences & Appel'),
                Tab(
                    icon: Icon(Icons.emoji_events_outlined),
                    text: 'Classements'),
                Tab(
                    icon: Icon(Icons.warning_amber_rounded),
                    text: 'Tableau de bord'),
              ],
            ),
          ),
          floatingActionButton: _canManage
              ? FloatingActionButton.extended(
                  onPressed: () {
                    if (_tabController.index == 1) {
                      _showRollCallDialog();
                    } else {
                      _showNoteDialog();
                    }
                  },
                  icon: Icon(_tabController.index == 1
                      ? Icons.how_to_reg_rounded
                      : Icons.add_rounded),
                  label: Text(_tabController.index == 1
                      ? 'Faire l\'appel'
                      : (_session.isTeacherOnly
                          ? 'Saisir note / examen'
                          : 'Saisir une note')),
                )
              : null,
          body: TabBarView(
            controller: _tabController,
            children: [
              _buildNotesTab(classes),
              _buildAbsencesTab(classes),
              _buildRankingsTab(classes),
              _buildDashboardTab(),
            ],
          ),
        );
      },
    );
  }

  Widget _buildNotesTab(List<String> classes) {
    final students = _visibleStudents;
    final activeStudent = _activeStudent;
    final filteredNotes = _repo.notes.where((n) {
      if (!_isNoteVisible(n)) return false;
      if (_selectedClasse != 'Toutes' && n.classe != _selectedClasse) {
        return false;
      }
      if (_selectedSemestre != 'Tous' && n.semestre != _selectedSemestre) {
        return false;
      }
      if (_selectedEvalType != 'Tous' && n.type != _selectedEvalType) {
        return false;
      }
      if (!_session.isTeacherOnly &&
          activeStudent != null &&
          n.studentId != activeStudent.id) {
        return false;
      }
      if (_session.isTeacherOnly &&
          _selectedStudentId != null &&
          n.studentId != _selectedStudentId) {
        return false;
      }
      return true;
    }).toList();

    final avg = activeStudent != null
        ? _repo.computeStudentAverage(activeStudent.id,
            semestre: _selectedSemestre)
        : 0.0;
    final subjectAvgs = activeStudent != null
        ? _repo.computeStudentSubjectAverages(activeStudent.id,
            semestre: _selectedSemestre)
        : <String, double>{};
    final rankings = activeStudent != null
        ? _repo.computeClassRankings(activeStudent.classe)
        : <StudentAcademicRankingEntry>[];
    final rankEntry = activeStudent != null
        ? rankings.where((r) => r.studentId == activeStudent.id).firstOrNull
        : null;
    final rankingSummary = activeStudent != null
        ? _repo.getStudentRankingSummary(activeStudent)
        : null;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            if (!_session.isStudentOnly)
              SizedBox(
                width: 190,
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue:
                      classes.contains(_selectedClasse) ? _selectedClasse : 'Toutes',
                  decoration: const InputDecoration(labelText: 'Classe'),
                  items: classes
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) {
                    setState(() {
                      _selectedClasse = v ?? 'Toutes';
                      _selectedStudentId = null;
                    });
                  },
                ),
              ),
            SizedBox(
              width: 240,
              child: DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: activeStudent?.id,
                decoration: const InputDecoration(labelText: 'Étudiant (Module 1)'),
                items: students
                    .map((s) => DropdownMenuItem(
                        value: s.id,
                        child: Text('${s.nomComplet} (${s.classe})',
                            overflow: TextOverflow.ellipsis)))
                    .toList(),
                onChanged: _session.isStudentOnly
                    ? null
                    : (v) => setState(() => _selectedStudentId = v),
              ),
            ),
            SizedBox(
              width: 140,
              child: DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _selectedSemestre,
                decoration: const InputDecoration(labelText: 'Semestre'),
                items: const ['Tous', 'S1', 'S2']
                    .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                    .toList(),
                onChanged: (v) =>
                    setState(() => _selectedSemestre = v ?? 'Tous'),
              ),
            ),
            SizedBox(
              width: 150,
              child: DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _selectedEvalType,
                decoration: const InputDecoration(labelText: 'Évaluation'),
                items: const ['Tous', 'Examen', 'DS', 'TP']
                    .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                    .toList(),
                onChanged: (v) =>
                    setState(() => _selectedEvalType = v ?? 'Tous'),
              ),
            ),
          ],
        ),
        if (_session.isTeacherOnly) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: _visibleSubjects
                .map((sub) => Chip(
                      avatar: const Icon(Icons.menu_book_outlined, size: 15),
                      label: Text('${sub.code} • ${sub.libelle}'),
                    ))
                .toList(),
          ),
        ],
        const SizedBox(height: 16),
        if (activeStudent != null)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: AppTheme.primaryBlue,
                        child: Text(activeStudent.initials,
                            style: const TextStyle(color: Colors.white)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(activeStudent.nomComplet,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700, fontSize: 16)),
                            Text(
                                '${activeStudent.matricule} • ${activeStudent.classe} • ${activeStudent.statut.label}',
                                style: TextStyle(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                    fontSize: 12)),
                          ],
                        ),
                      ),
                      Chip(
                        label: Text(
                          '${avg.toStringAsFixed(2)} / 20',
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                        backgroundColor: avg >= 10
                            ? AppTheme.statusActive
                            : AppTheme.statusError,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                      Chip(
                        avatar: const Icon(Icons.leaderboard_rounded, size: 16),
                        label: Text(rankingSummary != null
                            ? 'Classe : #${rankingSummary.classRank} / ${rankingSummary.classTotal}'
                            : (rankEntry != null
                                ? 'Rang : ${rankEntry.rank} / ${rankEntry.totalClassmates}'
                                : 'Rang : -')),
                      ),
                      if (rankingSummary != null)
                        Chip(
                          avatar: const Icon(Icons.school_outlined, size: 16),
                          label: Text(
                              'Fac : #${rankingSummary.facultyRank} / ${rankingSummary.facultyTotal}'),
                        ),
                      OutlinedButton.icon(
                        onPressed: () => _exportTranscriptPdf(activeStudent),
                        icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                        label: const Text('Relevé PDF'),
                      ),
                      if (_session.canManageCoursesAndSchedule)
                        ElevatedButton.icon(
                          onPressed: () => _publishToModule1(activeStudent),
                          icon: const Icon(Icons.sync_rounded, size: 18),
                          label: const Text('Publier résultat (M1)'),
                        ),
                    ],
                  ),
                  if (subjectAvgs.isNotEmpty) ...[
                    const Divider(height: 24),
                    const Text('Moyennes par matière',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: subjectAvgs.entries
                          .map((e) => Chip(
                                label: Text(
                                    '${e.key} : ${e.value.toStringAsFixed(2)}/20'),
                              ))
                          .toList(),
                    ),
                  ],
                ],
              ),
            ),
          ),
        const SizedBox(height: 12),
        if (filteredNotes.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: Text('Aucune note enregistrée pour ce filtre.')),
          )
        else
          ...filteredNotes.map(
            (n) => Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: (n.valeur >= 10
                          ? AppTheme.statusActive
                          : AppTheme.statusError)
                      .withValues(alpha: 0.15),
                  child: Text(
                    n.valeur.toStringAsFixed(1),
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: n.valeur >= 10
                          ? AppTheme.statusActive
                          : AppTheme.statusError,
                    ),
                  ),
                ),
                title: Text('${n.matiereNom} (${n.type})'),
                subtitle: Text(
                    '${n.studentNom} • Coef ${n.coefficient} • ${n.semestre} • ${n.academicYear}'),
                trailing: _canManage
                    ? PopupMenuButton<String>(
                        onSelected: (val) async {
                          if (val == 'edit') {
                            _showNoteDialog(noteToEdit: n);
                          } else if (val == 'delete') {
                            await _repo.deleteNote(n.id);
                          }
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: 'edit', child: Text('Modifier')),
                          PopupMenuItem(
                              value: 'delete', child: Text('Supprimer')),
                        ],
                      )
                    : null,
              ),
            ),
          ),
        const SizedBox(height: 70),
      ],
    );
  }

  Widget _buildAbsencesTab(List<String> classes) {
    final filtered = _repo.absences.where((a) {
      if (!_isAbsenceVisible(a)) return false;
      if (_selectedClasse != 'Toutes' && a.classe != _selectedClasse) {
        return false;
      }
      if (_absenceStatusFilter != null && a.statut != _absenceStatusFilter) {
        return false;
      }
      return true;
    }).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ChoiceChip(
              label: const Text('Toutes'),
              selected: _absenceStatusFilter == null,
              onSelected: (_) => setState(() => _absenceStatusFilter = null),
            ),
            ...AbsenceStatut.values.map(
              (st) => ChoiceChip(
                label: Text(st.label),
                selected: _absenceStatusFilter == st,
                onSelected: (_) => setState(() => _absenceStatusFilter = st),
              ),
            ),
            if (_canManage)
              OutlinedButton.icon(
                onPressed: _showRollCallDialog,
                icon: const Icon(Icons.calendar_today_rounded, size: 16),
                label: const Text('Appel depuis Planning (M3)'),
              ),
          ],
        ),
        const SizedBox(height: 16),
        if (filtered.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: Text('Aucune absence enregistrée.')),
          )
        else
          ...filtered.map((a) {
            final color = a.statut == AbsenceStatut.justifiee
                ? AppTheme.statusActive
                : (a.statut == AbsenceStatut.en_attente
                    ? AppTheme.statusSuspended
                    : AppTheme.statusError);
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: Icon(Icons.event_busy_rounded, color: color),
                title: Text('${a.studentNom} — ${a.matiereNom}'),
                subtitle: Text(
                    '${a.classe} • ${a.date.day.toString().padLeft(2, '0')}/${a.date.month.toString().padLeft(2, '0')}/${a.date.year} (${a.heure})\n'
                    'Statut : ${a.statut.label}${a.motifJustification != null && a.motifJustification!.isNotEmpty ? " • Motif : ${a.motifJustification}" : ""}'),
                isThreeLine: true,
                trailing: Wrap(
                  spacing: 4,
                  children: [
                    if (_session.isStudentOnly &&
                        a.statut == AbsenceStatut.non_justifiee)
                      TextButton(
                        onPressed: () => _showJustificationDialog(a),
                        child: const Text('Justifier'),
                      ),
                    if (_canManage)
                      PopupMenuButton<String>(
                        onSelected: (v) async {
                          if (v == 'justifier') {
                            await _repo.updateAbsenceJustification(a.id,
                                statut: AbsenceStatut.justifiee,
                                motif: a.motifJustification ?? 'Validée');
                          } else if (v == 'refuser') {
                            await _repo.updateAbsenceJustification(a.id,
                                statut: AbsenceStatut.non_justifiee,
                                motif: a.motifJustification ?? 'Non retenu');
                          } else if (v == 'delete') {
                            await _repo.deleteAbsence(a.id);
                          }
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(
                              value: 'justifier',
                              child: Text('Marquer Justifiée')),
                          PopupMenuItem(
                              value: 'refuser',
                              child: Text('Marquer Non justifiée')),
                          PopupMenuItem(
                              value: 'delete', child: Text('Supprimer')),
                        ],
                      ),
                  ],
                ),
              ),
            );
          }),
        const SizedBox(height: 70),
      ],
    );
  }

  Widget _buildRankingsTab(List<String> classes) {
    if (_session.isStudentOnly) {
      final me = _activeStudent;
      if (me == null) {
        return const Center(
            child: Text('Aucune donnée étudiante associée à ce compte.'));
      }
      final summary = _repo.getStudentRankingSummary(me);
      final classPercent = summary.classTotal > 0
          ? (((summary.classTotal - summary.classRank + 1) /
                      summary.classTotal) *
                  100)
              .round()
          : 100;
      final facPercent = summary.facultyTotal > 0
          ? (((summary.facultyTotal - summary.facultyRank + 1) /
                      summary.facultyTotal) *
                  100)
              .round()
          : 100;

      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: AppTheme.primaryBlue,
                    child: Text(me.initials,
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(me.nomComplet,
                            style: const TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w800)),
                        Text('${me.matricule} • ${me.classe} • ${me.filiere}',
                            style: TextStyle(
                                fontSize: 12,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant)),
                      ],
                    ),
                  ),
                  Chip(
                    label: Text(
                      '${summary.average.toStringAsFixed(2)} / 20',
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                    backgroundColor: summary.average >= 10
                        ? AppTheme.statusActive
                        : AppTheme.statusError,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: ListTile(
              contentPadding: const EdgeInsets.all(16),
              leading: CircleAvatar(
                radius: 24,
                backgroundColor: summary.classRank == 1
                    ? AppTheme.statusSuspended
                    : AppTheme.primaryBlue,
                child: Text('#${summary.classRank}',
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w800)),
              ),
              title: Text('Classement dans ma classe (${summary.classe})',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(
                  'Rang : ${summary.classRank} sur ${summary.classTotal} étudiant(s) (Top $classPercent%)\n'
                  'Moyenne de la classe : ${summary.classAverage.toStringAsFixed(2)} / 20'),
              isThreeLine: true,
            ),
          ),
          const SizedBox(height: 10),
          Card(
            child: ListTile(
              contentPadding: const EdgeInsets.all(16),
              leading: CircleAvatar(
                radius: 24,
                backgroundColor: summary.facultyRank == 1
                    ? AppTheme.statusActive
                    : AppTheme.secondaryCyan,
                child: Text('#${summary.facultyRank}',
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w800)),
              ),
              title: const Text('Classement dans toute la fac (UniManager)',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(
                  'Rang : ${summary.facultyRank} sur ${summary.facultyTotal} étudiant(s) (Top $facPercent%)\n'
                  'Moyenne générale de la fac : ${summary.facultyAverage.toStringAsFixed(2)} / 20'),
              isThreeLine: true,
            ),
          ),
        ],
      );
    }

    final rankings = _repo.computeClassRankings(_selectedClasse);
    final facultyRankings = _repo.computeFacultyRankings();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        DropdownButtonFormField<String>(
          isExpanded: true,
          initialValue:
              classes.contains(_selectedClasse) ? _selectedClasse : 'Toutes',
          decoration: const InputDecoration(labelText: 'Filtrer par classe'),
          items: classes
              .map((c) => DropdownMenuItem(value: c, child: Text(c)))
              .toList(),
          onChanged: (v) => setState(() => _selectedClasse = v ?? 'Toutes'),
        ),
        const SizedBox(height: 16),
        ...rankings.map((r) {
          final facEntry = facultyRankings
              .where((f) => f.studentId == r.studentId)
              .firstOrNull;
          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: r.rank == 1
                    ? AppTheme.statusSuspended
                    : AppTheme.primaryBlue,
                child: Text('#${r.rank}',
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.bold)),
              ),
              title: Text(r.studentNom),
              subtitle: Text(
                  '${r.matricule} • ${r.classe} • Fac #${facEntry?.rank ?? "-"} / ${facEntry?.totalClassmates ?? "-"} • ${r.unjustifiedAbsences} abs. non justifiée(s)'),
              trailing: Text(
                '${r.average.toStringAsFixed(2)} / 20',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                  color: r.average >= 10
                      ? AppTheme.statusActive
                      : AppTheme.statusError,
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildDashboardTab() {
    if (_session.isStudentOnly) {
      final me = _activeStudent;
      final myId = me?.id ?? _session.studentId;
      final myNotes = _repo.notes.where((n) => n.studentId == myId).toList();
      final myAbsences =
          _repo.absences.where((a) => a.studentId == myId).toList();
      final myPending = myAbsences
          .where((a) => a.statut == AbsenceStatut.en_attente)
          .length;
      final myUnjustified = myAbsences
          .where((a) => a.statut == AbsenceStatut.non_justifiee)
          .length;
      final summary = me != null ? _repo.getStudentRankingSummary(me) : null;
      final myAvg = summary?.average ?? _repo.computeStudentAverage(myId);

      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          GridView.count(
            crossAxisCount: MediaQuery.of(context).size.width > 700 ? 4 : 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.5,
            children: [
              StatCard(
                title: 'Mes notes',
                value: myNotes.length.toString(),
                icon: Icons.grading_rounded,
                color: AppTheme.primaryBlue,
              ),
              StatCard(
                title: 'Mes absences',
                value: myAbsences.length.toString(),
                icon: Icons.event_busy_rounded,
                color: AppTheme.secondaryCyan,
              ),
              StatCard(
                title: 'En attente',
                value: myPending.toString(),
                icon: Icons.pending_actions_rounded,
                color: AppTheme.statusSuspended,
              ),
              StatCard(
                title: 'Non justifiées',
                value: myUnjustified.toString(),
                icon: Icons.warning_amber_rounded,
                color: AppTheme.statusError,
              ),
            ],
          ),
          if (summary != null) ...[
            const SizedBox(height: 18),
            const Text('Mon classement',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Card(
                    child: ListTile(
                      leading: const Icon(Icons.class_outlined,
                          color: AppTheme.primaryBlue),
                      title: Text('#${summary.classRank} / ${summary.classTotal}',
                          style: const TextStyle(fontWeight: FontWeight.w800)),
                      subtitle: Text('Dans ma classe (${summary.classe})'),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Card(
                    child: ListTile(
                      leading: const Icon(Icons.account_balance_outlined,
                          color: AppTheme.secondaryCyan),
                      title: Text(
                          '#${summary.facultyRank} / ${summary.facultyTotal}',
                          style: const TextStyle(fontWeight: FontWeight.w800)),
                      subtitle: const Text('Dans toute la fac'),
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 18),
          const Text('Mes alertes personnelles',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: Icon(
                myAvg >= 10
                    ? Icons.check_circle_outline
                    : Icons.trending_down_rounded,
                color: myAvg >= 10
                    ? AppTheme.statusActive
                    : AppTheme.statusError,
              ),
              title: Text(
                myAvg >= 10
                    ? 'Moyenne satisfaisante (${myAvg.toStringAsFixed(2)}/20)'
                    : 'Alerte moyenne (${myAvg.toStringAsFixed(2)}/20 < 10)',
              ),
              subtitle: Text(myAvg >= 10
                  ? 'Continuez sur cette lancée.'
                  : 'Un accompagnement pédagogique est recommandé.'),
            ),
          ),
          Card(
            child: ListTile(
              leading: Icon(
                myUnjustified >= 2
                    ? Icons.notifications_active_outlined
                    : Icons.verified_outlined,
                color: myUnjustified >= 2
                    ? AppTheme.statusSuspended
                    : AppTheme.statusActive,
              ),
              title: Text(
                myUnjustified >= 2
                    ? 'Assiduité : $myUnjustified absences non justifiées'
                    : 'Assiduité conforme ($myUnjustified non justifiée)',
              ),
              subtitle: Text(myUnjustified >= 2
                  ? 'Pensez à déposer vos justificatifs dans l\'onglet Absences.'
                  : 'Aucune alerte d\'assiduité.'),
            ),
          ),
        ],
      );
    }

    final rankings = _repo.computeClassRankings('Toutes');
    final lowAvgAlerts = rankings.where((r) => r.average > 0 && r.average < 10).toList();
    final highAbsAlerts = rankings.where((r) => r.unjustifiedAbsences >= 2).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        GridView.count(
          crossAxisCount: MediaQuery.of(context).size.width > 700 ? 4 : 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.5,
          children: [
            StatCard(
              title: 'Notes saisies',
              value: _repo.notes.length.toString(),
              icon: Icons.grading_rounded,
              color: AppTheme.primaryBlue,
            ),
            StatCard(
              title: 'Absences totales',
              value: _repo.absences.length.toString(),
              icon: Icons.event_busy_rounded,
              color: AppTheme.secondaryCyan,
            ),
            StatCard(
              title: 'À valider',
              value: _repo.pendingJustificationsCount.toString(),
              icon: Icons.pending_actions_rounded,
              color: AppTheme.statusSuspended,
            ),
            StatCard(
              title: 'Non justifiées',
              value: _repo.unjustifiedAbsencesCount.toString(),
              icon: Icons.warning_amber_rounded,
              color: AppTheme.statusError,
            ),
          ],
        ),
        const SizedBox(height: 18),
        const Text('Alertes moyennes (< 10/20)',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        if (lowAvgAlerts.isEmpty)
          const Card(
            child: ListTile(
              leading: Icon(Icons.check_circle_outline,
                  color: AppTheme.statusActive),
              title: Text('Aucun étudiant en alerte de moyenne.'),
            ),
          )
        else
          ...lowAvgAlerts.map(
            (r) => Card(
              child: ListTile(
                leading: const Icon(Icons.trending_down_rounded,
                    color: AppTheme.statusError),
                title: Text('${r.studentNom} (${r.classe})'),
                subtitle: Text('Moyenne actuelle : ${r.average}/20'),
              ),
            ),
          ),
        const SizedBox(height: 16),
        const Text('Alertes assiduité (>= 2 absences non justifiées)',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        if (highAbsAlerts.isEmpty)
          const Card(
            child: ListTile(
              leading: Icon(Icons.check_circle_outline,
                  color: AppTheme.statusActive),
              title: Text('Aucune alerte d\'assiduité critique.'),
            ),
          )
        else
          ...highAbsAlerts.map(
            (r) => Card(
              child: ListTile(
                leading: const Icon(Icons.notifications_active_outlined,
                    color: AppTheme.statusSuspended),
                title: Text('${r.studentNom} (${r.classe})'),
                subtitle: Text(
                    '${r.unjustifiedAbsences} absence(s) non justifiée(s)'),
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _showNoteDialog({NoteRecordModel? noteToEdit}) async {
    final students = _visibleStudents;
    final subjects = _visibleSubjects;
    if (students.isEmpty || subjects.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Aucune matière ou classe assignée à cet enseignant pour saisir une note/examen.'),
          backgroundColor: AppTheme.statusSuspended,
        ),
      );
      return;
    }

    Student selectedStudent = noteToEdit != null
        ? students.firstWhere((s) => s.id == noteToEdit.studentId,
            orElse: () => students.first)
        : (_activeStudent ?? students.first);
    String matiereNom = noteToEdit?.matiereNom ?? subjects.first.libelle;
    String? matiereCode = noteToEdit?.matiereCode ?? subjects.first.code;
    final valeurCtrl = TextEditingController(
        text: noteToEdit != null ? noteToEdit.valeur.toString() : '14.5');
    final coefCtrl = TextEditingController(
        text: noteToEdit != null ? noteToEdit.coefficient.toString() : '2.0');
    String type = noteToEdit?.type ?? 'Examen';
    String semestre = noteToEdit?.semestre ?? 'S1';

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(
              noteToEdit == null ? 'Saisir une note' : 'Modifier la note'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<Student>(
                  isExpanded: true,
                  initialValue: selectedStudent,
                  decoration: const InputDecoration(labelText: 'Étudiant'),
                  items: students
                      .map((s) => DropdownMenuItem(
                          value: s,
                          child: Text('${s.nomComplet} (${s.classe})')))
                      .toList(),
                  onChanged: noteToEdit != null
                      ? null
                      : (v) {
                          if (v != null) {
                            setDialogState(() => selectedStudent = v);
                          }
                        },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: subjects.any((s) => s.libelle == matiereNom)
                      ? matiereNom
                      : null,
                  decoration:
                      const InputDecoration(labelText: 'Matière (Module 3)'),
                  items: subjects
                      .map((s) => DropdownMenuItem(
                          value: s.libelle,
                          child: Text('${s.code} - ${s.libelle}')))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) {
                      final matched = subjects.firstWhere((s) => s.libelle == v);
                      setDialogState(() {
                        matiereNom = matched.libelle;
                        matiereCode = matched.code;
                      });
                    }
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: valeurCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration:
                            const InputDecoration(labelText: 'Note / 20'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: coefCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: const InputDecoration(labelText: 'Coef.'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: type,
                        decoration: const InputDecoration(labelText: 'Type'),
                        items: const ['DS', 'TP', 'Examen']
                            .map((t) =>
                                DropdownMenuItem(value: t, child: Text(t)))
                            .toList(),
                        onChanged: (v) =>
                            setDialogState(() => type = v ?? 'DS'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: semestre,
                        decoration:
                            const InputDecoration(labelText: 'Semestre'),
                        items: const ['S1', 'S2']
                            .map((s) =>
                                DropdownMenuItem(value: s, child: Text(s)))
                            .toList(),
                        onChanged: (v) =>
                            setDialogState(() => semestre = v ?? 'S1'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Annuler'),
            ),
            ElevatedButton(
              onPressed: () async {
                final val = double.tryParse(valeurCtrl.text.replaceAll(',', '.'));
                final coef = double.tryParse(coefCtrl.text.replaceAll(',', '.')) ?? 1.0;
                if (val == null || val < 0 || val > 20) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Note invalide (attendu entre 0 et 20).'),
                      backgroundColor: AppTheme.statusError,
                    ),
                  );
                  return;
                }
                final model = NoteRecordModel(
                  id: noteToEdit?.id ??
                      'note_${DateTime.now().millisecondsSinceEpoch}',
                  studentId: selectedStudent.id,
                  studentNom: selectedStudent.nomComplet,
                  matiereCode: matiereCode,
                  matiereNom: matiereNom,
                  classe: selectedStudent.classe,
                  valeur: val,
                  coefficient: coef > 0 ? coef : 1.0,
                  type: type,
                  semestre: semestre,
                  academicYear: '2025-2026',
                  yearNumber: selectedStudent.currentYear,
                  date: noteToEdit?.date ?? DateTime.now(),
                  enseignantNom: _session.activeDisplayName,
                );
                if (noteToEdit == null) {
                  await _repo.addNote(model);
                } else {
                  await _repo.updateNote(model);
                }
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Enregistrer'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showRollCallDialog() async {
    final sessions = _session.isTeacherOnly
        ? _scheduleRepo.sessionsForTeacher(_session.teacherName)
        : _scheduleRepo.sessions
            .where((s) => s.statut != SessionStatus.annulee)
            .toList();
    if (sessions.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_session.isTeacherOnly
              ? 'Aucune séance planifiée pour ${_session.teacherName}.'
              : 'Aucune séance disponible dans le Planning (Module 3).'),
        ),
      );
      return;
    }

    ScheduleSessionModel selectedSession = sessions.first;
    final selectedAbsentIds = <String>{};

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final classStudents = _studentRepo.activeDirectoryStudents
              .where((s) => s.classe == selectedSession.classe)
              .toList();
          return AlertDialog(
            title: const Text('Appel par séance (Planning M3)'),
            content: SizedBox(
              width: 420,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<ScheduleSessionModel>(
                    isExpanded: true,
                    initialValue: selectedSession,
                    decoration: const InputDecoration(labelText: 'Séance'),
                    items: sessions
                        .map((s) => DropdownMenuItem(
                            value: s,
                            child: Text(
                                '${s.classe} • ${s.matiereLibelle} (${s.dateIso} ${s.heureDebut})',
                                overflow: TextOverflow.ellipsis)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) {
                        setDialogState(() {
                          selectedSession = v;
                          selectedAbsentIds.clear();
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Cochez les étudiants absents (${classStudents.length} inscrit(s) en ${selectedSession.classe}) :',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (classStudents.isEmpty)
                    const Text(
                        'Aucun étudiant actif rattaché à cette classe dans Module 1.')
                  else
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 240),
                      child: ListView(
                        shrinkWrap: true,
                        children: classStudents
                            .map(
                              (st) => CheckboxListTile(
                                value: selectedAbsentIds.contains(st.id),
                                title: Text(st.nomComplet),
                                subtitle: Text(st.matricule),
                                onChanged: (checked) {
                                  setDialogState(() {
                                    if (checked == true) {
                                      selectedAbsentIds.add(st.id);
                                    } else {
                                      selectedAbsentIds.remove(st.id);
                                    }
                                  });
                                },
                              ),
                            )
                            .toList(),
                      ),
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Annuler'),
              ),
              ElevatedButton(
                onPressed: selectedAbsentIds.isEmpty
                    ? null
                    : () async {
                        final absents = classStudents
                            .where((s) => selectedAbsentIds.contains(s.id))
                            .toList();
                        final count = await _repo.recordSessionRollCall(
                          session: selectedSession,
                          absentStudents: absents,
                        );
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                  '$count absence(s) enregistrée(s) pour ${selectedSession.matiereLibelle}.'),
                              backgroundColor: AppTheme.statusActive,
                            ),
                          );
                        }
                      },
                child: const Text('Valider l\'appel'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _showJustificationDialog(AbsenceRecordModel absence) async {
    final motifCtrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Soumettre un justificatif'),
        content: TextField(
          controller: motifCtrl,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Motif / Référence justificatif',
            hintText: 'Ex: Certificat médical déposé à la scolarité',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () async {
              await _repo.updateAbsenceJustification(
                absence.id,
                statut: AbsenceStatut.en_attente,
                motif: motifCtrl.text.trim(),
              );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Envoyer'),
          ),
        ],
      ),
    );
  }
}
