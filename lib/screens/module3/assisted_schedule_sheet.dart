import 'package:flutter/material.dart';
import '../../models/course_schedule_models.dart';
import '../../services/course_schedule_repository.dart';
import '../../theme/app_theme.dart';

class AssistedScheduleSheet extends StatefulWidget {
  final DateTime weekStart;

  const AssistedScheduleSheet({super.key, required this.weekStart});

  @override
  State<AssistedScheduleSheet> createState() => _AssistedScheduleSheetState();
}

class _AssistedScheduleSheetState extends State<AssistedScheduleSheet> {
  final CourseScheduleRepository _repo = CourseScheduleRepository();
  late Set<String> _selectedCourseIds;
  List<ScheduleSessionModel>? _previewSessions;
  List<String> _unplaced = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _selectedCourseIds = _repo.courses.map((c) => c.id).toSet();
  }

  Future<void> _runPreview() async {
    if (_selectedCourseIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Sélectionnez au moins un cours à planifier.')),
      );
      return;
    }
    setState(() => _isLoading = true);
    try {
      final res = await _repo.generateAssistedSchedule(
        startDate: widget.weekStart,
        endDate: widget.weekStart.add(const Duration(days: 4)),
        courseIds: _selectedCourseIds.toList(),
        dryRun: true,
      );
      setState(() {
        _previewSessions = List<ScheduleSessionModel>.from(res['sessions']);
        _unplaced = List<String>.from(res['unplacedCourses']);
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceAll('Exception: ', '')),
            backgroundColor: AppTheme.statusError,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _applyGenerated() async {
    setState(() => _isLoading = true);
    try {
      final res = await _repo.generateAssistedSchedule(
        startDate: widget.weekStart,
        endDate: widget.weekStart.add(const Duration(days: 4)),
        courseIds: _selectedCourseIds.toList(),
        dryRun: false,
      );
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                '${res['generatedCount']} séance(s) sans conflit ajoutée(s) au planning'),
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
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final courses = _repo.courses;
    final weekEnd = widget.weekStart.add(const Duration(days: 4));
    String fmt(DateTime d) =>
        '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}';

    return SafeArea(
      child: DraggableScrollableSheet(
        initialChildSize: 0.78,
        maxChildSize: 0.94,
        minChildSize: 0.5,
        expand: false,
        builder: (ctx, scrollCtrl) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.secondaryCyan.withOpacity(0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.auto_fix_high_rounded,
                        color: AppTheme.secondaryCyan),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Génération assistée de planning',
                          style: TextStyle(
                              fontSize: 17, fontWeight: FontWeight.w800),
                        ),
                        Text(
                          'Semaine du ${fmt(widget.weekStart)} au ${fmt(weekEnd)} (zéro conflit)',
                          style: const TextStyle(
                              fontSize: 12, color: Color(0xFF64748B)),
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
              const SizedBox(height: 12),
              Expanded(
                child: ListView(
                  controller: scrollCtrl,
                  children: [
                    const Text(
                      '1. Choisir les cours à placer selon les disponibilités :',
                      style:
                          TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                    ),
                    const SizedBox(height: 8),
                    ...courses.map((c) => CheckboxListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          value: _selectedCourseIds.contains(c.id),
                          title: Text('[${c.matiereCode}] ${c.matiereLibelle}',
                              style: const TextStyle(
                                  fontWeight: FontWeight.w600, fontSize: 13)),
                          subtitle: Text(
                              '${c.classe} (${c.groupe}) • ${c.enseignantNom}',
                              style: const TextStyle(fontSize: 11.5)),
                          onChanged: (checked) {
                            setState(() {
                              if (checked == true) {
                                _selectedCourseIds.add(c.id);
                              } else {
                                _selectedCourseIds.remove(c.id);
                              }
                              _previewSessions = null;
                            });
                          },
                        )),
                    if (_previewSessions != null) ...[
                      const Divider(height: 24),
                      Text(
                        '2. Proposition générée (${_previewSessions!.length} séance(s) sans conflit) :',
                        style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13.5,
                            color: AppTheme.statusActive),
                      ),
                      const SizedBox(height: 8),
                      if (_unplaced.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.all(10),
                          margin: const EdgeInsets.only(bottom: 8),
                          decoration: BoxDecoration(
                            color: AppTheme.statusSuspended.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            'Non placés faute de créneau libre : ${_unplaced.join(", ")}',
                            style: const TextStyle(
                                fontSize: 12, color: Color(0xFFB45309)),
                          ),
                        ),
                      ..._previewSessions!.map((s) => Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              dense: true,
                              leading: CircleAvatar(
                                radius: 16,
                                backgroundColor:
                                    s.typeSeance.color.withOpacity(0.15),
                                child: Text(s.typeSeance.label,
                                    style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: s.typeSeance.color)),
                              ),
                              title: Text(
                                  '${s.matiereCode} • ${s.classe} (${s.groupe})',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13)),
                              subtitle: Text(
                                '${fmt(s.date)} ${s.heureDebut}-${s.heureFin} • ${s.salleNom} • ${s.enseignantNom}',
                                style: const TextStyle(fontSize: 11.5),
                              ),
                            ),
                          )),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _isLoading ? null : _runPreview,
                      icon: const Icon(Icons.preview_outlined),
                      label: const Text('Prévisualiser'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: (_isLoading ||
                              _previewSessions == null ||
                              _previewSessions!.isEmpty)
                          ? null
                          : _applyGenerated,
                      icon: const Icon(Icons.check_circle_outline),
                      label: const Text('Appliquer'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
