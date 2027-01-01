import 'package:flutter/material.dart';
import '../models/teacher_model.dart';
import '../services/teacher_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/saas_ui.dart';
import '../widgets/smart_assignment_sheet.dart';
import '../widgets/teacher_avatar.dart';
import '../widgets/teacher_badges.dart';
import 'teacher_analytics_screen.dart';
import 'teacher_detail_screen.dart';
import 'teacher_form_screen.dart';

class TeacherListScreen extends StatefulWidget {
  const TeacherListScreen({super.key});

  @override
  State<TeacherListScreen> createState() => _TeacherListScreenState();
}

class _TeacherListScreenState extends State<TeacherListScreen> {
  final TeacherRepository _repo = TeacherRepository();
  final ThemeController _themeController = ThemeController();
  final TextEditingController _searchController = TextEditingController();

  TeacherStatus? _selectedStatusFilter;
  TeacherContractType? _selectedContractFilter;
  String? _selectedDepartementFilter;
  bool _onlyOverloaded = false;
  bool _showArchived = false;
  String _currentSort = 'name_asc';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showSortDialog() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Trier les enseignants par',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              _buildSortOption('Nom (A à Z)', 'name_asc'),
              _buildSortOption('Nom (Z à A)', 'name_desc'),
              _buildSortOption('Charge horaire (décroissante)', 'workload_desc'),
              _buildSortOption('Charge horaire (croissante)', 'workload_asc'),
              _buildSortOption('Matricule', 'matricule'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSortOption(String label, String sortKey) {
    final isSelected = _currentSort == sortKey;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(
        label,
        style: TextStyle(
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          color: isSelected ? Theme.of(context).colorScheme.primary : null,
        ),
      ),
      trailing: isSelected
          ? Icon(Icons.check, color: Theme.of(context).colorScheme.primary)
          : null,
      onTap: () {
        setState(() => _currentSort = sortKey);
        Navigator.pop(context);
      },
    );
  }

