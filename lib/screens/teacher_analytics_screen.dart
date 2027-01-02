import 'package:flutter/material.dart';
import '../models/teacher_model.dart';
import '../services/teacher_repository.dart';
import '../services/user_session_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/smart_assignment_sheet.dart';
import '../widgets/stat_card.dart';
import '../widgets/teacher_avatar.dart';
import '../widgets/teacher_badges.dart';
import 'teacher_detail_screen.dart';

/// Fonctionnalité Avancée 1 : Radar des Conflits & Équilibre des Charges
class TeacherAnalyticsScreen extends StatefulWidget {
  const TeacherAnalyticsScreen({super.key});

  @override
  State<TeacherAnalyticsScreen> createState() => _TeacherAnalyticsScreenState();
}

class _TeacherAnalyticsScreenState extends State<TeacherAnalyticsScreen> {
  final TeacherRepository _repo = TeacherRepository();
  final UserSessionController _session = UserSessionController();
  TeacherConflictType? _selectedTypeFilter;
  bool _isResolving = false;
  List<String> _resolutionLog = [];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final subtitleColor =
        isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    return AnimatedBuilder(
      animation: _repo,
      builder: (context, _) {
        final rawConflicts = _repo.detectAllConflicts();
        final allConflicts = _session.isTeacherOnly
            ? rawConflicts
                .where((c) => c.teacherName
                    .toLowerCase()
                    .contains(_session.teacherName.toLowerCase()))
                .toList()
            : rawConflicts;
        final filteredConflicts = _selectedTypeFilter == null
            ? allConflicts
            : allConflicts
                .where((c) => c.type == _selectedTypeFilter)
                .toList();
        final deptStats = _repo.getDepartmentWorkloadStats();
        final visibleTeachers = _session.isTeacherOnly
            ? _repo.activeDirectoryTeachers
                .where((t) =>
                    t.nomComplet.toLowerCase() ==
                        _session.teacherName.toLowerCase() ||
                    t.displayName.toLowerCase() ==
                        _session.teacherName.toLowerCase())
                .toList()
            : _repo.activeDirectoryTeachers;
        final sortedTeachers = List<Teacher>.from(visibleTeachers)
          ..sort((a, b) => b.workloadRatio.compareTo(a.workloadRatio));

        final occupancyPercent = (_repo.averageOccupancyRate * 100).round();

        return Scaffold(
          appBar: AppBar(
            title: Text(_session.isTeacherOnly
                ? 'Mes Conflits & Charges'
                : 'Radar Conflits & Charges'),
            actions: [
              if (!_session.isTeacherOnly)
                IconButton(
                  icon: const Icon(Icons.auto_fix_high_rounded),
                  tooltip: 'Affectation Intelligente',
                  onPressed: () => SmartAssignmentSheet.show(context),
                ),
            ],
          ),
          floatingActionButton: _session.isTeacherOnly
              ? null
              : FloatingActionButton.extended(
                  backgroundColor: AppTheme.accentIndigo,
                  icon: const Icon(Icons.auto_fix_high_rounded,
                      color: Colors.white),
                  label: const Text(
                    'Affectation IA',
                    style: TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w600),
                  ),
                  onPressed: () => SmartAssignmentSheet.show(context),
                ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
            children: [
              // 1. KPIs Globaux
              Row(
                children: [
                  Expanded(
                    child: StatCard(
                      title: 'Conflits actifs',
                      value: '${allConflicts.length}',
                      icon: Icons.warning_amber_rounded,
                      color: allConflicts.isEmpty
                          ? AppTheme.statusActive
                          : AppTheme.statusError,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: StatCard(
                      title: 'Taux occupation',
                      value: '$occupancyPercent%',
                      icon: Icons.donut_large_rounded,
                      color: occupancyPercent > 95
                          ? AppTheme.statusError
                          : AppTheme.secondaryCyan,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: StatCard(
                      title: 'Heures assurées',
                      value: '${_repo.totalAssignedHours.toStringAsFixed(1)}h',
                      icon: Icons.schedule_rounded,
                      color: AppTheme.primaryBlue,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: StatCard(
                      title: 'Heures sup.',
                      value: '${_repo.totalOvertimeHours.toStringAsFixed(1)}h',
                      icon: Icons.trending_up_rounded,
                      color: _repo.totalOvertimeHours > 0
                          ? AppTheme.statusSuspended
                          : AppTheme.statusActive,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // 2. Radar des conflits détectés
              Wrap(
                spacing: 10,
                runSpacing: 8,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.radar_rounded,
                          size: 20, color: AppTheme.statusError),
                      SizedBox(width: 8),
                      Text(
                        'Conflits détectés automatiquement',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                  if (allConflicts.isNotEmpty && !_session.isTeacherOnly)
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.statusActive,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                      ),
                      onPressed: _isResolving
                          ? null
                          : () async {
                              setState(() => _isResolving = true);
                              try {
                                final res = await _repo.autoResolveConflicts();
                                final details =
                                    List<String>.from(res['details'] ?? []);
                                if (!mounted) return;
                                setState(() {
                                  _isResolving = false;
                                  _resolutionLog = details;
                                });
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                        '${res['resolvedCount']} conflit(s) résolu(s) automatiquement.'),
                                    backgroundColor: AppTheme.statusActive,
                                  ),
                                );
                              } catch (e) {
                                if (mounted) {
                                  setState(() => _isResolving = false);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Erreur : $e'),
                                      backgroundColor: AppTheme.statusError,
                                    ),
                                  );
                                }
                              }
                            },
                      icon: _isResolving
                          ? const SizedBox(
                              width: 15,
                              height: 15,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.auto_fix_high_rounded, size: 17),
                      label: Text(
                        _isResolving
                            ? 'Résolution...'
                            : 'Résoudre automatiquement',
                        style: const TextStyle(fontSize: 12.5),
                      ),
                    ),
                ],
              ),
              if (_resolutionLog.isNotEmpty) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.statusActive.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: AppTheme.statusActive.withValues(alpha: 0.35)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${_resolutionLog.length} conflit(s) résolu(s) :',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                          color: AppTheme.statusActive,
                        ),
                      ),
                      const SizedBox(height: 4),
                      ..._resolutionLog.map(
                        (line) => Padding(
                          padding: const EdgeInsets.only(bottom: 2),
                          child: Text('• $line',
                              style: const TextStyle(fontSize: 12)),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    FilterChip(
                      label: Text('Tous (${allConflicts.length})'),
                      selected: _selectedTypeFilter == null,
                      onSelected: (_) =>
                          setState(() => _selectedTypeFilter = null),
                    ),
                    const SizedBox(width: 8),
                    ...TeacherConflictType.values.map((type) {
                      final count =
                          allConflicts.where((c) => c.type == type).length;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          label: Text('${type.label} ($count)'),
                          selected: _selectedTypeFilter == type,
                          onSelected: (_) => setState(() =>
                              _selectedTypeFilter =
                                  _selectedTypeFilter == type ? null : type),
                        ),
                      );
                    }),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              if (filteredConflicts.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppTheme.statusActive.withOpacity(0.14),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.verified_rounded,
                            color: AppTheme.statusActive,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Aucun conflit sur cette catégorie',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                              Text(
                                'Les emplois du temps, salles et charges sont cohérents.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: subtitleColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                ...filteredConflicts.map(
                  (c) => _buildConflictCard(c, subtitleColor),
                ),

              const SizedBox(height: 24),

              // 3. Répartition des charges par département
              Row(
                children: [
                  Icon(Icons.apartment_rounded,
                      size: 20, color: Theme.of(context).colorScheme.primary),
                  const SizedBox(width: 8),
                  const Text(
                    'Charge par département',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: deptStats.map((stat) {
                      final color = stat.ratio > 1.0
                          ? AppTheme.statusError
                          : (stat.ratio >= 0.8
                              ? AppTheme.statusSuspended
                              : AppTheme.secondaryCyan);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    stat.departement,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                Text(
                                  '${stat.assignedHours.toStringAsFixed(1)}h / ${stat.maxHours.toStringAsFixed(1)}h',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: color,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(5),
                              child: LinearProgressIndicator(
                                value: stat.ratio.clamp(0.0, 1.0),
                                minHeight: 8,
                                color: color,
                                backgroundColor: color.withOpacity(0.15),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${stat.teacherCount} enseignant${stat.teacherCount > 1 ? 's' : ''} • ${(stat.ratio * 100).round()}% occupé${stat.conflictCount > 0 ? ' • ${stat.conflictCount} conflit${stat.conflictCount > 1 ? 's' : ''}' : ''}',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: subtitleColor,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // 4. Palmarès d'équilibre individuel
              Row(
                children: [
                  Icon(Icons.bar_chart_rounded,
                      size: 20, color: Theme.of(context).colorScheme.primary),
                  const SizedBox(width: 8),
                  const Text(
                    'Équilibre individuel des enseignants',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ...sortedTeachers.map((t) {
                final color = t.isOverloaded
                    ? AppTheme.statusError
                    : (t.isNearCapacity
                        ? AppTheme.statusSuspended
                        : AppTheme.statusActive);
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => TeacherDetailScreen(
                            teacherId: t.id,
                            initialTabIndex: 1,
                          ),
                        ),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          TeacherAvatar(teacher: t, radius: 20, fontSize: 13),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        t.displayName,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13.5,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    Text(
                                      '${t.assignedWeeklyHours.toStringAsFixed(1)}h / ${t.maxWeeklyHours.toStringAsFixed(1)}h',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        color: color,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(4),
                                  child: LinearProgressIndicator(
                                    value: t.workloadRatio.clamp(0.0, 1.0),
                                    minHeight: 6,
                                    color: color,
                                    backgroundColor: color.withOpacity(0.14),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      '${t.workloadLabel} • ${t.assignments.length} séance${t.assignments.length > 1 ? 's' : ''}',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: subtitleColor,
                                      ),
                                    ),
                                    if (t.overtimeHours > 0)
                                      Text(
                                        '+${t.overtimeHours.toStringAsFixed(1)}h sup.',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: AppTheme.statusError,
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
              }),
            ],
          ),
        );
      },
    );
  }

  Widget _buildConflictCard(TeacherConflict conflict, Color subtitleColor) {
    final isCritical = conflict.severity == ConflictSeverity.critique;
    final accent = isCritical ? AppTheme.statusError : AppTheme.statusSuspended;

    IconData icon;
    int targetTab = 1;
    switch (conflict.type) {
      case TeacherConflictType.chevauchementHoraire:
        icon = Icons.event_busy_rounded;
        targetTab = 1;
        break;
      case TeacherConflictType.indisponibilite:
        icon = Icons.block_rounded;
        targetTab = 2;
        break;
      case TeacherConflictType.surchargeHoraire:
        icon = Icons.speed_rounded;
        targetTab = 1;
        break;
      case TeacherConflictType.conflitSalle:
        icon = Icons.meeting_room_outlined;
        targetTab = 1;
        break;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: accent.withOpacity(0.35), width: 1.2),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => TeacherDetailScreen(
                teacherId: conflict.teacherId,
                initialTabIndex: targetTab,
              ),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: accent.withOpacity(0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: accent, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            conflict.type.label,
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13.5,
                              color: accent,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 6),
                        ConflictSeverityBadge(severity: conflict.severity),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      conflict.teacherName,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      conflict.message,
                      style: TextStyle(fontSize: 12, color: subtitleColor),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              Icon(Icons.chevron_right_rounded, color: subtitleColor),
            ],
          ),
        ),
      ),
    );
  }
}
