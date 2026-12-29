import 'package:flutter/material.dart';
import '../models/teacher_model.dart';
import '../services/teacher_repository.dart';
import '../theme/app_theme.dart';
import 'teacher_avatar.dart';

/// Fonctionnalité Avancée 2 : Assistant d'Affectation Intelligente
/// Classe automatiquement les enseignants actifs selon la spécialité,
/// la disponibilité déclarée, l'absence de conflit et la charge restante.
class SmartAssignmentSheet extends StatefulWidget {
  final String? initialDepartement;
  final String? initialDay;
  final String? initialTimeSlot;

  const SmartAssignmentSheet({
    super.key,
    this.initialDepartement,
    this.initialDay,
    this.initialTimeSlot,
  });

  static Future<void> show(
    BuildContext context, {
    String? initialDepartement,
    String? initialDay,
    String? initialTimeSlot,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => SmartAssignmentSheet(
        initialDepartement: initialDepartement,
        initialDay: initialDay,
        initialTimeSlot: initialTimeSlot,
      ),
    );
  }

  @override
  State<SmartAssignmentSheet> createState() => _SmartAssignmentSheetState();
}

class _SmartAssignmentSheetState extends State<SmartAssignmentSheet> {
  final TeacherRepository _repo = TeacherRepository();

  final TextEditingController _subjectCodeCtrl =
      TextEditingController(text: 'GL410');
  final TextEditingController _subjectNameCtrl =
      TextEditingController(text: 'Architecture Logicielle');
  final TextEditingController _keywordCtrl =
      TextEditingController(text: 'Architecture');

  late String _selectedDept;
  late String _selectedClass;
  late String _selectedDay;
  late String _selectedSlot;
  late String _selectedRoom;
  CourseSessionType _sessionType = CourseSessionType.cm;
  double _weeklyHours = 3.0;

  @override
  void initState() {
    super.initState();
    _selectedDept = widget.initialDepartement ?? _repo.availableDepartements.first;
    _selectedClass = _repo.getClassesForDepartement(_selectedDept).first;
    _selectedDay = widget.initialDay ?? 'Mardi';
    _selectedSlot = widget.initialTimeSlot ?? '15:15-16:45';
    _selectedRoom = _repo.availableRooms.first;
  }

  @override
  void dispose() {
    _subjectCodeCtrl.dispose();
    _subjectNameCtrl.dispose();
    _keywordCtrl.dispose();
    super.dispose();
  }

