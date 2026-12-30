import 'package:flutter/material.dart';
import '../../models/course_schedule_models.dart';
import '../../services/course_schedule_repository.dart';
import '../../theme/app_theme.dart';

class SessionFormScreen extends StatefulWidget {
  final ScheduleSessionModel? sessionToEdit;
  final CourseModel? prefillCourse;
  final DateTime? initialDate;
  final String? initialRoomId;
  final String? initialStartTime;
  final String? initialEndTime;

  const SessionFormScreen({
    super.key,
    this.sessionToEdit,
    this.prefillCourse,
    this.initialDate,
    this.initialRoomId,
    this.initialStartTime,
    this.initialEndTime,
  });

  @override
  State<SessionFormScreen> createState() => _SessionFormScreenState();
}

class _SessionFormScreenState extends State<SessionFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final CourseScheduleRepository _repo = CourseScheduleRepository();

  String? _selectedCourseId;
  String? _selectedSubjectId;
  String? _selectedClasse;
  String _selectedGroupe = 'Classe entière';
  late TextEditingController _teacherController;
  String? _selectedRoomId;
  DateTime _selectedDate = DateTime.now();
  TimeOfDay _startTime = const TimeOfDay(hour: 8, minute: 30);
  TimeOfDay _endTime = const TimeOfDay(hour: 10, minute: 30);
  SessionType _selectedType = SessionType.CM;
  SessionStatus _selectedStatus = SessionStatus.planifiee;
  late TextEditingController _notesController;

  bool get isEditing => widget.sessionToEdit != null;

  @override
  void initState() {
    super.initState();
    final s = widget.sessionToEdit;
    final c = widget.prefillCourse;
    if (s != null) {
      _selectedCourseId = s.coursId;
      _selectedSubjectId = s.matiereId;
      _selectedClasse = s.classe;
      _selectedGroupe = s.groupe;
      _teacherController = TextEditingController(text: s.enseignantNom);
      _selectedRoomId = s.salleId;
      _selectedDate = s.date;
      _startTime = _parseTime(s.heureDebut);
      _endTime = _parseTime(s.heureFin);
      _selectedType = s.typeSeance;
      _selectedStatus = s.statut;
      _notesController = TextEditingController(text: s.notes);
    } else if (c != null) {
      _selectedCourseId = c.id;
      _selectedSubjectId = c.matiereId;
      _selectedClasse = c.classe;
      _selectedGroupe = c.groupe;
      _teacherController = TextEditingController(text: c.enseignantNom);
      _selectedRoomId =
          _repo.rooms.isNotEmpty ? _repo.rooms.first.id : null;
      _selectedDate = widget.initialDate ?? DateTime.now();
      _notesController = TextEditingController();
    } else {
      _selectedSubjectId =
          _repo.subjects.isNotEmpty ? _repo.subjects.first.id : null;
      _selectedClasse = _repo.availableClasses.isNotEmpty
          ? _repo.availableClasses.first
          : null;
      _teacherController = TextEditingController(
        text: _repo.availableTeachers.isNotEmpty
            ? _repo.availableTeachers.first
            : '',
      );
      _selectedRoomId = widget.initialRoomId ??
          (_repo.rooms.isNotEmpty ? _repo.rooms.first.id : null);
      _selectedDate = widget.initialDate ?? DateTime.now();
      if (widget.initialStartTime != null) {
        _startTime = _parseTime(widget.initialStartTime!);
      }
      if (widget.initialEndTime != null) {
        _endTime = _parseTime(widget.initialEndTime!);
      }
      _notesController = TextEditingController();
    }
  }

  @override
  void dispose() {
    _teacherController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  TimeOfDay _parseTime(String hhmm) {
    final parts = hhmm.split(':');
    if (parts.length != 2) return const TimeOfDay(hour: 8, minute: 30);
    return TimeOfDay(
      hour: int.tryParse(parts[0]) ?? 8,
      minute: int.tryParse(parts[1]) ?? 30,
    );
  }

  String _formatTime(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  List<String> _liveConflicts() {
    if (_selectedSubjectId == null ||
        _selectedRoomId == null ||
        _selectedClasse == null ||
        _teacherController.text.trim().isEmpty) {
      return [];
    }
    final candidate = ScheduleSessionModel(
      id: isEditing ? widget.sessionToEdit!.id : 'preview',
      coursId: _selectedCourseId,
      matiereId: _selectedSubjectId!,
      classe: _selectedClasse!,
      groupe: _selectedGroupe,
      enseignantNom: _teacherController.text.trim(),
      salleId: _selectedRoomId!,
      date: _selectedDate,
      heureDebut: _formatTime(_startTime),
      heureFin: _formatTime(_endTime),
      typeSeance: _selectedType,
      statut: _selectedStatus,
    );
    return _repo.checkCandidateConflicts(
      candidate,
      excludeSessionId: isEditing ? widget.sessionToEdit!.id : null,
    );
  }

  void _applyCourseTemplate(CourseModel course) {
    setState(() {
      _selectedCourseId = course.id;
      _selectedSubjectId = course.matiereId;
      _selectedClasse = course.classe;
      _selectedGroupe = course.groupe;
      _teacherController.text = course.enseignantNom;
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2024),
      lastDate: DateTime(2030),
      helpText: 'Date de la séance',
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _pickTime(bool isStart) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: isStart ? _startTime : _endTime,
      builder: (ctx, child) => MediaQuery(
        data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() {
        if (isStart) {
          _startTime = picked;
        } else {
          _endTime = picked;
        }
      });
    }
  }

  Future<void> _saveSession() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedSubjectId == null) {
      _showError('Veuillez sélectionner une matière.');
      return;
    }
    if (_selectedClasse == null) {
      _showError('Veuillez sélectionner une classe.');
      return;
    }
    if (_selectedRoomId == null) {
      _showError('Veuillez sélectionner une salle.');
      return;
    }

    final startMin = _startTime.hour * 60 + _startTime.minute;
    final endMin = _endTime.hour * 60 + _endTime.minute;
    if (endMin <= startMin) {
      _showError(
          'L\'heure de fin doit être strictement postérieure à l\'heure de début.');
      return;
    }

    final session = ScheduleSessionModel(
      id: isEditing
          ? widget.sessionToEdit!.id
          : 'ses_${DateTime.now().millisecondsSinceEpoch}',
      coursId: _selectedCourseId,
      matiereId: _selectedSubjectId!,
      classe: _selectedClasse!,
      groupe: _selectedGroupe,
      enseignantNom: _teacherController.text.trim(),
      salleId: _selectedRoomId!,
      date: _selectedDate,
      heureDebut: _formatTime(_startTime),
      heureFin: _formatTime(_endTime),
      typeSeance: _selectedType,
      statut: _selectedStatus,
      notes: _notesController.text.trim(),
    );

    try {
      if (isEditing) {
        await _repo.updateSession(session);
      } else {
        await _repo.addSession(session);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isEditing
                  ? 'Séance mise à jour dans l\'emploi du temps'
                  : 'Séance planifiée avec succès',
            ),
            backgroundColor: AppTheme.statusActive,
          ),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      _showError(e.toString().replaceAll('Exception: ', ''));
    }
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: AppTheme.statusError,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final conflicts = _liveConflicts();
    final subjects = _repo.subjects;
    final rooms = _repo.rooms;
    final courses = _repo.courses;
    final classes = _repo.availableClasses;
    final groups = _repo.availableGroups;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Modifier la séance' : 'Nouvelle Séance'),
        actions: [
          TextButton.icon(
            onPressed: _saveSession,
            icon:
                Icon(Icons.check, color: Theme.of(context).colorScheme.primary),
            label: Text(
              'Enregistrer',
              style: TextStyle(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (conflicts.isNotEmpty) ...[
              Container(
                padding: const EdgeInsets.all(14),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: AppTheme.statusError.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                      color: AppTheme.statusError.withOpacity(0.45), width: 1.2),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.warning_amber_rounded,
                            color: AppTheme.statusError, size: 20),
                        SizedBox(width: 8),
                        Text(
                          'Conflit / Chevauchement détecté',
                          style: TextStyle(
                            color: AppTheme.statusError,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ...conflicts.map((msg) => Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            '• $msg',
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppTheme.statusError,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        )),
                  ],
                ),
              ),
            ],
            if (!isEditing && courses.isNotEmpty) ...[
              _buildSectionHeader(
                  'Modèle depuis un Cours (optionnel)', Icons.link_rounded),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: _selectedCourseId,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Pré-remplir depuis une affectation de cours',
                  prefixIcon: Icon(Icons.auto_fix_high_outlined),
                ),
                items: courses
                    .map((c) => DropdownMenuItem(
                          value: c.id,
                          child: Text(
                            '${c.matiereCode} • ${c.classe} (${c.groupe}) — ${c.enseignantNom}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ))
                    .toList(),
                onChanged: (val) {
                  if (val != null) {
                    final match = courses.firstWhere((c) => c.id == val);
                    _applyCourseTemplate(match);
                  }
                },
              ),
              const SizedBox(height: 20),
            ],
            _buildSectionHeader(
                'Matière, Classe & Enseignant', Icons.menu_book_rounded),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: subjects.any((s) => s.id == _selectedSubjectId)
                  ? _selectedSubjectId
                  : null,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Matière *',
                prefixIcon: Icon(Icons.book_outlined),
              ),
              items: subjects
                  .map((s) => DropdownMenuItem(
                        value: s.id,
                        child: Text('[${s.code}] ${s.libelle}',
                            overflow: TextOverflow.ellipsis),
                      ))
                  .toList(),
              onChanged: (val) => setState(() => _selectedSubjectId = val),
              validator: (val) =>
                  val == null ? 'Sélectionnez une matière' : null,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: classes.contains(_selectedClasse)
                        ? _selectedClasse
                        : null,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Classe *',
                      prefixIcon: Icon(Icons.class_outlined),
                    ),
                    items: classes
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (val) => setState(() => _selectedClasse = val),
                    validator: (val) =>
                        val == null ? 'Classe requise' : null,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: groups.contains(_selectedGroupe)
                        ? _selectedGroupe
                        : groups.first,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Groupe *',
                      prefixIcon: Icon(Icons.groups_outlined),
                    ),
                    items: groups
                        .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedGroupe = val);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _teacherController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: 'Enseignant *',
                prefixIcon: const Icon(Icons.person_outline),
                suffixIcon: PopupMenuButton<String>(
                  icon: const Icon(Icons.arrow_drop_down),
                  tooltip: 'Choisir un enseignant',
                  onSelected: (val) {
                    setState(() => _teacherController.text = val);
                  },
                  itemBuilder: (_) => _repo.availableTeachers
                      .map((t) => PopupMenuItem(value: t, child: Text(t)))
                      .toList(),
                ),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'L\'enseignant est obligatoire'
                  : null,
            ),
            const SizedBox(height: 20),
            _buildSectionHeader(
                'Date, Horaires & Salle (Règles CDC)', Icons.schedule_rounded),
            const SizedBox(height: 12),
            InkWell(
              onTap: _pickDate,
              borderRadius: BorderRadius.circular(12),
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Date de la séance *',
                  prefixIcon: Icon(Icons.calendar_today_outlined),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${_selectedDate.day.toString().padLeft(2, '0')}/${_selectedDate.month.toString().padLeft(2, '0')}/${_selectedDate.year}',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const Icon(Icons.edit_calendar_outlined, size: 18),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () => _pickTime(true),
                    borderRadius: BorderRadius.circular(12),
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Heure début *',
                        prefixIcon: Icon(Icons.access_time_rounded),
                      ),
                      child: Text(
                        _formatTime(_startTime),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: InkWell(
                    onTap: () => _pickTime(false),
                    borderRadius: BorderRadius.circular(12),
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Heure fin *',
                        prefixIcon: Icon(Icons.access_time_filled_rounded),
                      ),
                      child: Text(
                        _formatTime(_endTime),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: rooms.any((r) => r.id == _selectedRoomId)
                  ? _selectedRoomId
                  : null,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Salle *',
                prefixIcon: Icon(Icons.meeting_room_outlined),
              ),
              items: rooms
                  .map((r) => DropdownMenuItem(
                        value: r.id,
                        child: Text(
                          '${r.nom} (${r.capacite} pl.${r.disponible ? "" : " - Indisponible"})',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ))
                  .toList(),
              onChanged: (val) => setState(() => _selectedRoomId = val),
              validator: (val) => val == null ? 'Salle obligatoire' : null,
            ),
            const SizedBox(height: 20),
            _buildSectionHeader(
                'Type, Statut & Remarques', Icons.tune_rounded),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<SessionType>(
                    initialValue: _selectedType,
                    decoration: const InputDecoration(
                      labelText: 'Type de séance',
                      prefixIcon: Icon(Icons.category_outlined),
                    ),
                    items: SessionType.values
                        .map((t) =>
                            DropdownMenuItem(value: t, child: Text(t.label)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedType = val);
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<SessionStatus>(
                    initialValue: _selectedStatus,
                    decoration: const InputDecoration(
                      labelText: 'Statut',
                      prefixIcon: Icon(Icons.flag_outlined),
                    ),
                    items: SessionStatus.values
                        .map((s) =>
                            DropdownMenuItem(value: s, child: Text(s.label)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedStatus = val);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _notesController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Contenu / Notes de séance (optionnel)',
                hintText: 'Ex: Chapitre 2, matériel requis...',
                prefixIcon: Icon(Icons.notes_rounded),
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _saveSession,
              icon: const Icon(Icons.save_rounded),
              label: Text(
                isEditing ? 'Mettre à jour la séance' : 'Planifier la séance',
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppTheme.secondaryCyan),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.2,
          ),
        ),
      ],
    );
  }
}