  void _showDepartementFilterDialog() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Filtrer par département',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Tous les départements'),
                trailing: _selectedDepartementFilter == null
                    ? Icon(Icons.check,
                        color: Theme.of(context).colorScheme.primary)
                    : null,
                onTap: () {
                  setState(() => _selectedDepartementFilter = null);
                  Navigator.pop(ctx);
                },
              ),
              ..._repo.availableDepartements.map((dept) {
                final isSelected = _selectedDepartementFilter == dept;
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(dept),
                  trailing: isSelected
                      ? Icon(Icons.check,
                          color: Theme.of(context).colorScheme.primary)
                      : null,
                  onTap: () {
                    setState(() => _selectedDepartementFilter = dept);
                    Navigator.pop(ctx);
                  },
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final subtitleColor =
        isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    return AnimatedBuilder(
      animation: _repo,
      builder: (context, _) {
        final filteredTeachers = _repo.filterTeachers(
          query: _searchController.text,
          statusFilter: _selectedStatusFilter,
          contractFilter: _selectedContractFilter,
          departementFilter: _selectedDepartementFilter,
          onlyOverloaded: _onlyOverloaded,
          showArchived: _showArchived,
          sortBy: _currentSort,
        );
        final allConflicts = _repo.detectAllConflicts();

        return LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final isWide = width >= 760;
            final crossAxisCount = width >= 1140 ? 3 : (width >= 680 ? 2 : 1);

            return Scaffold(
              floatingActionButton: isWide
                  ? null
                  : FloatingActionButton.extended(
                      backgroundColor: AppTheme.primaryBlue,
                      icon: const Icon(Icons.person_add, color: Colors.white),
                      label: const Text(
                        'Nouvel enseignant',
                        style: TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w600),
                      ),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const TeacherFormScreen()),
                        );
                      },
                    ),
              body: RefreshIndicator(
                onRefresh: () async {
                  await _repo.syncWithBackend(includeArchived: _showArchived);
                  if (mounted) setState(() {});
                },
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1400),
                    child: CustomScrollView(
                      slivers: [
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(
                                isWide ? 24 : 16, 16, isWide ? 24 : 16, 10),
                            child: HeroBanner(
                              badge: _showArchived
                                  ? 'ARCHIVES CORPS PROFESSORAL'
                                  : 'CORPS ENSEIGNANT & CHARGES',
                              title: _showArchived
                                  ? 'Archives Enseignants'
                                  : 'Gestion des Enseignants',
                              subtitle:
                                  'Suivi des enseignants, volumes horaires, disponibilités et détection de surcharges',
                              icon: Icons.badge_rounded,
                              actions: [
                                if (isWide)
                                  ElevatedButton.icon(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.white,
                                      foregroundColor: AppTheme.primaryBlue,
                                    ),
                                    onPressed: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                            builder: (_) =>
                                                const TeacherFormScreen()),
                                      );
                                    },
                                    icon:
                                        const Icon(Icons.person_add, size: 18),
                                    label: const Text('Nouvel enseignant'),
                                  ),
                              ],
                              metrics: [
                                HeroMetricPill(
                                  label: 'Total enseignants',
                                  value: '${_repo.totalCount}',
                                  icon: Icons.badge_outlined,
                                  accentColor: const Color(0xFF38BDF8),
                                  onTap: () => setState(() {
                                    _selectedStatusFilter = null;
                                    _onlyOverloaded = false;
                                  }),
                                ),
                                HeroMetricPill(
                                  label: 'Actifs',
                                  value: '${_repo.activeCount}',
                                  icon: Icons.check_circle_outline,
                                  accentColor: AppTheme.statusActive,
                                  onTap: () => setState(() {
                                    _selectedStatusFilter = TeacherStatus.actif;
                                    _onlyOverloaded = false;
                                  }),
                                ),
                                HeroMetricPill(
                                  label: 'Surchargés',
                                  value: '${_repo.overloadedCount}',
                                  icon: Icons.warning_amber_rounded,
                                  accentColor: _repo.overloadedCount > 0
                                      ? AppTheme.statusError
                                      : const Color(0xFFA78BFA),
                                  onTap: () => setState(() {
                                    _selectedStatusFilter = null;
                                    _onlyOverloaded = !_onlyOverloaded;
                                  }),
                                ),
                              ],
                            ),
                          ),
                        ),
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(
                                isWide ? 24 : 16, 4, isWide ? 24 : 16, 8),
                            child: Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    OutlinedButton.icon(
                                      onPressed: () => setState(
                                          () => _showArchived = !_showArchived),
                                      icon: Icon(
                                        _showArchived
                                            ? Icons.inventory_2
                                            : Icons.inventory_2_outlined,
                                        size: 17,
                                        color: _showArchived
                                            ? AppTheme.statusSuspended
                                            : null,
                                      ),
                                      label: Text(_showArchived
                                          ? 'Fiches actives'
                                          : 'Archives'),
                                    ),
                                    OutlinedButton.icon(
                                      onPressed: _showSortDialog,
                                      icon: const Icon(Icons.sort_rounded,
                                          size: 17),
                                      label: const Text('Trier'),
                                    ),
                                    OutlinedButton.icon(
                                      onPressed: _showDepartementFilterDialog,
                                      icon: Icon(
                                        Icons.filter_alt_outlined,
                                        size: 17,
                                        color:
                                            _selectedDepartementFilter != null
                                                ? Theme.of(context)
                                                    .colorScheme
                                                    .primary
                                                : null,
                                      ),
                                      label: Text(_selectedDepartementFilter ??
                                          'Département'),
                                    ),
                                  ],
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? AppTheme.cardDark
                                        : Colors.white,
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: isDark
                                          ? AppTheme.cardBorderDark
                                          : AppTheme.cardBorder,
                                    ),
                                  ),
                                  child: Text(
                                    '${filteredTeachers.length} enseignant${filteredTeachers.length > 1 ? 's' : ''}',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: subtitleColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                // 2. Barre d'actions avancées (Radar Conflits + Affectation Intelligente)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: _buildAdvancedActionCard(
                            icon: Icons.radar_rounded,
                            title: 'Radar Conflits',
                            subtitle: allConflicts.isEmpty
                                ? 'Aucun conflit'
                                : '${allConflicts.length} alerte${allConflicts.length > 1 ? 's' : ''} active${allConflicts.length > 1 ? 's' : ''}',
                            color: allConflicts.isEmpty
                                ? AppTheme.statusActive
                                : AppTheme.statusError,
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      const TeacherAnalyticsScreen(),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _buildAdvancedActionCard(
                            icon: Icons.auto_fix_high_rounded,
                            title: 'Affectation IA',
                            subtitle: 'Matcher idéal',
                            color: AppTheme.accentIndigo,
                            onTap: () => SmartAssignmentSheet.show(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // 3. Barre de recherche & filtres rapides
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                        isWide ? 24 : 16, 10, isWide ? 24 : 16, 4),
                    child: isWide
                        ? Row(
                            children: [
                              Expanded(
                                flex: 2,
                                child: TextField(
                                  controller: _searchController,
                                  onChanged: (_) => setState(() {}),
                                  decoration: InputDecoration(
                                    isDense: true,
                                    hintText:
                                        'Rechercher par nom, matricule, spécialité...',
                                    prefixIcon: Icon(Icons.search,
                                        color: subtitleColor),
                                    suffixIcon:
                                        _searchController.text.isNotEmpty
                                            ? IconButton(
                                                icon: const Icon(Icons.clear,
                                                    size: 18),
                                                onPressed: () {
                                                  _searchController.clear();
                                                  setState(() {});
                                                },
                                              )
                                            : null,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                flex: 3,
                                child: SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  child: Row(
                                    children: _buildTeacherFilterChips(),
                                  ),
                                ),
                              ),
                            ],
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              TextField(
                                controller: _searchController,
                                onChanged: (_) => setState(() {}),
                                decoration: InputDecoration(
                                  hintText:
                                      'Rechercher par nom, matricule, spécialité, matière...',
                                  prefixIcon:
                                      Icon(Icons.search, color: subtitleColor),
                                  suffixIcon: _searchController.text.isNotEmpty
                                      ? IconButton(
                                          icon:
                                              const Icon(Icons.clear, size: 20),
                                          onPressed: () {
                                            _searchController.clear();
                                            setState(() {});
                                          },
                                        )
                                      : null,
                                ),
                              ),
                              const SizedBox(height: 8),
                              SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  children: _buildTeacherFilterChips(),
                                ),
                              ),
                            ],
                          ),
                  ),
                ),

                // 5. Compteur résultats
                SliverToBoxAdapter(
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                    child: Text(
                      '${filteredTeachers.length} enseignant${filteredTeachers.length > 1 ? 's' : ''} trouvé${filteredTeachers.length > 1 ? 's' : ''}',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: subtitleColor,
                      ),
                    ),
                  ),
                ),

                // 6. Liste des cartes enseignants ou état vide
                filteredTeachers.isEmpty
                    ? SliverFillRemaining(
                        hasScrollBody: false,
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.search_off_rounded,
                                  size: 64, color: subtitleColor),
                              const SizedBox(height: 16),
                              const Text(
                                'Aucun enseignant trouvé',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Modifiez vos filtres ou ajoutez un nouvel enseignant.',
                                style: TextStyle(
                                    color: subtitleColor, fontSize: 13),
                              ),
                              const SizedBox(height: 16),
                              OutlinedButton(
                                onPressed: () {
                                  setState(() {
                                    _searchController.clear();
                                    _selectedStatusFilter = null;
                                    _selectedContractFilter = null;
                                    _selectedDepartementFilter = null;
                                    _onlyOverloaded = false;
                                    _showArchived = false;
                                  });
                                },
                                child: const Text('Réinitialiser les filtres'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : SliverPadding(
                        padding: EdgeInsets.fromLTRB(
                            isWide ? 24 : 16,
                            6,
                            isWide ? 24 : 16,
                            isWide ? 32 : 86),
                        sliver: crossAxisCount == 1
                            ? SliverList(
                                delegate: SliverChildBuilderDelegate(
                                  (context, index) {
                                    final teacher = filteredTeachers[index];
                                    final teacherConflictCount = allConflicts
                                        .where((c) => c.teacherId == teacher.id)
                                        .length;
                                    return _buildTeacherCard(
                                      teacher,
                                      teacherConflictCount,
                                      isDark,
                                      subtitleColor,
                                    );
                                  },
                                  childCount: filteredTeachers.length,
                                ),
                              )
                            : SliverGrid(
                                gridDelegate:
                                    SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: crossAxisCount,
                                  crossAxisSpacing: 14,
                                  mainAxisSpacing: 14,
                                  mainAxisExtent: 304,
                                ),
                                delegate: SliverChildBuilderDelegate(
                                  (context, index) {
                                    final teacher = filteredTeachers[index];
                                    final teacherConflictCount = allConflicts
                                        .where((c) => c.teacherId == teacher.id)
                                        .length;
                                    return _buildTeacherCard(
                                      teacher,
                                      teacherConflictCount,
                                      isDark,
                                      subtitleColor,
                                      inGrid: true,
                                    );
                                  },
                                  childCount: filteredTeachers.length,
                                ),
                              ),
                      ),
              ],
            ),
          ),
        ),
        ),
        );
          },
        );
      },
    );
  }

  List<Widget> _buildTeacherFilterChips() {
    return [
      FilterChip(
        label: const Text('Tous'),
        selected: _selectedStatusFilter == null &&
            _selectedContractFilter == null &&
            !_onlyOverloaded,
        onSelected: (_) => setState(() {
          _selectedStatusFilter = null;
          _selectedContractFilter = null;
          _onlyOverloaded = false;
        }),
      ),
      const SizedBox(width: 8),
      FilterChip(
        label: const Text('Actifs'),
        selected: _selectedStatusFilter == TeacherStatus.actif,
        onSelected: (_) => setState(() => _selectedStatusFilter =
            _selectedStatusFilter == TeacherStatus.actif
                ? null
                : TeacherStatus.actif),
        selectedColor: AppTheme.statusActive.withValues(alpha: 0.18),
        checkmarkColor: AppTheme.statusActive,
      ),
      const SizedBox(width: 8),
      FilterChip(
        label: const Text('En congé'),
        selected: _selectedStatusFilter == TeacherStatus.en_conge,
        onSelected: (_) => setState(() => _selectedStatusFilter =
            _selectedStatusFilter == TeacherStatus.en_conge
                ? null
                : TeacherStatus.en_conge),
        selectedColor: AppTheme.statusSuspended.withValues(alpha: 0.18),
        checkmarkColor: AppTheme.statusSuspended,
      ),
      const SizedBox(width: 8),
      FilterChip(
        label: const Text('Permanents'),
        selected: _selectedContractFilter == TeacherContractType.permanent,
        onSelected: (_) => setState(() => _selectedContractFilter =
            _selectedContractFilter == TeacherContractType.permanent
                ? null
                : TeacherContractType.permanent),
        selectedColor: AppTheme.secondaryCyan.withValues(alpha: 0.18),
        checkmarkColor: AppTheme.secondaryCyan,
      ),
      const SizedBox(width: 8),
      FilterChip(
        label: const Text('Vacataires'),
        selected: _selectedContractFilter == TeacherContractType.vacataire,
        onSelected: (_) => setState(() => _selectedContractFilter =
            _selectedContractFilter == TeacherContractType.vacataire
                ? null
                : TeacherContractType.vacataire),
        selectedColor: AppTheme.accentIndigo.withValues(alpha: 0.18),
        checkmarkColor: AppTheme.accentIndigo,
      ),
      const SizedBox(width: 8),
      FilterChip(
        label: const Text('Surchargés'),
        selected: _onlyOverloaded,
        onSelected: (_) => setState(() => _onlyOverloaded = !_onlyOverloaded),
        selectedColor: AppTheme.statusError.withValues(alpha: 0.18),
        checkmarkColor: AppTheme.statusError,
      ),
      if (_selectedDepartementFilter != null) ...[
        const SizedBox(width: 8),
        InputChip(
          label: Text(_selectedDepartementFilter!),
          onDeleted: () => setState(() => _selectedDepartementFilter = null),
        ),
      ],
    ];
  }

  Widget _buildAdvancedActionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        decoration: BoxDecoration(
          color: color.withOpacity(isDark ? 0.16 : 0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withOpacity(0.35)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: color.withOpacity(0.18),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 18),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: color,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: isDark
                          ? const Color(0xFFCBD5E1)
                          : const Color(0xFF475569),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTeacherCard(
    Teacher teacher,
    int conflictCount,
    bool isDark,
    Color subtitleColor, {
    bool inGrid = false,
  }) {
    final badgeBg = isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9);
    final badgeText =
        isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569);
    final workloadColor = teacher.isOverloaded
        ? AppTheme.statusError
        : (teacher.isNearCapacity
            ? AppTheme.statusSuspended
            : AppTheme.secondaryCyan);

    return HoverSurfaceCard(
      margin: inGrid ? EdgeInsets.zero : const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      accentColor: teacher.statut == TeacherStatus.actif
          ? workloadColor
          : AppTheme.statusSuspended,
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => TeacherDetailScreen(teacherId: teacher.id),
          ),
        );
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TeacherAvatar(teacher: teacher, radius: 25, fontSize: 15),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            teacher.displayName,
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.2,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        TeacherStatusBadge(
                            status: teacher.statut, isCompact: true),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: badgeBg,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            teacher.matricule,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: badgeText,
                            ),
                          ),
                        ),
                        TeacherContractBadge(contractType: teacher.contractType),
                        Text(
                          teacher.grade.label,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.accentIndigo,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          Divider(
            height: 1,
            color: isDark ? AppTheme.cardBorderDark : AppTheme.cardBorder,
          ),
          const SizedBox(height: 9),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${teacher.departement} • ${teacher.assignedWeeklyHours.toStringAsFixed(1)}h / ${teacher.maxWeeklyHours.toStringAsFixed(1)}h sem.',
                  style: TextStyle(
                    fontSize: 12,
                    color: subtitleColor,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Icon(Icons.arrow_forward_ios, size: 13, color: subtitleColor),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: teacher.workloadRatio.clamp(0.0, 1.0),
              minHeight: 6,
              color: workloadColor,
              backgroundColor: workloadColor.withValues(alpha: 0.15),
            ),
          ),
          if (teacher.statut != TeacherStatus.actif &&
              teacher.statusReason != null &&
              teacher.statusReason!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              decoration: BoxDecoration(
                color: AppTheme.statusSuspended.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Motif : ${teacher.statusReason}',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFFB45309),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
          const SizedBox(height: 9),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              _miniChip(
                '${teacher.assignments.length} séance${teacher.assignments.length > 1 ? 's' : ''}',
                AppTheme.primaryBlue,
              ),
              if (teacher.distinctClasses.isNotEmpty)
                _miniChip(
                  '${teacher.distinctClasses.length} classe${teacher.distinctClasses.length > 1 ? 's' : ''}',
                  AppTheme.secondaryCyan,
                ),
              if (teacher.isOverloaded)
                _miniChip(
                  '+${teacher.overtimeHours.toStringAsFixed(1)}h sup.',
                  AppTheme.statusError,
                ),
              if (conflictCount > 0)
                _miniChip(
                  '$conflictCount conflit${conflictCount > 1 ? 's' : ''}',
                  AppTheme.statusError,
                )
              else if (teacher.statut == TeacherStatus.actif)
                _miniChip(
                  'Sans conflit',
                  AppTheme.statusActive,
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _miniChip(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}