  Future<void> _assignToTeacher(Teacher teacher) async {
    final subjectName = _subjectNameCtrl.text.trim().isEmpty
        ? 'Module à définir'
        : _subjectNameCtrl.text.trim();
    final subjectCode = _subjectCodeCtrl.text.trim().isEmpty
        ? 'UE-${DateTime.now().second}'
        : _subjectCodeCtrl.text.trim().toUpperCase();

    final assignment = TeacherCourseAssignment(
      id: 'asg_${DateTime.now().millisecondsSinceEpoch}',
      subjectCode: subjectCode,
      subjectName: subjectName,
      sessionType: _sessionType,
      filiere: _selectedDept,
      className: _selectedClass,
      day: _selectedDay,
      timeSlot: _selectedSlot,
      room: _selectedRoom,
      weeklyHours: _weeklyHours,
    );

    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    try {
      await _repo.addAssignment(teacher.id, assignment);
      nav.pop();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
              '$subjectName affecté à ${teacher.nomComplet} ($_selectedDay $_selectedSlot)'),
          backgroundColor: AppTheme.statusActive,
        ),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceAll('Exception: ', '')),
          backgroundColor: AppTheme.statusError,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppTheme.surfaceDark : Colors.white;
    final subtitleColor =
        isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final classes = _repo.getClassesForDepartement(_selectedDept);
    if (!classes.contains(_selectedClass)) {
      _selectedClass = classes.first;
    }

    final recommendations = _repo.recommendTeachers(
      departement: _selectedDept,
      keyword: _keywordCtrl.text,
      day: _selectedDay,
      timeSlot: _selectedSlot,
      weeklyHours: _weeklyHours,
      room: _selectedRoom,
    );

    final roomClash = _repo.findRoomConflict(
      day: _selectedDay,
      timeSlot: _selectedSlot,
      room: _selectedRoom,
    );

    return Container(
      decoration: BoxDecoration(
        color: surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.9,
        minChildSize: 0.55,
        maxChildSize: 0.96,
        builder: (context, scrollController) {
          return Column(
            children: [
              // Handle + Header
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
                child: Column(
                  children: [
                    Container(
                      width: 42,
                      height: 4,
                      decoration: BoxDecoration(
                        color: subtitleColor.withOpacity(0.4),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [
                                AppTheme.primaryBlue,
                                AppTheme.secondaryCyan,
                              ],
                            ),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.auto_fix_high_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Affectation Intelligente',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                'Matching auto : spécialité, disponibilités & charge',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: subtitleColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.all(16),
                  children: [
                    // Formulaire de besoin
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Paramètres du cours à affecter',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  flex: 1,
                                  child: TextField(
                                    controller: _subjectCodeCtrl,
                                    decoration: const InputDecoration(
                                      labelText: 'Code',
                                      isDense: true,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  flex: 2,
                                  child: TextField(
                                    controller: _subjectNameCtrl,
                                    onChanged: (v) {
                                      setState(() {
                                        _keywordCtrl.text = v;
                                      });
                                    },
                                    decoration: const InputDecoration(
                                      labelText: 'Intitulé de la matière',
                                      isDense: true,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            TextField(
                              controller: _keywordCtrl,
                              onChanged: (_) => setState(() {}),
                              decoration: const InputDecoration(
                                labelText: 'Compétence / mot-clé recherché',
                                hintText: 'Ex: Flutter, Machine Learning, Linux...',
                                prefixIcon: Icon(Icons.psychology_outlined, size: 20),
                                isDense: true,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: DropdownButtonFormField<String>(
                                    initialValue: _selectedDept,
                                    isExpanded: true,
                                    decoration: const InputDecoration(
                                      labelText: 'Département',
                                      isDense: true,
                                    ),
                                    items: _repo.availableDepartements
                                        .map((d) => DropdownMenuItem(
                                              value: d,
                                              child: Text(d,
                                                  overflow: TextOverflow.ellipsis),
                                            ))
                                        .toList(),
                                    onChanged: (val) {
                                      if (val != null) {
                                        setState(() {
                                          _selectedDept = val;
                                          _selectedClass = _repo
                                              .getClassesForDepartement(val)
                                              .first;
                                        });
                                      }
                                    },
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: DropdownButtonFormField<String>(
                                    key: ValueKey('cls_$_selectedDept'),
                                    initialValue: _selectedClass,
                                    isExpanded: true,
                                    decoration: const InputDecoration(
                                      labelText: 'Classe',
                                      isDense: true,
                                    ),
                                    items: classes
                                        .map((c) => DropdownMenuItem(
                                              value: c,
                                              child: Text(c),
                                            ))
                                        .toList(),
                                    onChanged: (val) {
                                      if (val != null) {
                                        setState(() => _selectedClass = val);
                                      }
                                    },
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: DropdownButtonFormField<String>(
                                    initialValue: _selectedDay,
                                    isExpanded: true,
                                    decoration: const InputDecoration(
                                      labelText: 'Jour',
                                      isDense: true,
                                    ),
                                    items: ScheduleConstants.days
                                        .map((d) => DropdownMenuItem(
                                              value: d,
                                              child: Text(d),
                                            ))
                                        .toList(),
                                    onChanged: (val) {
                                      if (val != null) {
                                        setState(() => _selectedDay = val);
                                      }
                                    },
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: DropdownButtonFormField<String>(
                                    initialValue: _selectedSlot,
                                    isExpanded: true,
                                    decoration: const InputDecoration(
                                      labelText: 'Créneau',
                                      isDense: true,
                                    ),
                                    items: ScheduleConstants.timeSlots
                                        .map((s) => DropdownMenuItem(
                                              value: s,
                                              child: Text(s),
                                            ))
                                        .toList(),
                                    onChanged: (val) {
                                      if (val != null) {
                                        setState(() => _selectedSlot = val);
                                      }
                                    },
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: DropdownButtonFormField<String>(
                                    initialValue: _selectedRoom,
                                    isExpanded: true,
                                    decoration: const InputDecoration(
                                      labelText: 'Salle',
                                      isDense: true,
                                    ),
                                    items: _repo.availableRooms
                                        .map((r) => DropdownMenuItem(
                                              value: r,
                                              child: Text(r),
                                            ))
                                        .toList(),
                                    onChanged: (val) {
                                      if (val != null) {
                                        setState(() => _selectedRoom = val);
                                      }
                                    },
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: DropdownButtonFormField<CourseSessionType>(
                                    initialValue: _sessionType,
                                    decoration: const InputDecoration(
                                      labelText: 'Type',
                                      isDense: true,
                                    ),
                                    items: CourseSessionType.values
                                        .map((t) => DropdownMenuItem(
                                              value: t,
                                              child: Text(t.label),
                                            ))
                                        .toList(),
                                    onChanged: (val) {
                                      if (val != null) {
                                        setState(() => _sessionType = val);
                                      }
                                    },
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: DropdownButtonFormField<double>(
                                    initialValue: _weeklyHours,
                                    decoration: const InputDecoration(
                                      labelText: 'Heures',
                                      isDense: true,
                                    ),
                                    items: const [1.5, 3.0, 4.5, 6.0]
                                        .map((h) => DropdownMenuItem(
                                              value: h,
                                              child: Text('${h}h'),
                                            ))
                                        .toList(),
                                    onChanged: (val) {
                                      if (val != null) {
                                        setState(() => _weeklyHours = val);
                                      }
                                    },
                                  ),
                                ),
                              ],
                            ),
                            if (roomClash != null) ...[
                              const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: AppTheme.statusError.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: AppTheme.statusError.withOpacity(0.4),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.meeting_room_outlined,
                                      size: 18,
                                      color: AppTheme.statusError,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'Salle $_selectedRoom déjà réservée pour ${roomClash.subjectName} (${roomClash.className}).',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: AppTheme.statusError,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Enseignants recommandés',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '${recommendations.length} analysé${recommendations.length > 1 ? 's' : ''}',
                          style: TextStyle(
                            fontSize: 12,
                            color: subtitleColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (recommendations.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(24),
                        child: Center(
                          child: Text(
                            'Aucun enseignant actif disponible pour l\'analyse.',
                            style: TextStyle(color: subtitleColor),
                          ),
                        ),
                      )
                    else
                      ...recommendations.asMap().entries.map((entry) {
                        final rank = entry.key + 1;
                        final match = entry.value;
                        return _buildRecommendationCard(
                          rank,
                          match,
                          isDark,
                          subtitleColor,
                        );
                      }),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildRecommendationCard(
    int rank,
    TeacherMatchResult match,
    bool isDark,
    Color subtitleColor,
  ) {
    final t = match.teacher;
    final scoreColor = match.hasHardConflict
        ? AppTheme.statusError
        : (match.score >= 75
            ? AppTheme.statusActive
            : (match.score >= 50
                ? AppTheme.secondaryCyan
                : AppTheme.statusSuspended));

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: rank == 1 && !match.hasHardConflict
              ? AppTheme.statusActive
              : (isDark ? AppTheme.cardBorderDark : AppTheme.cardBorder),
          width: rank == 1 && !match.hasHardConflict ? 1.8 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                TeacherAvatar(teacher: t, radius: 22, fontSize: 14),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          if (rank == 1 && !match.hasHardConflict)
                            Container(
                              margin: const EdgeInsets.only(right: 6),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 1.5),
                              decoration: BoxDecoration(
                                color: AppTheme.statusActive.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Text(
                                'TOP',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.statusActive,
                                ),
                              ),
                            ),
                          Flexible(
                            child: Text(
                              t.displayName,
                              style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.bold,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        '${t.departement} • ${t.assignedWeeklyHours.toStringAsFixed(1)}h / ${t.maxWeeklyHours.toStringAsFixed(1)}h',
                        style: TextStyle(fontSize: 12, color: subtitleColor),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: scoreColor.withOpacity(0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${match.score}%',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      color: scoreColor,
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
                ...match.reasons.map(
                  (r) => _miniTag(r, AppTheme.statusActive, Icons.check),
                ),
                ...match.warnings.map(
                  (w) => _miniTag(
                      w,
                      match.hasHardConflict
                          ? AppTheme.statusError
                          : AppTheme.statusSuspended,
                      Icons.warning_amber_rounded),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: match.hasHardConflict
                  ? OutlinedButton.icon(
                      icon: const Icon(Icons.warning_amber_rounded,
                          size: 16, color: AppTheme.statusError),
                      label: const Text(
                        'Affecter malgré le conflit',
                        style: TextStyle(color: AppTheme.statusError),
                      ),
                      onPressed: () => _assignToTeacher(t),
                    )
                  : ElevatedButton.icon(
                      icon: const Icon(Icons.add_task_rounded, size: 18),
                      label: const Text('Affecter ce cours'),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                      ),
                      onPressed: () => _assignToTeacher(t),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _miniTag(String text, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: color),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
