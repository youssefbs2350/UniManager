import 'package:flutter/material.dart';
import '../../models/course_schedule_models.dart';
import '../../models/student_model.dart';
import '../../services/course_schedule_repository.dart';
import '../../services/student_repository.dart';
import '../../services/user_session_controller.dart';
import '../../theme/app_theme.dart';
import '../../widgets/stat_card.dart';
import 'assisted_schedule_sheet.dart';
import 'course_form_screen.dart';
import 'drag_drop_schedule_sheet.dart';
import 'room_architecture_view.dart';
import 'room_form_screen.dart';
import 'session_detail_sheet.dart';
import 'session_form_screen.dart';
import 'subject_form_screen.dart';
import 'timetable_export_sheet.dart';

enum PlanningScope { all, student, classe, teacher, room }
enum RoomViewMode { blueprint, matrix, list }
enum _Module3Tab { planning, subjects, courses, rooms }

class TimetableModuleScreen extends StatefulWidget {
  const TimetableModuleScreen({super.key});

  @override
  State<TimetableModuleScreen> createState() => _TimetableModuleScreenState();
}

class _TimetableModuleScreenState extends State<TimetableModuleScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;
  final CourseScheduleRepository _repo = CourseScheduleRepository();
  final StudentRepository _studentRepo = StudentRepository();
  final ThemeController _themeController = ThemeController();
  final UserSessionController _session = UserSessionController();

  List<_Module3Tab> get _activeTabs {
    if (_session.isStudentOnly) {
      return const [_Module3Tab.planning];
    }
    if (_session.isTeacherOnly) {
      return const [
        _Module3Tab.planning,
        _Module3Tab.courses,
        _Module3Tab.rooms,
      ];
    }
    return const [
      _Module3Tab.planning,
      _Module3Tab.subjects,
      _Module3Tab.courses,
      _Module3Tab.rooms,
    ];
  }

  // Planning state
  bool _isWeeklyView = true;
  DateTime _focusedDate = DateTime.now();
  PlanningScope _scope = PlanningScope.all;
  String? _selectedStudentId;
  String? _selectedClasse;
  String? _selectedTeacher;
  String? _selectedRoomId;
  SessionType? _selectedSessionType;

  // Subjects tab state
  final TextEditingController _subjectSearchCtrl = TextEditingController();
  String? _subjectFiliereFilter;
  String _subjectSort = 'code_asc';

  // Courses tab state
  final TextEditingController _courseSearchCtrl = TextEditingController();
  String? _courseClasseFilter;

  // Rooms tab state
  final TextEditingController _roomSearchCtrl = TextEditingController();
  RoomType? _roomTypeFilter;
  RoomViewMode _roomViewMode = RoomViewMode.blueprint;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _activeTabs.length, vsync: this);
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
    _session.addListener(_onSessionChanged);
  }

  void _onSessionChanged() {
    if (!mounted) return;
    final desired = _activeTabs.length;
    if (_tabController.length != desired) {
      _tabController.dispose();
      _tabController = TabController(length: desired, vsync: this);
      _tabController.addListener(() {
        if (mounted) setState(() {});
      });
    }
    setState(() {});
  }

  @override
  void dispose() {
    _session.removeListener(_onSessionChanged);
    _tabController.dispose();
    _subjectSearchCtrl.dispose();
    _courseSearchCtrl.dispose();
    _roomSearchCtrl.dispose();
    super.dispose();
  }

  DateTime _startOfWeek(DateTime d) {
    final clean = DateTime(d.year, d.month, d.day);
    return clean.subtract(Duration(days: clean.weekday - 1));
  }

  String _fmtShortDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}';

  String _weekdayLabel(DateTime d) {
    const names = [
      'Lundi',
      'Mardi',
      'Mercredi',
      'Jeudi',
      'Vendredi',
      'Samedi',
      'Dimanche',
    ];
    return names[d.weekday - 1];
  }

  void _openAssistedGenerator() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) =>
          AssistedScheduleSheet(weekStart: _startOfWeek(_focusedDate)),
    );
  }

  void _openDragDropPlanner() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => DragDropScheduleSheet(weekStart: today),
    );
  }

  void _openExportSheet({bool? forceTeacher, String? target}) {
    final bool isTeacher =
        forceTeacher ?? (_scope == PlanningScope.teacher);
    final String? initialTarget = target ??
        (isTeacher ? _selectedTeacher : _selectedClasse);
    final startDay = DateTime(
        _focusedDate.year, _focusedDate.month, _focusedDate.day);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => TimetableExportSheet(
        weekStart: startDay,
        initialIsTeacher: isTeacher,
        initialTarget: initialTarget,
      ),
    );
  }

  void _openConflictsModal(List<ScheduleConflict> initialConflicts) {
    bool isResolving = false;
    List<String> resolutionLog = [];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (modalCtx, setModalState) {
          final conflicts = _repo.detectAllConflicts();
          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        conflicts.isEmpty
                            ? Icons.verified_rounded
                            : Icons.warning_amber_rounded,
                        color: conflicts.isEmpty
                            ? AppTheme.statusActive
                            : AppTheme.statusError,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          conflicts.isEmpty
                              ? 'Aucun conflit détecté'
                              : '${conflicts.length} conflit(s) détecté(s)',
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (resolutionLog.isNotEmpty) ...[
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.statusActive.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color:
                                AppTheme.statusActive.withValues(alpha: 0.35)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${resolutionLog.length} conflit(s) résolu(s) automatiquement :',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                              color: AppTheme.statusActive,
                            ),
                          ),
                          const SizedBox(height: 6),
                          ...resolutionLog.map(
                            (line) => Padding(
                              padding: const EdgeInsets.only(bottom: 3),
                              child: Text('• $line',
                                  style: const TextStyle(fontSize: 12)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (conflicts.isEmpty)
                    const Text(
                      'Toutes les séances planifiées respectent les règles d\'occupation des salles, la disponibilité des enseignants et les créneaux des classes.',
                      style:
                          TextStyle(color: Color(0xFF64748B), fontSize: 13.5),
                    )
                  else
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 320),
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: conflicts.length,
                        itemBuilder: (_, i) {
                          final c = conflicts[i];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 10),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: AppTheme.statusError
                                    .withValues(alpha: 0.14),
                                child: const Icon(Icons.error_outline,
                                    color: AppTheme.statusError),
                              ),
                              title: Text('${c.type} • ${c.resource}',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13.5)),
                              subtitle: Text(
                                '${c.date} : ${c.sessionA.matiereCode} (${c.sessionA.heureDebut}-${c.sessionA.heureFin}) vs ${c.sessionB.matiereCode} (${c.sessionB.heureDebut}-${c.sessionB.heureFin})',
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  const SizedBox(height: 14),
                  if (conflicts.isNotEmpty &&
                      _session.canViewConflictsAndGenerate) ...[
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.statusActive,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: isResolving
                            ? null
                            : () async {
                                setModalState(() => isResolving = true);
                                try {
                                  final res =
                                      await _repo.autoResolveConflicts();
                                  final details =
                                      List<String>.from(res['details'] ?? []);
                                  if (!modalCtx.mounted) return;
                                  setModalState(() {
                                    isResolving = false;
                                    resolutionLog = details;
                                  });
                                  if (mounted) {
                                    setState(() {});
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                            '${res['resolvedCount']} conflit(s) résolu(s) automatiquement.'),
                                        backgroundColor: AppTheme.statusActive,
                                      ),
                                    );
                                  }
                                } catch (e) {
                                  if (modalCtx.mounted) {
                                    setModalState(() => isResolving = false);
                                  }
                                  if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('Erreur : $e'),
                                        backgroundColor: AppTheme.statusError,
                                      ),
                                    );
                                  }
                                }
                              },
                        icon: isResolving
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.auto_fix_high_rounded),
                        label: Text(isResolving
                            ? 'Résolution en cours...'
                            : 'Résoudre automatiquement les conflits'),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Fermer'),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget? _buildFab() {
    final currentTab = _activeTabs[_tabController.index];
    switch (currentTab) {
      case _Module3Tab.planning:
        if (!_session.canManageCoursesAndSchedule) return null;
        return FloatingActionButton.extended(
          backgroundColor: AppTheme.primaryBlue,
          icon: const Icon(Icons.add_alarm_rounded, color: Colors.white),
          label: const Text('Nouvelle séance',
              style:
                  TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => SessionFormScreen(initialDate: _focusedDate),
              ),
            );
          },
        );
      case _Module3Tab.subjects:
        if (!_session.canManageSubjectsAndRooms) return null;
        return FloatingActionButton.extended(
          backgroundColor: AppTheme.primaryBlue,
          icon: const Icon(Icons.library_add_rounded, color: Colors.white),
          label: const Text('Nouvelle matière',
              style:
                  TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SubjectFormScreen()),
            );
          },
        );
      case _Module3Tab.courses:
        if (!_session.canManageCoursesAndSchedule) return null;
        return FloatingActionButton.extended(
          backgroundColor: AppTheme.primaryBlue,
          icon: const Icon(Icons.add_link_rounded, color: Colors.white),
          label: const Text('Nouveau cours',
              style:
                  TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CourseFormScreen()),
            );
          },
        );
      case _Module3Tab.rooms:
        if (!_session.canManageSubjectsAndRooms) return null;
        return FloatingActionButton.extended(
          backgroundColor: AppTheme.primaryBlue,
          icon: const Icon(Icons.add_business_rounded, color: Colors.white),
          label: const Text('Nouvelle salle',
              style:
                  TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const RoomFormScreen()),
            );
          },
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final subtitleColor =
        isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    return AnimatedBuilder(
      animation: Listenable.merge([_repo, _studentRepo]),
      builder: (context, _) {
        final conflicts = _repo.detectAllConflicts();

        return Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: false,
            title: const Text('Cours & Emploi du temps'),
            actions: [
              if (_session.canViewConflictsAndGenerate)
                IconButton(
                  tooltip: 'Détection des conflits',
                  onPressed: () => _openConflictsModal(conflicts),
                  icon: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Icon(
                        conflicts.isEmpty
                            ? Icons.verified_user_outlined
                            : Icons.warning_amber_rounded,
                        color: conflicts.isEmpty
                            ? AppTheme.statusActive
                            : AppTheme.statusError,
                      ),
                      if (conflicts.isNotEmpty)
                        Positioned(
                          right: -4,
                          top: -4,
                          child: Container(
                            padding: const EdgeInsets.all(3),
                            decoration: const BoxDecoration(
                              color: AppTheme.statusError,
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              '${conflicts.length}',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              IconButton(
                icon: const Icon(Icons.download_rounded),
                tooltip: 'Télécharger emploi du temps',
                onPressed: () => _openExportSheet(),
              ),
              if (_session.canViewConflictsAndGenerate) ...[
                IconButton(
                  icon: const Icon(Icons.drag_indicator_rounded,
                      color: AppTheme.primaryBlue),
                  tooltip: 'Préparation Drag & Drop',
                  onPressed: _openDragDropPlanner,
                ),
                IconButton(
                  icon: const Icon(Icons.auto_fix_high_rounded,
                      color: AppTheme.secondaryCyan),
                  tooltip: 'Génération assistée de planning',
                  onPressed: _openAssistedGenerator,
                ),
              ],
            ],
            bottom: TabBar(
              controller: _tabController,
              isScrollable: false,
              tabs: _activeTabs.map((t) {
                switch (t) {
                  case _Module3Tab.planning:
                    return Tab(
                      icon: const Icon(Icons.calendar_month_outlined),
                      text: _session.isStudentOnly
                          ? 'Mon Emploi'
                          : (_session.isTeacherOnly
                              ? 'Mes Séances'
                              : 'Planning'),
                    );
                  case _Module3Tab.subjects:
                    return const Tab(
                        icon: Icon(Icons.menu_book_outlined),
                        text: 'Matières');
                  case _Module3Tab.courses:
                    return Tab(
                        icon: const Icon(Icons.hub_outlined),
                        text: _session.isTeacherOnly ? 'Mes Cours' : 'Cours');
                  case _Module3Tab.rooms:
                    return const Tab(
                        icon: Icon(Icons.meeting_room_outlined),
                        text: 'Salles');
                }
              }).toList(),
            ),
          ),
          floatingActionButton: _buildFab(),
          body: RefreshIndicator(
            onRefresh: _repo.syncAllWithBackend,
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1380),
                child: TabBarView(
                  controller: _tabController,
                  children: _activeTabs.map((t) {
                    switch (t) {
                      case _Module3Tab.planning:
                        return _buildPlanningTab(
                            isDark, subtitleColor, conflicts);
                      case _Module3Tab.subjects:
                        return _buildSubjectsTab(isDark, subtitleColor);
                      case _Module3Tab.courses:
                        return _buildCoursesTab(isDark, subtitleColor);
                      case _Module3Tab.rooms:
                        return _buildRoomsTab(isDark, subtitleColor);
                    }
                  }).toList(),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  // ===========================================================================
  // ONGLET 1 : PLANNING (Semaine / Journée, par Étudiant / Enseignant / Classe / Salle)
  // ===========================================================================
  Widget _buildPlanningTab(
      bool isDark, Color subtitleColor, List<ScheduleConflict> conflicts) {
    final weekStart = DateTime(
        _focusedDate.year, _focusedDate.month, _focusedDate.day);
    final weekEnd = weekStart.add(const Duration(days: 7)); // Aujourd'hui -> Semaine prochaine
    final startRange = _isWeeklyView
        ? weekStart
        : DateTime(_focusedDate.year, _focusedDate.month, _focusedDate.day);
    final endRange = _isWeeklyView ? weekEnd : startRange;

    final bool isRestrictedRole =
        _session.isStudentOnly || _session.isTeacherOnly;

    final filteredSessions = _repo.filterSessions(
      startDate: startRange,
      endDate: endRange,
      studentId: _session.isStudentOnly
          ? _session.studentId
          : (_scope == PlanningScope.student ? _selectedStudentId : null),
      classe: _session.isStudentOnly
          ? null
          : (_scope == PlanningScope.classe ? _selectedClasse : null),
      enseignant: _session.isTeacherOnly
          ? _session.teacherName
          : (_scope == PlanningScope.teacher ? _selectedTeacher : null),
      salleId: isRestrictedRole
          ? null
          : (_scope == PlanningScope.room ? _selectedRoomId : null),
      typeFilter: _selectedSessionType,
    );

    final students = _studentRepo.activeDirectoryStudents;
    final classes = _repo.availableClasses;
    final teachers = _repo.availableTeachers;
    final rooms = _repo.rooms;

    // Groupement par date
    final grouped = <DateTime, List<ScheduleSessionModel>>{};
    for (final s in filteredSessions) {
      final key = DateTime(s.date.year, s.date.month, s.date.day);
      grouped.putIfAbsent(key, () => []).add(s);
    }
    final sortedDays = grouped.keys.toList()..sort();

    final periodHours = filteredSessions.fold<double>(
        0.0, (acc, s) => acc + s.durationHours);

    return CustomScrollView(
      slivers: [
        // Bandeau profil actif (CDC 1.2)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: _session.role.color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border:
                    Border.all(color: _session.role.color.withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  Icon(_session.role.icon,
                      size: 18, color: _session.role.color),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${_session.roleLabel} • ${_session.activeDisplayName}',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: _session.role.color,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        // KPIs
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: StatCard(
                    title: 'Séances',
                    value: '${filteredSessions.length}',
                    icon: Icons.event_note_outlined,
                    color:
                        isDark ? AppTheme.secondaryCyan : AppTheme.primaryBlue,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: StatCard(
                    title: _isWeeklyView ? 'Heures/Sem' : 'Heures/Jour',
                    value: '${periodHours.toStringAsFixed(0)}h',
                    icon: Icons.schedule_rounded,
                    color: AppTheme.statusActive,
                  ),
                ),
                if (_session.canViewConflictsAndGenerate ||
                    _session.isTeacherOnly) ...[
                  const SizedBox(width: 10),
                  Builder(builder: (_) {
                    final visibleConflicts = _session.isTeacherOnly
                        ? conflicts
                            .where((c) =>
                                _repo.teacherMatches(
                                    c.sessionA.enseignantNom,
                                    _session.teacherName) ||
                                _repo.teacherMatches(
                                    c.sessionB.enseignantNom,
                                    _session.teacherName))
                            .toList()
                        : conflicts;
                    return Expanded(
                      child: StatCard(
                        title: _session.isTeacherOnly
                            ? 'Mes Conflits'
                            : 'Conflits',
                        value: '${visibleConflicts.length}',
                        icon: Icons.warning_amber_rounded,
                        color: visibleConflicts.isEmpty
                            ? AppTheme.statusGraduated
                            : AppTheme.statusError,
                        onTap: () => _openConflictsModal(visibleConflicts),
                      ),
                    );
                  }),
                ],
              ],
            ),
          ),
        ),

        // Sélecteur Semaine / Journée + Navigateur de date
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Card(
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: SegmentedButton<bool>(
                            segments: const [
                              ButtonSegment(
                                value: true,
                                label: Text('Semaine'),
                                icon: Icon(Icons.view_week_outlined, size: 16),
                              ),
                              ButtonSegment(
                                value: false,
                                label: Text('Journée'),
                                icon: Icon(Icons.today_outlined, size: 16),
                              ),
                            ],
                            selected: {_isWeeklyView},
                            onSelectionChanged: (val) =>
                                setState(() => _isWeeklyView = val.first),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.chevron_left_rounded),
                          onPressed: () {
                            setState(() {
                              _focusedDate = _focusedDate.subtract(
                                  Duration(days: _isWeeklyView ? 7 : 1));
                            });
                          },
                        ),
                        InkWell(
                          onTap: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: _focusedDate,
                              firstDate: DateTime(2024),
                              lastDate: DateTime(2030),
                            );
                            if (picked != null) {
                              setState(() => _focusedDate = picked);
                            }
                          },
                          child: Column(
                            children: [
                              Text(
                                _isWeeklyView
                                    ? 'Semaine du ${_fmtShortDate(weekStart)} au ${_fmtShortDate(weekEnd)}'
                                    : '${_weekdayLabel(_focusedDate)} ${_fmtShortDate(_focusedDate)}/${_focusedDate.year}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800, fontSize: 14),
                              ),
                              Text(
                                'Appuyez pour choisir une date',
                                style: TextStyle(
                                    fontSize: 11, color: subtitleColor),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.chevron_right_rounded),
                          onPressed: () {
                            setState(() {
                              _focusedDate = _focusedDate.add(
                                  Duration(days: _isWeeklyView ? 7 : 1));
                            });
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),

        // Consultation par : Tous / Étudiant / Classe / Enseignant / Salle (réservé Admin & Resp. Pédagogique)
        if (!isRestrictedRole) ...[
          SliverToBoxAdapter(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Row(
                children: [
                  _scopeChip('Tout', PlanningScope.all, Icons.apps_rounded),
                  const SizedBox(width: 8),
                  _scopeChip('Par Étudiant', PlanningScope.student,
                      Icons.person_search),
                  const SizedBox(width: 8),
                  _scopeChip(
                      'Par Classe', PlanningScope.classe, Icons.class_outlined),
                  const SizedBox(width: 8),
                  _scopeChip('Par Enseignant', PlanningScope.teacher,
                      Icons.badge_outlined),
                  const SizedBox(width: 8),
                  _scopeChip('Par Salle', PlanningScope.room,
                      Icons.meeting_room_outlined),
                ],
              ),
            ),
          ),

          // Dropdown cible selon le scope choisi
          if (_scope != PlanningScope.all)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
                child: Column(
                  children: [
                    _buildScopeTargetDropdown(
                        students, classes, teachers, rooms),
                    if (_scope == PlanningScope.teacher ||
                        _scope == PlanningScope.classe) ...[
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.download_rounded, size: 18),
                          label: Text(
                            _scope == PlanningScope.teacher
                                ? 'Télécharger l\'emploi de cet enseignant (PDF / CSV)'
                                : 'Télécharger l\'emploi de cette classe (PDF / CSV)',
                          ),
                          onPressed: () => _openExportSheet(
                            forceTeacher: _scope == PlanningScope.teacher,
                            target: _scope == PlanningScope.teacher
                                ? _selectedTeacher
                                : _selectedClasse,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
        ],

        // Filtre par type de séance (CM / TD / TP / Examen)
        SliverToBoxAdapter(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Row(
              children: [
                FilterChip(
                  label: const Text('Tous types'),
                  selected: _selectedSessionType == null,
                  onSelected: (_) =>
                      setState(() => _selectedSessionType = null),
                ),
                const SizedBox(width: 8),
                ...SessionType.values.map((t) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: Text(t.label),
                        selected: _selectedSessionType == t,
                        selectedColor: t.color.withOpacity(0.18),
                        checkmarkColor: t.color,
                        onSelected: (_) => setState(() =>
                            _selectedSessionType =
                                _selectedSessionType == t ? null : t),
                      ),
                    )),
              ],
            ),
          ),
        ),

        // Contenu Planning
        sortedDays.isEmpty
            ? SliverFillRemaining(
                hasScrollBody: false,
                child: _buildEmptyState(
                  icon: Icons.event_busy_rounded,
                  title: 'Aucune séance programmée',
                  subtitle:
                      'Modifiez la période/les filtres ou ajoutez une nouvelle séance.',
                  subtitleColor: subtitleColor,
                  onReset: () {
                    setState(() {
                      _scope = PlanningScope.all;
                      _selectedSessionType = null;
                      _focusedDate = DateTime.now();
                    });
                  },
                ),
              )
            : SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final day = sortedDays[index];
                      final daySessions = grouped[day]!;
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Row(
                              children: [
                                Container(
                                  width: 4,
                                  height: 18,
                                  decoration: BoxDecoration(
                                    color: AppTheme.secondaryCyan,
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '${_weekdayLabel(day)} ${_fmtShortDate(day)}',
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '(${daySessions.length} séance${daySessions.length > 1 ? 's' : ''})',
                                  style: TextStyle(
                                      fontSize: 12, color: subtitleColor),
                                ),
                              ],
                            ),
                          ),
                          ...daySessions.map((s) =>
                              _buildSessionCard(s, isDark, subtitleColor)),
                        ],
                      );
                    },
                    childCount: sortedDays.length,
                  ),
                ),
              ),
      ],
    );
  }

  Widget _scopeChip(String label, PlanningScope target, IconData icon) {
    final selected = _scope == target;
    return FilterChip(
      avatar: Icon(icon,
          size: 16,
          color: selected ? AppTheme.secondaryCyan : const Color(0xFF64748B)),
      label: Text(label),
      selected: selected,
      selectedColor: AppTheme.secondaryCyan.withOpacity(0.16),
      checkmarkColor: AppTheme.secondaryCyan,
      onSelected: (_) {
        setState(() {
          _scope = target;
          if (target == PlanningScope.student &&
              _selectedStudentId == null &&
              _studentRepo.activeDirectoryStudents.isNotEmpty) {
            _selectedStudentId = _studentRepo.activeDirectoryStudents.first.id;
          } else if (target == PlanningScope.classe &&
              _selectedClasse == null &&
              _repo.availableClasses.isNotEmpty) {
            _selectedClasse = _repo.availableClasses.first;
          } else if (target == PlanningScope.teacher &&
              _selectedTeacher == null &&
              _repo.availableTeachers.isNotEmpty) {
            _selectedTeacher = _repo.availableTeachers.first;
          } else if (target == PlanningScope.room &&
              _selectedRoomId == null &&
              _repo.rooms.isNotEmpty) {
            _selectedRoomId = _repo.rooms.first.id;
          }
        });
      },
    );
  }

  Widget _buildScopeTargetDropdown(
    List<Student> students,
    List<String> classes,
    List<String> teachers,
    List<RoomModel> rooms,
  ) {
    switch (_scope) {
      case PlanningScope.student:
        return DropdownButtonFormField<String>(
          initialValue: students.any((s) => s.id == _selectedStudentId)
              ? _selectedStudentId
              : null,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Étudiant sélectionné',
            prefixIcon: Icon(Icons.school_outlined),
          ),
          items: students
              .map((s) => DropdownMenuItem(
                    value: s.id,
                    child: Text('${s.nomComplet} (${s.classe})',
                        overflow: TextOverflow.ellipsis),
                  ))
              .toList(),
          onChanged: (val) => setState(() => _selectedStudentId = val),
        );
      case PlanningScope.classe:
        return DropdownButtonFormField<String>(
          initialValue:
              classes.contains(_selectedClasse) ? _selectedClasse : null,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Classe sélectionnée',
            prefixIcon: Icon(Icons.class_outlined),
          ),
          items: classes
              .map((c) => DropdownMenuItem(value: c, child: Text(c)))
              .toList(),
          onChanged: (val) => setState(() => _selectedClasse = val),
        );
      case PlanningScope.teacher:
        return DropdownButtonFormField<String>(
          initialValue:
              teachers.contains(_selectedTeacher) ? _selectedTeacher : null,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Enseignant sélectionné',
            prefixIcon: Icon(Icons.person_outline),
          ),
          items: teachers
              .map((t) => DropdownMenuItem(value: t, child: Text(t)))
              .toList(),
          onChanged: (val) => setState(() => _selectedTeacher = val),
        );
      case PlanningScope.room:
        return DropdownButtonFormField<String>(
          initialValue:
              rooms.any((r) => r.id == _selectedRoomId) ? _selectedRoomId : null,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Salle sélectionnée',
            prefixIcon: Icon(Icons.meeting_room_outlined),
          ),
          items: rooms
              .map((r) => DropdownMenuItem(
                  value: r.id, child: Text('${r.nom} (${r.batiment})')))
              .toList(),
          onChanged: (val) => setState(() => _selectedRoomId = val),
        );
      case PlanningScope.all:
        return const SizedBox.shrink();
    }
  }

  Widget _buildSessionCard(
      ScheduleSessionModel s, bool isDark, Color subtitleColor) {
    final typeColor = s.typeSeance.color;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          showModalBottomSheet(
            context: context,
            isScrollControlled: true,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            builder: (_) => SessionDetailSheet(session: s),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Colonne Horaire
              Container(
                width: 72,
                padding:
                    const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
                decoration: BoxDecoration(
                  color: typeColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: typeColor.withOpacity(0.28)),
                ),
                child: Column(
                  children: [
                    Text(
                      s.heureDebut,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                        color: typeColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      s.heureFin,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 11.5,
                        color: subtitleColor,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: typeColor,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        s.typeSeance.label,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              // Infos Séance
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            s.matiereLibelle.isNotEmpty
                                ? s.matiereLibelle
                                : s.matiereId,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: s.statut.color.withOpacity(0.14),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            s.statut.label,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: s.statut.color,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        _infoTag(Icons.class_outlined,
                            '${s.classe} (${s.groupe})', AppTheme.secondaryCyan),
                        _infoTag(Icons.meeting_room_outlined, s.salleNom,
                            AppTheme.accentIndigo),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.person_outline,
                            size: 14, color: subtitleColor),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            s.enseignantNom,
                            style:
                                TextStyle(fontSize: 12.5, color: subtitleColor),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ===========================================================================
  // ONGLET 2 : MATIÈRES (CRUD + Code, Libellé, Volume horaire, Coefficient)
  // ===========================================================================
  Widget _buildSubjectsTab(bool isDark, Color subtitleColor) {
    final filtered = _repo.filterSubjects(
      query: _subjectSearchCtrl.text,
      filiere: _subjectFiliereFilter,
      sortBy: _subjectSort,
    );

    final totalVolume = _repo.subjects
        .fold<double>(0.0, (acc, s) => acc + s.volumeHoraire);
    final avgCoeff = _repo.subjects.isEmpty
        ? 0.0
        : _repo.subjects.fold<double>(0.0, (acc, s) => acc + s.coefficient) /
            _repo.subjects.length;

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: StatCard(
                    title: 'Matières',
                    value: '${_repo.subjects.length}',
                    icon: Icons.menu_book_outlined,
                    color:
                        isDark ? AppTheme.secondaryCyan : AppTheme.primaryBlue,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: StatCard(
                    title: 'Vol. Total',
                    value: '${totalVolume.toStringAsFixed(0)}h',
                    icon: Icons.timer_outlined,
                    color: AppTheme.statusActive,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: StatCard(
                    title: 'Coeff. Moy',
                    value: avgCoeff.toStringAsFixed(1),
                    icon: Icons.calculate_outlined,
                    color: AppTheme.statusGraduated,
                  ),
                ),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _subjectSearchCtrl,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: 'Rechercher par code, libellé, filière...',
                      prefixIcon: Icon(Icons.search, color: subtitleColor),
                      suffixIcon: _subjectSearchCtrl.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear, size: 18),
                              onPressed: () {
                                _subjectSearchCtrl.clear();
                                setState(() {});
                              },
                            )
                          : null,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  tooltip: 'Trier les matières',
                  icon: const Icon(Icons.sort_rounded),
                  onPressed: _showSubjectSortSheet,
                ),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Row(
              children: [
                FilterChip(
                  label: const Text('Toutes'),
                  selected: _subjectFiliereFilter == null,
                  onSelected: (_) =>
                      setState(() => _subjectFiliereFilter = null),
                ),
                const SizedBox(width: 8),
                ..._studentRepo.availableFilieres.map((f) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: Text(f),
                        selected: _subjectFiliereFilter == f,
                        onSelected: (_) => setState(() =>
                            _subjectFiliereFilter =
                                _subjectFiliereFilter == f ? null : f),
                      ),
                    )),
              ],
            ),
          ),
        ),
        filtered.isEmpty
            ? SliverFillRemaining(
                hasScrollBody: false,
                child: _buildEmptyState(
                  icon: Icons.menu_book_outlined,
                  title: 'Aucune matière trouvée',
                  subtitle: 'Ajoutez une matière ou réinitialisez les filtres.',
                  subtitleColor: subtitleColor,
                  onReset: () {
                    setState(() {
                      _subjectSearchCtrl.clear();
                      _subjectFiliereFilter = null;
                    });
                  },
                ),
              )
            : SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 90),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final sub = filtered[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 9, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: AppTheme.primaryBlue
                                          .withOpacity(0.12),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      sub.code,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 12,
                                        color: isDark
                                            ? AppTheme.secondaryCyan
                                            : AppTheme.primaryBlue,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      sub.libelle,
                                      style: const TextStyle(
                                        fontSize: 15.5,
                                        fontWeight: FontWeight.bold,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (_session.canManageSubjectsAndRooms) ...[
                                    IconButton(
                                      icon: const Icon(Icons.edit_outlined,
                                          size: 20),
                                      tooltip: 'Modifier',
                                      onPressed: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) => SubjectFormScreen(
                                                subjectToEdit: sub),
                                          ),
                                        );
                                      },
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete_outline,
                                          size: 20, color: AppTheme.statusError),
                                      tooltip: 'Supprimer',
                                      onPressed: () => _confirmDelete(
                                        'Supprimer la matière ${sub.code} ?',
                                        () => _repo.deleteSubject(sub.id),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 8,
                                runSpacing: 4,
                                children: [
                                  _infoTag(Icons.timer_outlined,
                                      '${sub.volumeHoraire.toStringAsFixed(0)}h', AppTheme.statusActive),
                                  _infoTag(Icons.calculate_outlined,
                                      'Coeff. ${sub.coefficient}', AppTheme.accentIndigo),
                                  _infoTag(Icons.date_range_outlined,
                                      sub.semestre, AppTheme.secondaryCyan),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '${sub.filiere} • ${sub.niveau}',
                                style: TextStyle(
                                    fontSize: 12, color: subtitleColor),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                    childCount: filtered.length,
                  ),
                ),
              ),
      ],
    );
  }

  void _showSubjectSortSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Trier les matières par',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              _sortTile('Code (A → Z)', 'code_asc', ctx),
              _sortTile('Libellé (A → Z)', 'libelle_asc', ctx),
              _sortTile('Volume horaire décroissant', 'volume_desc', ctx),
              _sortTile('Coefficient décroissant', 'coeff_desc', ctx),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sortTile(String label, String key, BuildContext ctx) {
    final selected = _subjectSort == key;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label,
          style: TextStyle(
              fontWeight: selected ? FontWeight.bold : FontWeight.normal)),
      trailing: selected
          ? const Icon(Icons.check, color: AppTheme.secondaryCyan)
          : null,
      onTap: () {
        setState(() => _subjectSort = key);
        Navigator.pop(ctx);
      },
    );
  }

  // ===========================================================================
  // ONGLET 3 : COURS (Associer matière <-> classe <-> groupe <-> enseignant)
  // ===========================================================================
  Widget _buildCoursesTab(bool isDark, Color subtitleColor) {
    final baseFiltered = _repo.filterCourses(
      query: _courseSearchCtrl.text,
      classe: _courseClasseFilter,
    );
    final filtered = _session.isTeacherOnly
        ? baseFiltered
            .where((c) => _repo.teacherMatches(
                c.enseignantNom, _session.teacherName))
            .toList()
        : baseFiltered;

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
            child: TextField(
              controller: _courseSearchCtrl,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Rechercher cours, classe, enseignant...',
                prefixIcon: Icon(Icons.search, color: subtitleColor),
                suffixIcon: _courseSearchCtrl.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () {
                          _courseSearchCtrl.clear();
                          setState(() {});
                        },
                      )
                    : null,
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Row(
              children: [
                FilterChip(
                  label: const Text('Toutes classes'),
                  selected: _courseClasseFilter == null,
                  onSelected: (_) =>
                      setState(() => _courseClasseFilter = null),
                ),
                const SizedBox(width: 8),
                ..._repo.availableClasses.map((cl) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: Text(cl),
                        selected: _courseClasseFilter == cl,
                        onSelected: (_) => setState(() =>
                            _courseClasseFilter =
                                _courseClasseFilter == cl ? null : cl),
                      ),
                    )),
              ],
            ),
          ),
        ),
        filtered.isEmpty
            ? SliverFillRemaining(
                hasScrollBody: false,
                child: _buildEmptyState(
                  icon: Icons.hub_outlined,
                  title: 'Aucun cours associé',
                  subtitle:
                      'Associez une matière à une classe, un groupe et un enseignant.',
                  subtitleColor: subtitleColor,
                  onReset: () {
                    setState(() {
                      _courseSearchCtrl.clear();
                      _courseClasseFilter = null;
                    });
                  },
                ),
              )
            : SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 90),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final crs = filtered[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: AppTheme.secondaryCyan
                                          .withOpacity(0.14),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      crs.matiereCode,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 12,
                                        color: AppTheme.secondaryCyan,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      crs.matiereLibelle,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: crs.statut.color.withOpacity(0.14),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      crs.statut.label,
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                        color: crs.statut.color,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 4,
                                children: [
                                  _infoTag(Icons.class_outlined, crs.classe,
                                      AppTheme.primaryBlue),
                                  _infoTag(Icons.groups_outlined, crs.groupe,
                                      AppTheme.accentIndigo),
                                  _infoTag(
                                      Icons.timer_outlined,
                                      '${crs.volumeHorairePrevu.toStringAsFixed(0)}h • ${crs.semestre}',
                                      AppTheme.statusActive),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  Icon(Icons.person_outline,
                                      size: 15, color: subtitleColor),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      crs.enseignantNom,
                                      style: TextStyle(
                                          fontSize: 12.5,
                                          color: subtitleColor,
                                          fontWeight: FontWeight.w600),
                                    ),
                                  ),
                                ],
                              ),
                              if (_session.canManageCoursesAndSchedule) ...[
                                const Divider(height: 16),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    TextButton.icon(
                                      icon: const Icon(Icons.add_alarm_rounded,
                                          size: 17),
                                      label: const Text('Planifier'),
                                      onPressed: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) => SessionFormScreen(
                                                prefillCourse: crs),
                                          ),
                                        );
                                      },
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.edit_outlined,
                                          size: 20),
                                      onPressed: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) => CourseFormScreen(
                                                courseToEdit: crs),
                                          ),
                                        );
                                      },
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete_outline,
                                          size: 20, color: AppTheme.statusError),
                                      onPressed: () => _confirmDelete(
                                        'Supprimer le cours ${crs.matiereCode} (${crs.classe}) ?',
                                        () => _repo.deleteCourse(crs.id),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                    childCount: filtered.length,
                  ),
                ),
              ),
      ],
    );
  }

  // ===========================================================================
  // ONGLET 4 : SALLES (CRUD + Capacité + Disponibilité + Planning salle)
  // ===========================================================================
  Widget _buildRoomsTab(bool isDark, Color subtitleColor) {
    final filtered = _repo.filterRooms(
      query: _roomSearchCtrl.text,
      type: _roomTypeFilter,
    );

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
            child: SegmentedButton<RoomViewMode>(
              segments: const [
                ButtonSegment(
                  value: RoomViewMode.blueprint,
                  label: Text('Plan Architecture'),
                  icon: Icon(Icons.map_outlined, size: 16),
                ),
                ButtonSegment(
                  value: RoomViewMode.matrix,
                  label: Text('Dispos / Heure'),
                  icon: Icon(Icons.grid_on_rounded, size: 16),
                ),
                ButtonSegment(
                  value: RoomViewMode.list,
                  label: Text('Liste'),
                  icon: Icon(Icons.view_list_outlined, size: 16),
                ),
              ],
              selected: {_roomViewMode},
              onSelectionChanged: (val) =>
                  setState(() => _roomViewMode = val.first),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
            child: TextField(
              controller: _roomSearchCtrl,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Rechercher une salle, un code ou bâtiment...',
                prefixIcon: Icon(Icons.search, color: subtitleColor),
                suffixIcon: _roomSearchCtrl.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () {
                          _roomSearchCtrl.clear();
                          setState(() {});
                        },
                      )
                    : null,
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Row(
              children: [
                FilterChip(
                  label: const Text('Toutes'),
                  selected: _roomTypeFilter == null,
                  onSelected: (_) => setState(() => _roomTypeFilter = null),
                ),
                const SizedBox(width: 8),
                ...RoomType.values.map((t) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: Text(t.label),
                        selected: _roomTypeFilter == t,
                        onSelected: (_) => setState(() =>
                            _roomTypeFilter = _roomTypeFilter == t ? null : t),
                      ),
                    )),
              ],
            ),
          ),
        ),
        filtered.isEmpty
            ? SliverFillRemaining(
                hasScrollBody: false,
                child: _buildEmptyState(
                  icon: Icons.meeting_room_outlined,
                  title: 'Aucune salle trouvée',
                  subtitle: 'Ajoutez une salle ou modifiez vos filtres.',
                  subtitleColor: subtitleColor,
                  onReset: () {
                    setState(() {
                      _roomSearchCtrl.clear();
                      _roomTypeFilter = null;
                    });
                  },
                ),
              )
            : (_roomViewMode != RoomViewMode.list
                ? SliverToBoxAdapter(
                    child: RoomArchitectureView(
                      showHourlyMatrix: _roomViewMode == RoomViewMode.matrix,
                      rooms: filtered,
                    ),
                  )
                : SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 90),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final room = filtered[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(9),
                                    decoration: BoxDecoration(
                                      color: AppTheme.secondaryCyan
                                          .withOpacity(0.14),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(room.type.icon,
                                        color: AppTheme.secondaryCyan,
                                        size: 22),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          room.nom,
                                          style: const TextStyle(
                                              fontSize: 15.5,
                                              fontWeight: FontWeight.bold),
                                        ),
                                        Text(
                                          '${room.code} • ${room.batiment} • ${room.type.label}',
                                          style: TextStyle(
                                              fontSize: 12,
                                              color: subtitleColor),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: (room.disponible
                                              ? AppTheme.statusActive
                                              : AppTheme.statusSuspended)
                                          .withOpacity(0.15),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      room.disponible
                                          ? 'Disponible'
                                          : 'Indisponible',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: room.disponible
                                            ? AppTheme.statusActive
                                            : AppTheme.statusSuspended,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                children: [
                                  _infoTag(Icons.chair_alt_outlined,
                                      '${room.capacite} places', AppTheme.primaryBlue),
                                  ...room.equipements.map((eq) => _infoTag(
                                      Icons.check_circle_outline,
                                      eq,
                                      subtitleColor)),
                                ],
                              ),
                              if (_session.canManageCoursesAndSchedule ||
                                  _session.canManageSubjectsAndRooms) ...[
                                const Divider(height: 16),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    if (_session.canManageCoursesAndSchedule)
                                      TextButton.icon(
                                        icon: const Icon(
                                            Icons.calendar_view_week_outlined,
                                            size: 17),
                                        label: const Text('Voir planning'),
                                        onPressed: () {
                                          setState(() {
                                            _scope = PlanningScope.room;
                                            _selectedRoomId = room.id;
                                            _tabController.animateTo(0);
                                          });
                                        },
                                      ),
                                    if (_session.canManageSubjectsAndRooms) ...[
                                      IconButton(
                                        icon: const Icon(Icons.edit_outlined,
                                            size: 20),
                                        onPressed: () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) => RoomFormScreen(
                                                  roomToEdit: room),
                                            ),
                                          );
                                        },
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.delete_outline,
                                            size: 20,
                                            color: AppTheme.statusError),
                                        onPressed: () => _confirmDelete(
                                          'Supprimer la salle ${room.nom} ?',
                                          () => _repo.deleteRoom(room.id),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                    childCount: filtered.length,
                  ),
                ),
              )),
      ],
    );
  }

  // ===========================================================================
  // HELPERS UI
  // ===========================================================================
  Widget _infoTag(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color subtitleColor,
    required VoidCallback onReset,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 60, color: subtitleColor),
            const SizedBox(height: 14),
            Text(title,
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(subtitle,
                textAlign: TextAlign.center,
                style: TextStyle(color: subtitleColor, fontSize: 13)),
            const SizedBox(height: 14),
            OutlinedButton(
              onPressed: onReset,
              child: const Text('Réinitialiser les filtres'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(
      String message, Future<void> Function() action) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirmation'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            style:
                ElevatedButton.styleFrom(backgroundColor: AppTheme.statusError),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    try {
      await action();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Élément supprimé'),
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
}
