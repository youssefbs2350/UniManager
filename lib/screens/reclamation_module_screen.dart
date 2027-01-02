import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../models/course_schedule_models.dart';
import '../models/notes_absences_models.dart';
import '../models/reclamation_model.dart';
import '../services/course_schedule_repository.dart';
import '../services/notes_absences_repository.dart';
import '../services/reclamation_api_service.dart';
import '../services/reclamation_repository.dart';
import '../services/student_repository.dart';
import '../services/user_session_controller.dart';
import '../theme/app_theme.dart';

class ReclamationModuleScreen extends StatefulWidget {
  const ReclamationModuleScreen({super.key});

  @override
  State<ReclamationModuleScreen> createState() => _ReclamationModuleScreenState();
}

class _ReclamationModuleScreenState extends State<ReclamationModuleScreen>
    with SingleTickerProviderStateMixin {
  final ReclamationRepository _repo = ReclamationRepository();
  final ReclamationApiService _api = ReclamationApiService();
  final UserSessionController _session = UserSessionController();
  final StudentRepository _studentRepo = StudentRepository();
  final CourseScheduleRepository _scheduleRepo = CourseScheduleRepository();
  final NotesAbsencesRepository _notesRepo = NotesAbsencesRepository();
  final TextEditingController _searchController = TextEditingController();
  late final TabController _tabs;
  ReclamationStatus? _status;
  ReclamationCategory? _category;
  ReclamationPriority? _priority;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: _session.isStudentOnly ? 1 : 2, vsync: this);
    _repo.seedIfEmpty();
    _repo.sync();
  }

  Set<String> get _teacherAllowedClasses {
    if (!_session.isTeacherOnly) return {};
    return {
      for (final s in _scheduleRepo.sessions)
        if (_scheduleRepo.teacherMatches(s.enseignantNom, _session.teacherName))
          s.classe,
      for (final c in _scheduleRepo.courses)
        if (_scheduleRepo.teacherMatches(c.enseignantNom, _session.teacherName))
          c.classe,
    };
  }

  Set<String> get _teacherAllowedSubjects {
    if (!_session.isTeacherOnly) return {};
    return {
      for (final s in _scheduleRepo.sessions)
        if (_scheduleRepo.teacherMatches(s.enseignantNom, _session.teacherName) &&
            s.matiereLibelle.isNotEmpty)
          s.matiereLibelle.toLowerCase(),
      for (final c in _scheduleRepo.courses)
        if (_scheduleRepo.teacherMatches(c.enseignantNom, _session.teacherName) &&
            c.matiereLibelle.isNotEmpty)
          c.matiereLibelle.toLowerCase(),
    };
  }

  bool _isTeacherClassReclamation(ReclamationModel item) {
    if (!_session.isTeacherOnly) return false;
    // Un enseignant ne traite pas sa propre demande envoyée à l'administration
    if (item.requesterId == _repo.userId ||
        item.requesterName.toLowerCase() ==
            _session.teacherName.toLowerCase()) {
      return false;
    }
    final classes = _teacherAllowedClasses;
    final subjects = _teacherAllowedSubjects;
    if (item.matiereNom != null &&
        item.matiereNom!.isNotEmpty &&
        subjects.isNotEmpty &&
        !subjects.contains(item.matiereNom!.toLowerCase())) {
      return false;
    }
    if (item.classe != null &&
        classes.any((c) => c.toLowerCase() == item.classe!.toLowerCase())) {
      return true;
    }
    final studentMatch = _studentRepo.activeDirectoryStudents
        .where((s) =>
            s.id == item.requesterId ||
            s.nomComplet.toLowerCase() == item.requesterName.toLowerCase())
        .firstOrNull;
    if (studentMatch != null &&
        classes.any((c) => c.toLowerCase() == studentMatch.classe.toLowerCase())) {
      return true;
    }
    return false;
  }

  @override
  void dispose() {
    _searchController.dispose();
    _tabs.dispose();
    super.dispose();
  }

  List<ReclamationModel> _filtered({bool forTeacherTreatment = false}) {
    final query = _searchController.text.trim().toLowerCase();
    return _repo.items.where((item) {
      if (_session.isStudentOnly &&
          _session.studentId.isNotEmpty &&
          item.requesterId != _session.studentId &&
          item.requesterName.toLowerCase() !=
              _session.studentName.toLowerCase()) {
        return false;
      }
      if (_session.isTeacherOnly) {
        if (forTeacherTreatment) {
          if (!_isTeacherClassReclamation(item)) return false;
        } else {
          final isOwn = item.requesterId == _repo.userId ||
              item.requesterName.toLowerCase() ==
                  _session.teacherName.toLowerCase();
          if (!isOwn) return false;
        }
      }
      final matchesQuery = query.isEmpty ||
          item.reference.toLowerCase().contains(query) ||
          item.objet.toLowerCase().contains(query) ||
          item.description.toLowerCase().contains(query);
      return matchesQuery &&
          (_status == null || item.status == _status) &&
          (_category == null || item.category == _category) &&
          (_priority == null || item.priority == _priority);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _repo,
      builder: (context, _) {
        final items = _filtered();
        final treatItems = _session.isTeacherOnly
            ? _filtered(forTeacherTreatment: true)
            : items;
        final pending = treatItems
            .where((item) => item.status == ReclamationStatus.EN_ATTENTE)
            .length;
        final inProgress = treatItems
            .where((item) => item.status == ReclamationStatus.EN_COURS)
            .length;
        final resolved = treatItems
            .where((item) => item.status == ReclamationStatus.RESOLUE)
            .length;
        return Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: false,
            title: const Text('Gestion des Réclamations'),
            bottom: TabBar(
              controller: _tabs,
              tabs: _session.isStudentOnly
                  ? const [
                      Tab(
                          icon: Icon(Icons.inbox_outlined),
                          text: 'Mes réclamations'),
                    ]
                  : const [
                      Tab(
                          icon: Icon(Icons.inbox_outlined),
                          text: 'Mes réclamations'),
                      Tab(
                          icon: Icon(Icons.dashboard_outlined),
                          text: 'Traitement'),
                    ],
            ),
            actions: [
              IconButton(
                tooltip: 'Notifications',
                onPressed: _showNotifications,
                icon: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    const Icon(Icons.notifications_outlined),
                    if (_repo.notifications.any((item) => !item.read))
                      Positioned(
                        right: -2,
                        top: -2,
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(color: AppTheme.statusError, shape: BoxShape.circle),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: _showCreateDialog,
            icon: const Icon(Icons.add),
            label: const Text('Nouvelle réclamation'),
          ),
          body: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1380),
              child: TabBarView(
                controller: _tabs,
                children: _session.isStudentOnly
                    ? [_buildList(items)]
                    : [
                        _buildList(items),
                        _buildStaffDashboard(
                            treatItems, pending, inProgress, resolved),
                      ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildStaffDashboard(List<ReclamationModel> items, int pending, int inProgress, int resolved) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _kpi('Total', items.length, Icons.receipt_long, AppTheme.primaryBlue),
            _kpi('En attente', pending, Icons.pending_actions, AppTheme.statusSuspended),
            _kpi('En cours', inProgress, Icons.timelapse, AppTheme.secondaryCyan),
            _kpi('Résolues', resolved, Icons.check_circle, AppTheme.statusActive),
          ],
        ),
        const SizedBox(height: 16),
        const Text('Réclamations à traiter', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        ...items.map(_buildCard),
      ],
    );
  }

  Widget _kpi(String label, int value, IconData icon, Color color) {
    return SizedBox(
      width: 155,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color),
              const SizedBox(height: 8),
              Text('$value', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: color)),
              Text(label, style: const TextStyle(color: Color(0xFF64748B))),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildList(List<ReclamationModel> items) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            controller: _searchController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              hintText: 'Rechercher une réclamation',
              prefixIcon: Icon(Icons.search),
            ),
          ),
        ),
        SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _filterChip('Tous', _status == null, () => setState(() => _status = null)),
              _filterChip('En attente', _status == ReclamationStatus.EN_ATTENTE,
                  () => setState(() => _status = ReclamationStatus.EN_ATTENTE)),
              _filterChip('En cours', _status == ReclamationStatus.EN_COURS,
                  () => setState(() => _status = ReclamationStatus.EN_COURS)),
              _filterChip('Résolues', _status == ReclamationStatus.RESOLUE,
                  () => setState(() => _status = ReclamationStatus.RESOLUE)),
              const SizedBox(width: 8),
              ActionChip(
                avatar: const Icon(Icons.category_outlined, size: 16),
                label: Text(_category?.name.replaceAll('_', ' ') ?? 'Catégorie'),
                onPressed: _showCategoryFilter,
              ),
              const SizedBox(width: 8),
              ActionChip(
                avatar: const Icon(Icons.priority_high, size: 16),
                label: Text(_priority?.name ?? 'Priorité'),
                onPressed: _showPriorityFilter,
              ),
            ],
          ),
        ),
        Expanded(
          child: items.isEmpty
              ? const Center(child: Text('Aucune réclamation trouvée'))
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (_, index) => _buildCard(items[index]),
                ),
        ),
      ],
    );
  }

  Widget _filterChip(String label, bool selected, VoidCallback onTap) =>
      Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(label: Text(label), selected: selected, onSelected: (_) => onTap()),
      );

  Widget _buildCard(ReclamationModel item) {
    final color = switch (item.status) {
      ReclamationStatus.EN_ATTENTE => AppTheme.statusSuspended,
      ReclamationStatus.EN_COURS => AppTheme.secondaryCyan,
      ReclamationStatus.RESOLUE => AppTheme.statusActive,
      ReclamationStatus.REJETEE => AppTheme.statusError,
    };
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: .12),
          foregroundColor: color,
          child: const Icon(Icons.support_agent),
        ),
        title: Text(item.objet, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text('${item.reference} • ${item.category.name.replaceAll('_', ' ')}'
                '${item.matiereNom != null && item.matiereNom!.isNotEmpty ? " • ${item.matiereNom}" : ""}'
                '${item.classe != null && item.classe!.isNotEmpty ? " (${item.classe})" : ""}'),
            if (item.noteSummary != null && item.noteSummary!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(item.noteSummary!,
                    style: const TextStyle(fontSize: 11.5, color: AppTheme.primaryBlue)),
              ),
            if (item.sessionSummary != null && item.sessionSummary!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(item.sessionSummary!,
                    style: const TextStyle(fontSize: 11.5, color: AppTheme.secondaryCyan)),
              ),
            const SizedBox(height: 4),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: color.withValues(alpha: .12), borderRadius: BorderRadius.circular(20)),
                  child: Text(item.status.name.replaceAll('_', ' '),
                      style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.bold)),
                ),
                const SizedBox(width: 8),
                Text(item.priority.name, style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
              ],
            ),
          ],
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => _showDetails(item),
      ),
    );
  }

  void _showCategoryFilter() {
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            ListTile(title: const Text('Toutes les catégories'), onTap: () {
              setState(() => _category = null);
              Navigator.pop(context);
            }),
            ...ReclamationCategory.values.map((category) => ListTile(
                  title: Text(category.name.replaceAll('_', ' ')),
                  trailing: _category == category ? const Icon(Icons.check) : null,
                  onTap: () {
                    setState(() => _category = category);
                    Navigator.pop(context);
                  },
                )),
          ],
        ),
      ),
    );
  }

  void _showPriorityFilter() {
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            ListTile(title: const Text('Toutes les priorités'), onTap: () {
              setState(() => _priority = null);
              Navigator.pop(context);
            }),
            ...ReclamationPriority.values.map((priority) => ListTile(
                  title: Text(priority.name),
                  trailing: _priority == priority ? const Icon(Icons.check) : null,
                  onTap: () {
                    setState(() => _priority = priority);
                    Navigator.pop(context);
                  },
                )),
          ],
        ),
      ),
    );
  }

  Future<void> _showCreateDialog() async {
    final objet = TextEditingController();
    final description = TextEditingController();
    final allowedCategories = _session.isTeacherOnly
        ? const [
            ReclamationCategory.ADMINISTRATIF,
            ReclamationCategory.EMPLOI_DU_TEMPS,
            ReclamationCategory.AUTRE,
          ]
        : ReclamationCategory.values;
    ReclamationCategory category = allowedCategories.first;
    ReclamationPriority priority = ReclamationPriority.NORMALE;
    ReclamationAttachmentModel? attachment;

    final student = _studentRepo.getById(_session.studentId);
    final activeClasse = _session.isStudentOnly
        ? (student?.classe ?? _session.studentClass)
        : (_session.isTeacherOnly ? '' : (student?.classe ?? ''));

    final classSessions = _scheduleRepo.sessions.where((s) {
      if (s.statut == SessionStatus.annulee) return false;
      if (_session.isTeacherOnly) {
        return _scheduleRepo.teacherMatches(
            s.enseignantNom, _session.teacherName);
      }
      if (activeClasse.isNotEmpty) {
        return s.classe.toLowerCase() == activeClasse.toLowerCase();
      }
      return true;
    }).toList();

    final studentNotes = _notesRepo.notes.where((n) {
      if (_session.isStudentOnly) {
        return n.studentId == _session.studentId;
      }
      if (activeClasse.isNotEmpty) {
        return n.classe.toLowerCase() == activeClasse.toLowerCase();
      }
      return true;
    }).toList();

    final allowedSubjects = <String>{
      for (final s in classSessions)
        if (s.matiereLibelle.isNotEmpty) s.matiereLibelle,
      for (final c in _scheduleRepo.courses)
        if (activeClasse.isEmpty ||
            c.classe.toLowerCase() == activeClasse.toLowerCase())
          if (c.matiereLibelle.isNotEmpty) c.matiereLibelle,
      for (final n in studentNotes)
        if (n.matiereNom.isNotEmpty) n.matiereNom,
    }.toList()
      ..sort();

    String? selectedSubject =
        allowedSubjects.isNotEmpty ? allowedSubjects.first : null;
    NoteRecordModel? selectedNote =
        studentNotes.isNotEmpty ? studentNotes.first : null;
    ScheduleSessionModel? selectedSession =
        classSessions.isNotEmpty ? classSessions.first : null;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final isNoteCategory =
              !_session.isTeacherOnly && category == ReclamationCategory.NOTES;
          final isScheduleOrAbsenceCategory = !_session.isTeacherOnly &&
              (category == ReclamationCategory.ABSENCES ||
                  category == ReclamationCategory.EMPLOI_DU_TEMPS);

          final filteredNotes = selectedSubject == null
              ? studentNotes
              : studentNotes
                  .where((n) => n.matiereNom == selectedSubject)
                  .toList();
          if (selectedNote != null &&
              !filteredNotes.any((n) => n.id == selectedNote!.id)) {
            selectedNote = filteredNotes.isNotEmpty ? filteredNotes.first : null;
          }

          final filteredSessions = selectedSubject == null
              ? classSessions
              : classSessions
                  .where((s) => s.matiereLibelle == selectedSubject)
                  .toList();
          if (selectedSession != null &&
              !filteredSessions.any((s) => s.id == selectedSession!.id)) {
            selectedSession =
                filteredSessions.isNotEmpty ? filteredSessions.first : null;
          }

          return AlertDialog(
            title: Text(_session.isTeacherOnly
                ? 'Demande à l\'Administration / Scolarité'
                : 'Nouvelle réclamation'),
            content: SizedBox(
              width: 440,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_session.isTeacherOnly)
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: AppTheme.secondaryCyan.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Text(
                          'Demande professionnelle destinée à l\'Administration ou à la Scolarité.',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.secondaryCyan,
                          ),
                        ),
                      )
                    else if (activeClasse.isNotEmpty)
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryBlue.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          'Classe : $activeClasse • ${allowedSubjects.length} matière(s) suivie(s)',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.primaryBlue,
                          ),
                        ),
                      ),
                    DropdownButtonFormField<ReclamationCategory>(
                      isExpanded: true,
                      initialValue: category,
                      decoration:
                          const InputDecoration(labelText: 'Catégorie'),
                      items: allowedCategories
                          .map((item) => DropdownMenuItem(
                              value: item,
                              child: Text(item.name.replaceAll('_', ' '))))
                          .toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() => category = value);
                        }
                      },
                    ),
                    if ((isNoteCategory || isScheduleOrAbsenceCategory) &&
                        allowedSubjects.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue: selectedSubject,
                        decoration: const InputDecoration(
                            labelText: 'Matière suivie (mon emploi / classe)'),
                        items: allowedSubjects
                            .map((sub) => DropdownMenuItem(
                                value: sub, child: Text(sub)))
                            .toList(),
                        onChanged: (val) => setDialogState(() {
                          selectedSubject = val;
                        }),
                      ),
                    ],
                    if (isNoteCategory) ...[
                      const SizedBox(height: 12),
                      DropdownButtonFormField<NoteRecordModel>(
                        isExpanded: true,
                        initialValue: selectedNote,
                        decoration: const InputDecoration(
                            labelText: 'Note concernée (mes notes)'),
                        items: filteredNotes
                            .map((n) => DropdownMenuItem(
                                value: n,
                                child: Text(
                                    '${n.matiereNom} • ${n.type} (${n.valeur}/20)',
                                    overflow: TextOverflow.ellipsis)))
                            .toList(),
                        onChanged: (val) => setDialogState(() {
                          selectedNote = val;
                          if (val != null && objet.text.trim().isEmpty) {
                            objet.text =
                                'Réclamation note - ${val.matiereNom} (${val.type} : ${val.valeur}/20)';
                          }
                        }),
                      ),
                    ],
                    if (isScheduleOrAbsenceCategory) ...[
                      const SizedBox(height: 12),
                      DropdownButtonFormField<ScheduleSessionModel>(
                        isExpanded: true,
                        initialValue: selectedSession,
                        decoration: const InputDecoration(
                            labelText: 'Séance de mon emploi du temps'),
                        items: filteredSessions
                            .map((s) => DropdownMenuItem(
                                value: s,
                                child: Text(
                                    '${s.matiereCode} • ${s.dateIso} ${s.heureDebut}-${s.heureFin} (${s.typeSeance.label})',
                                    overflow: TextOverflow.ellipsis)))
                            .toList(),
                        onChanged: (val) => setDialogState(() {
                          selectedSession = val;
                          if (val != null && objet.text.trim().isEmpty) {
                            objet.text =
                                'Réclamation séance - ${val.matiereLibelle} (${val.dateIso} ${val.heureDebut})';
                          }
                        }),
                      ),
                    ],
                    const SizedBox(height: 12),
                    TextField(
                        controller: objet,
                        decoration:
                            const InputDecoration(labelText: 'Objet')),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<ReclamationPriority>(
                      isExpanded: true,
                      initialValue: priority,
                      decoration: const InputDecoration(labelText: 'Priorité'),
                      items: ReclamationPriority.values
                          .map((item) => DropdownMenuItem(
                              value: item, child: Text(item.name)))
                          .toList(),
                      onChanged: (value) =>
                          setDialogState(() => priority = value!),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: description,
                      maxLines: 4,
                      decoration:
                          const InputDecoration(labelText: 'Description'),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final result =
                            await FilePicker.platform.pickFiles(withData: true);
                        if (result?.files.single.bytes != null) {
                          final file = result!.files.single;
                          if (file.bytes != null) {
                            final uploaded = await _api.uploadAttachment(
                                file.bytes!, file.name);
                            setDialogState(() => attachment =
                                ReclamationAttachmentModel(
                                    fileId: uploaded['fileId']!,
                                    fileName: uploaded['fileName']!));
                          }
                        }
                      },
                      icon: const Icon(Icons.attach_file),
                      label: Text(attachment?.fileName ??
                          'Ajouter une pièce jointe'),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Annuler')),
              ElevatedButton(
                onPressed: () async {
                  if (objet.text.trim().isEmpty ||
                      description.text.trim().isEmpty) {
                    return;
                  }
                  final String? noteSummary =
                      (isNoteCategory && selectedNote != null)
                          ? '${selectedNote!.matiereNom} (${selectedNote!.type} : ${selectedNote!.valeur}/20)'
                          : null;
                  final String? sessionSummary =
                      (isScheduleOrAbsenceCategory && selectedSession != null)
                          ? '${selectedSession!.matiereLibelle} • ${selectedSession!.dateIso} ${selectedSession!.heureDebut}-${selectedSession!.heureFin}'
                          : null;
                  final model = ReclamationModel(
                    id: '',
                    reference: '',
                    objet: objet.text.trim(),
                    category: category,
                    description: description.text.trim(),
                    attachment: attachment,
                    requesterId: _repo.userId,
                    requesterName: _repo.userName,
                    classe: activeClasse.isNotEmpty ? activeClasse : null,
                    matiereNom: (isNoteCategory || isScheduleOrAbsenceCategory)
                        ? selectedSubject
                        : null,
                    noteId: isNoteCategory ? selectedNote?.id : null,
                    noteSummary: noteSummary,
                    sessionId: isScheduleOrAbsenceCategory
                        ? selectedSession?.id
                        : null,
                    sessionSummary: sessionSummary,
                    priority: priority,
                    status: ReclamationStatus.EN_ATTENTE,
                    dateCreation: DateTime.now(),
                  );
                  try {
                    await _repo.create(model);
                    if (ctx.mounted) Navigator.pop(ctx);
                  } catch (error) {
                    if (ctx.mounted) {
                      ScaffoldMessenger.of(ctx).showSnackBar(
                          SnackBar(content: Text(error.toString())));
                    }
                  }
                },
                child: const Text('Envoyer'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _showDetails(ReclamationModel item) async {
    List<ReclamationResponseModel> responses = [];
    List<ReclamationHistoryModel> history = [];
    try {
      responses = await _api.responses(item.id, userId: _repo.userId, role: _repo.role);
      history = await _api.history(item.id, userId: _repo.userId, role: _repo.role);
    } catch (_) {}
    if (!mounted) return;
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: .82,
        expand: false,
        builder: (_, controller) => Scaffold(
          appBar: AppBar(title: Text(item.reference)),
          body: ListView(
            controller: controller,
            padding: const EdgeInsets.all(16),
            children: [
              Text(item.objet, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text(item.description),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  Chip(label: Text(item.status.name.replaceAll('_', ' '))),
                  Chip(label: Text(item.priority.name)),
                  Chip(label: Text(item.category.name.replaceAll('_', ' '))),
                  if (item.classe != null && item.classe!.isNotEmpty)
                    Chip(label: Text('Classe ${item.classe!}')),
                  if (item.matiereNom != null && item.matiereNom!.isNotEmpty)
                    Chip(label: Text(item.matiereNom!)),
                ],
              ),
              if (item.noteSummary != null && item.noteSummary!.isNotEmpty) ...[
                const SizedBox(height: 8),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.grading_rounded,
                      color: AppTheme.primaryBlue),
                  title: const Text('Note concernée'),
                  subtitle: Text(item.noteSummary!),
                ),
              ],
              if (item.sessionSummary != null &&
                  item.sessionSummary!.isNotEmpty) ...[
                const SizedBox(height: 4),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.event_note_rounded,
                      color: AppTheme.secondaryCyan),
                  title: const Text('Séance concernée (Emploi du temps)'),
                  subtitle: Text(item.sessionSummary!),
                ),
              ],
              if (item.attachment != null) ...[
                const SizedBox(height: 8),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.attach_file),
                  title: Text(item.attachment!.fileName),
                ),
              ],
              if (item.assignedResponsibleName != null) ...[
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.person),
                  title: const Text('Responsable assigné'),
                  subtitle: Text(item.assignedResponsibleName!),
                ),
              ],
              const Divider(),
              const Text('Échanges', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              if (responses.isEmpty) const Text('Aucune réponse pour le moment'),
              ...responses.map((response) => Card(
                    child: ListTile(
                      title: Text(response.authorName),
                      subtitle: Text(response.message),
                      trailing: response.additionalInfoRequest
                          ? const Chip(label: Text('Information'))
                          : null,
                    ),
                  )),
              const SizedBox(height: 12),
              const Text('Historique', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              ...history.map((entry) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.history),
                    title: Text(entry.action.replaceAll('_', ' ')),
                    subtitle: Text('${entry.details}\n${entry.actorName}'),
                  )),
              const SizedBox(height: 12),
              if (item.status == ReclamationStatus.EN_ATTENTE)
                OutlinedButton.icon(
                  onPressed: () => _cancel(item),
                  icon: const Icon(Icons.cancel_outlined),
                  label: const Text('Annuler la réclamation'),
                ),
              if (_repo.role == 'ADMINISTRATEUR' ||
                  _repo.role == 'RESPONSABLE_PEDAGOGIQUE' ||
                  (_session.isTeacherOnly &&
                      _isTeacherClassReclamation(item))) ...[
                const SizedBox(height: 8),
                ElevatedButton.icon(
                  onPressed: () => _staffResponse(item, false),
                  icon: const Icon(Icons.reply),
                  label: const Text('Répondre'),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () => _staffResponse(item, true),
                  icon: const Icon(Icons.help_outline),
                  label: const Text('Demander des informations'),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () => _resolve(item),
                  icon: const Icon(Icons.verified),
                  label: const Text('Résoudre / rejeter'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _cancel(ReclamationModel item) async {
    Navigator.pop(context);
    try {
      await _api.action(item.id, 'cancel', {'justification': 'Annulée par le demandeur'},
          userId: _repo.userId, role: _repo.role, name: _repo.userName);
      await _repo.sync();
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<void> _staffResponse(ReclamationModel item, bool requestInfo) async {
    final controller = TextEditingController();
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(requestInfo ? 'Demander des informations' : 'Répondre'),
        content: TextField(
          controller: controller,
          maxLines: 5,
          decoration: const InputDecoration(labelText: 'Message'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
          ElevatedButton(
            onPressed: () async {
              if (controller.text.trim().isEmpty) return;
              Navigator.pop(ctx);
              await _api.respond(item.id, controller.text.trim(), requestInfo,
                  userId: _repo.userId, role: _repo.role, name: _repo.userName);
              await _repo.sync();
            },
            child: const Text('Envoyer'),
          ),
        ],
      ),
    );
  }

  Future<void> _resolve(ReclamationModel item) async {
    final controller = TextEditingController();
    ReclamationStatus status = ReclamationStatus.RESOLUE;
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Clôturer la réclamation'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<ReclamationStatus>(
                initialValue: status,
                items: const [
                  DropdownMenuItem(value: ReclamationStatus.RESOLUE, child: Text('Résolue')),
                  DropdownMenuItem(value: ReclamationStatus.REJETEE, child: Text('Rejetée')),
                ],
                onChanged: (value) => setDialogState(() => status = value!),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                maxLines: 4,
                decoration: const InputDecoration(labelText: 'Justification obligatoire'),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
            ElevatedButton(
              onPressed: () async {
                if (controller.text.trim().isEmpty) return;
                Navigator.pop(ctx);
                await _api.action(item.id, 'status',
                    {'status': status.name, 'justification': controller.text.trim()},
                    userId: _repo.userId, role: _repo.role, name: _repo.userName);
                await _repo.sync();
              },
              child: const Text('Confirmer'),
            ),
          ],
        ),
      ),
    );
  }

  void _showNotifications() {
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: _repo.notifications.isEmpty
              ? [const Padding(padding: EdgeInsets.all(20), child: Text('Aucune notification'))]
              : _repo.notifications
                  .map((item) => ListTile(
                        leading: Icon(item.read ? Icons.notifications_none : Icons.notifications_active,
                            color: item.read ? null : AppTheme.secondaryCyan),
                        title: Text(item.title),
                        subtitle: Text(item.message),
                      ))
                  .toList(),
        ),
      ),
    );
  }
}
