import 'package:flutter/material.dart';
import '../../services/course_schedule_repository.dart';
import '../../services/timetable_export_helper.dart';
import '../../services/user_session_controller.dart';
import '../../theme/app_theme.dart';

class TimetableExportSheet extends StatefulWidget {
  final DateTime weekStart;
  final bool initialIsTeacher;
  final String? initialTarget;

  const TimetableExportSheet({
    super.key,
    required this.weekStart,
    this.initialIsTeacher = false,
    this.initialTarget,
  });

  @override
  State<TimetableExportSheet> createState() => _TimetableExportSheetState();
}

class _TimetableExportSheetState extends State<TimetableExportSheet> {
  final CourseScheduleRepository _repo = CourseScheduleRepository();

  late bool _isTeacher;
  String? _selectedTarget; // null = Tous
  bool _onlyCurrentWeek = true;
  String _format = 'pdf';
  bool _isExporting = false;

  @override
  void initState() {
    super.initState();
    final session = UserSessionController();
    if (session.isTeacherOnly) {
      _isTeacher = true;
      _selectedTarget = session.teacherName;
    } else if (session.isStudentOnly) {
      _isTeacher = false;
      _selectedTarget = session.studentClass;
    } else {
      _isTeacher = widget.initialIsTeacher;
      _selectedTarget = widget.initialTarget;
    }
  }

  String _fmt(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}';

  Future<void> _download() async {
    setState(() => _isExporting = true);
    final weekEnd = widget.weekStart.add(const Duration(days: 7));
    try {
      final savedPath = await TimetableExportHelper.saveExportFile(
        isTeacher: _isTeacher,
        target: _selectedTarget,
        startDate: _onlyCurrentWeek ? widget.weekStart : null,
        endDate: _onlyCurrentWeek ? weekEnd : null,
        format: _format,
      );
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              savedPath != null
                  ? 'Emploi du temps téléchargé (${_format.toUpperCase()})'
                  : 'Export ${_format.toUpperCase()} prêt',
            ),
            backgroundColor: AppTheme.statusActive,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur export : ${e.toString().replaceAll('Exception: ', '')}'),
            backgroundColor: AppTheme.statusError,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _repo,
      builder: (context, _) {
        final targets =
            _isTeacher ? _repo.availableTeachers : _repo.availableClasses;
        final weekEnd = widget.weekStart.add(const Duration(days: 7));

    if (!UserSessionController().isStudentOnly &&
        !UserSessionController().isTeacherOnly &&
        _selectedTarget != null &&
        !targets.contains(_selectedTarget)) {
      _selectedTarget = null;
    }

    final matching = _repo.getSessionsForExport(
      isTeacher: _isTeacher,
      target: _selectedTarget,
      startDate: _onlyCurrentWeek ? widget.weekStart : null,
      endDate: _onlyCurrentWeek ? weekEnd : null,
    );
    final totalHours =
        matching.fold<double>(0.0, (acc, s) => acc + s.durationHours);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryBlue.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.download_rounded,
                        color: AppTheme.primaryBlue),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Télécharger un emploi du temps',
                          style: TextStyle(
                              fontSize: 17, fontWeight: FontWeight.w800),
                        ),
                        Text(
                          'Export officiel des emplois Enseignants & Classes',
                          style:
                              TextStyle(fontSize: 12, color: Color(0xFF64748B)),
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
              const SizedBox(height: 16),
              if (!UserSessionController().isTeacherOnly &&
                  !UserSessionController().isStudentOnly) ...[
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(
                        value: false,
                        label: Text('Par Classe'),
                        icon: Icon(Icons.class_outlined, size: 17),
                      ),
                      ButtonSegment(
                        value: true,
                        label: Text('Par Enseignant'),
                        icon: Icon(Icons.badge_outlined, size: 17),
                      ),
                    ],
                    selected: {_isTeacher},
                    onSelectionChanged: (val) {
                      setState(() {
                        _isTeacher = val.first;
                        _selectedTarget = null;
                      });
                    },
                  ),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String?>(
                  initialValue: _selectedTarget,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: _isTeacher
                        ? 'Choisir un enseignant'
                        : 'Choisir une classe',
                    prefixIcon: Icon(_isTeacher
                        ? Icons.person_outline
                        : Icons.class_outlined),
                  ),
                  items: [
                    DropdownMenuItem<String?>(
                      value: null,
                      child: Text(_isTeacher
                          ? 'Tous les enseignants'
                          : 'Toutes les classes'),
                    ),
                    ...targets.map((t) => DropdownMenuItem<String?>(
                          value: t,
                          child: Text(t, overflow: TextOverflow.ellipsis),
                        )),
                  ],
                  onChanged: (val) => setState(() => _selectedTarget = val),
                ),
              ] else ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryBlue.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _isTeacher
                        ? 'Enseignant connecté : $_selectedTarget'
                        : 'Classe de l\'étudiant connecté : $_selectedTarget',
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              const Text(
                'Période & Format',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    label: Text(
                        'Semaine (${_fmt(widget.weekStart)} - ${_fmt(weekEnd)})'),
                    selected: _onlyCurrentWeek,
                    onSelected: (_) => setState(() => _onlyCurrentWeek = true),
                  ),
                  ChoiceChip(
                    label: const Text('Tout le planning'),
                    selected: !_onlyCurrentWeek,
                    onSelected: (_) => setState(() => _onlyCurrentWeek = false),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    avatar: const Icon(Icons.picture_as_pdf_outlined, size: 16),
                    label: const Text('Format PDF'),
                    selected: _format == 'pdf',
                    onSelected: (_) => setState(() => _format = 'pdf'),
                  ),
                  ChoiceChip(
                    avatar: const Icon(Icons.table_chart_outlined, size: 16),
                    label: const Text('Format CSV (Excel)'),
                    selected: _format == 'csv',
                    onSelected: (_) => setState(() => _format = 'csv'),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.secondaryCyan.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: AppTheme.secondaryCyan.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline,
                        size: 18, color: AppTheme.secondaryCyan),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${matching.length} séance(s) incluse(s) • ${totalHours.toStringAsFixed(1)}h au total',
                        style: const TextStyle(
                            fontSize: 12.5, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _isExporting ? null : _download,
                  icon: _isExporting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.download_rounded),
                  label: Text(_isExporting
                      ? 'Génération en cours...'
                      : 'Télécharger l\'emploi (${_format.toUpperCase()})'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
      },
    );
  }
}
