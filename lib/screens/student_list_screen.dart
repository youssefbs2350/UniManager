import 'package:flutter/material.dart';
import '../models/student_model.dart';
import '../services/student_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/custom_chips.dart';
import '../widgets/saas_ui.dart';
import '../widgets/student_avatar.dart';
import 'student_detail_screen.dart';
import 'student_form_screen.dart';

class StudentListScreen extends StatefulWidget {
  const StudentListScreen({super.key});

  @override
  State<StudentListScreen> createState() => _StudentListScreenState();
}

class _StudentListScreenState extends State<StudentListScreen> {
  final StudentRepository _repo = StudentRepository();
  final ThemeController _themeController = ThemeController();
  final TextEditingController _searchController = TextEditingController();

  StudentStatus? _selectedStatusFilter;
  StudentType? _selectedTypeFilter;
  String? _selectedFiliereFilter;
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
                'Trier la liste par',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              _buildSortOption('Nom (A à Z)', 'name_asc'),
              _buildSortOption('Nom (Z à A)', 'name_desc'),
              _buildSortOption('Numéro de matricule', 'matricule'),
              _buildSortOption('Date d\'inscription récente', 'date'),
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

  void _showFiliereFilterDialog() {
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
                'Filtrer par filière',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Toutes les filières'),
                trailing: _selectedFiliereFilter == null
                    ? Icon(Icons.check, color: Theme.of(context).colorScheme.primary)
                    : null,
                onTap: () {
                  setState(() => _selectedFiliereFilter = null);
                  Navigator.pop(ctx);
                },
              ),
              ..._repo.availableFilieres.map((filiere) {
                final isSelected = _selectedFiliereFilter == filiere;
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(filiere),
                  trailing: isSelected
                      ? Icon(Icons.check, color: Theme.of(context).colorScheme.primary)
                      : null,
                  onTap: () {
                    setState(() => _selectedFiliereFilter = filiere);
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
    final subtitleColor = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    return AnimatedBuilder(
      animation: _repo,
      builder: (context, _) {
        final filteredStudents = _repo.filterStudents(
          query: _searchController.text,
          statusFilter: _selectedStatusFilter,
          typeFilter: _selectedTypeFilter,
          filiereFilter: _selectedFiliereFilter,
          showArchived: _showArchived,
          sortBy: _currentSort,
        );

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
                        'Nouvel étudiant',
                        style: TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w600),
                      ),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const StudentFormScreen()),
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
                        // 0. En-tête Hero exécutif + KPIs & Actions
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(
                                isWide ? 24 : 16, 16, isWide ? 24 : 16, 10),
                            child: HeroBanner(
                              badge: _showArchived
                                  ? 'ARCHIVES ÉTUDIANTES'
                                  : 'SCOLARITÉ & EFFECTIFS',
                              title: _showArchived
                                  ? 'Archives Étudiants'
                                  : 'Gestion des Étudiants',
                              subtitle:
                                  'Suivi centralisé des dossiers, parcours académiques, moyennes et classements',
                              icon: Icons.school_rounded,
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
                                                const StudentFormScreen()),
                                      );
                                    },
                                    icon:
                                        const Icon(Icons.person_add, size: 18),
                                    label: const Text('Nouvel étudiant'),
                                  ),
                              ],
                              metrics: [
                                HeroMetricPill(
                                  label: 'Effectif total',
                                  value: '${_repo.totalCount}',
                                  icon: Icons.people_alt_outlined,
                                  accentColor: const Color(0xFF38BDF8),
                                  onTap: () => setState(
                                      () => _selectedStatusFilter = null),
                                ),
                                HeroMetricPill(
                                  label: 'En cours',
                                  value: '${_repo.inProgressCount}',
                                  icon: Icons.play_circle_outline,
                                  accentColor: AppTheme.statusActive,
                                  onTap: () => setState(() =>
                                      _selectedStatusFilter =
                                          StudentStatus.en_cours),
                                ),
                                HeroMetricPill(
                                  label: 'Diplômés',
                                  value: '${_repo.graduatedCount}',
                                  icon: Icons.workspace_premium_outlined,
                                  accentColor: const Color(0xFFA78BFA),
                                  onTap: () => setState(() =>
                                      _selectedStatusFilter =
                                          StudentStatus.diplome),
                                ),
                                HeroMetricPill(
                                  label: 'Alternants',
                                  value: '${_repo.alternantCount}',
                                  icon: Icons.work_outline,
                                  accentColor: const Color(0xFFFBBF24),
                                  onTap: () => setState(() =>
                                      _selectedTypeFilter =
                                          StudentType.alternant),
                                ),
                              ],
                            ),
                          ),
                        ),

                        // 1. Barre d'outils (Archives, Trier, Filière)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(
                                isWide ? 24 : 16, 4, isWide ? 24 : 16, 6),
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
                                          ? 'Voir actifs'
                                          : 'Archives'),
                                    ),
                                    OutlinedButton.icon(
                                      onPressed: _showSortDialog,
                                      icon: const Icon(Icons.sort_rounded,
                                          size: 17),
                                      label: const Text('Trier'),
                                    ),
                                    OutlinedButton.icon(
                                      onPressed: _showFiliereFilterDialog,
                                      icon: Icon(
                                        Icons.filter_alt_outlined,
                                        size: 17,
                                        color: _selectedFiliereFilter != null
                                            ? Theme.of(context)
                                                .colorScheme
                                                .primary
                                            : null,
                                      ),
                                      label: Text(_selectedFiliereFilter ??
                                          'Filière'),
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
                                    '${filteredStudents.length} étudiant${filteredStudents.length > 1 ? 's' : ''}',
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

                        // 2. Barre de recherche & filtres rapides
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                                horizontal: isWide ? 24 : 16, vertical: 4),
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
                                                'Rechercher par nom, matricule, classe...',
                                            prefixIcon: Icon(Icons.search,
                                                color: subtitleColor),
                                            suffixIcon: _searchController
                                                    .text.isNotEmpty
                                                ? IconButton(
                                                    icon: const Icon(
                                                        Icons.clear,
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
                                            children: _buildFilterChips(),
                                          ),
                                        ),
                                      ),
                                    ],
                                  )
                                : Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      TextField(
                                        controller: _searchController,
                                        onChanged: (_) => setState(() {}),
                                        decoration: InputDecoration(
                                          hintText:
                                              'Rechercher par nom, matricule, classe...',
                                          prefixIcon: Icon(Icons.search,
                                              color: subtitleColor),
                                          suffixIcon: _searchController
                                                  .text.isNotEmpty
                                              ? IconButton(
                                                  icon: const Icon(Icons.clear,
                                                      size: 20),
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
                                          children: _buildFilterChips(),
                                        ),
                                      ),
                                    ],
                                  ),
                          ),
                        ),

                        // 4. Espacement grille
                        const SliverToBoxAdapter(child: SizedBox(height: 6)),

                        // 5. Grille responsive des étudiants ou État Vide
                        filteredStudents.isEmpty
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
                                        'Aucun étudiant ne correspond aux critères',
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        'Modifiez vos filtres ou effectuez une autre recherche.',
                                        style: TextStyle(
                                            color: subtitleColor, fontSize: 13),
                                      ),
                                      const SizedBox(height: 16),
                                      OutlinedButton(
                                        onPressed: () {
                                          setState(() {
                                            _searchController.clear();
                                            _selectedStatusFilter = null;
                                            _selectedTypeFilter = null;
                                            _selectedFiliereFilter = null;
                                            _showArchived = false;
                                          });
                                        },
                                        child: const Text(
                                            'Réinitialiser les filtres'),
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
                                    isWide ? 32 : 84),
                                sliver: crossAxisCount == 1
                                    ? SliverList(
                                        delegate: SliverChildBuilderDelegate(
                                          (context, index) {
                                            final student =
                                                filteredStudents[index];
                                            return _buildStudentCard(
                                                student, isDark, subtitleColor);
                                          },
                                          childCount: filteredStudents.length,
                                        ),
                                      )
                                    : SliverGrid(
                                        gridDelegate:
                                            SliverGridDelegateWithFixedCrossAxisCount(
                                          crossAxisCount: crossAxisCount,
                                          crossAxisSpacing: 14,
                                          mainAxisSpacing: 14,
                                          mainAxisExtent: 292,
                                        ),
                                        delegate: SliverChildBuilderDelegate(
                                          (context, index) {
                                            final student =
                                                filteredStudents[index];
                                            return _buildStudentCard(
                                                student,
                                                isDark,
                                                subtitleColor,
                                                inGrid: true);
                                          },
                                          childCount: filteredStudents.length,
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

  List<Widget> _buildFilterChips() {
    return [
      FilterChip(
        label: const Text('Tous'),
        selected: _selectedStatusFilter == null && _selectedTypeFilter == null,
        onSelected: (_) => setState(() {
          _selectedStatusFilter = null;
          _selectedTypeFilter = null;
        }),
      ),
      const SizedBox(width: 8),
      FilterChip(
        label: const Text('En cours'),
        selected: _selectedStatusFilter == StudentStatus.en_cours,
        onSelected: (_) => setState(() => _selectedStatusFilter =
            _selectedStatusFilter == StudentStatus.en_cours
                ? null
                : StudentStatus.en_cours),
        selectedColor: AppTheme.statusActive.withValues(alpha: 0.18),
        checkmarkColor: AppTheme.statusActive,
      ),
      const SizedBox(width: 8),
      FilterChip(
        label: const Text('Suspendus'),
        selected: _selectedStatusFilter == StudentStatus.suspendu,
        onSelected: (_) => setState(() => _selectedStatusFilter =
            _selectedStatusFilter == StudentStatus.suspendu
                ? null
                : StudentStatus.suspendu),
        selectedColor: AppTheme.statusSuspended.withValues(alpha: 0.18),
        checkmarkColor: AppTheme.statusSuspended,
      ),
      const SizedBox(width: 8),
      FilterChip(
        label: const Text('Diplômés'),
        selected: _selectedStatusFilter == StudentStatus.diplome,
        onSelected: (_) => setState(() => _selectedStatusFilter =
            _selectedStatusFilter == StudentStatus.diplome
                ? null
                : StudentStatus.diplome),
        selectedColor: AppTheme.statusGraduated.withValues(alpha: 0.18),
        checkmarkColor: AppTheme.statusGraduated,
      ),
      const SizedBox(width: 8),
      FilterChip(
        label: const Text('Alternants'),
        selected: _selectedTypeFilter == StudentType.alternant,
        onSelected: (_) => setState(() => _selectedTypeFilter =
            _selectedTypeFilter == StudentType.alternant
                ? null
                : StudentType.alternant),
        selectedColor: AppTheme.secondaryCyan.withValues(alpha: 0.18),
        checkmarkColor: AppTheme.secondaryCyan,
      ),
      if (_selectedFiliereFilter != null) ...[
        const SizedBox(width: 8),
        InputChip(
          label: Text(_selectedFiliereFilter!),
          onDeleted: () => setState(() => _selectedFiliereFilter = null),
        ),
      ],
    ];
  }

  Widget _buildStudentCard(Student student, bool isDark, Color subtitleColor,
      {bool inGrid = false}) {
    final badgeBg = isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9);
    final badgeText = isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569);
    final statusAccent = student.statut == StudentStatus.diplome
        ? AppTheme.statusGraduated
        : (student.statut == StudentStatus.suspendu
            ? AppTheme.statusSuspended
            : AppTheme.statusActive);
    final pct = (student.progressRatio * 100).round();

    return HoverSurfaceCard(
      margin: inGrid ? EdgeInsets.zero : const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      accentColor: statusAccent,
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => StudentDetailScreen(studentId: student.id),
          ),
        );
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              StudentAvatar(student: student, radius: 25, fontSize: 15),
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
                            student.nomComplet,
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.2,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        StatusBadge(status: student.statut, isCompact: true),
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
                            student.matricule,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: badgeText,
                            ),
                          ),
                        ),
                        StudentTypeBadge(studentType: student.studentType),
                        Text(
                          student.classe,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.secondaryCyan,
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
                  '${student.filiere} • Année ${student.currentYear}/${student.programDurationYears} (${student.remainingYearsLabel})',
                  style: TextStyle(
                    fontSize: 12,
                    color: subtitleColor,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: statusAccent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '$pct%',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: statusAccent,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: student.progressRatio,
              minHeight: 6,
              color: statusAccent,
              backgroundColor: statusAccent.withValues(alpha: 0.15),
            ),
          ),
          if (student.statut == StudentStatus.suspendu &&
              student.suspensionReason != null &&
              student.suspensionReason!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              decoration: BoxDecoration(
                color: AppTheme.statusSuspended.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Cause suspension : ${student.suspensionReason}',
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
          if (student.latestRecord != null) ...[
            const SizedBox(height: 9),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                _miniChip(
                  'Moy: ${student.latestAverage!.toStringAsFixed(2)}/20',
                  student.latestAverage! >= 10
                      ? AppTheme.statusActive
                      : AppTheme.statusError,
                ),
                if (student.latestRank != null)
                  _miniChip(
                    'Rang: ${student.latestRank}/${student.latestTotalStudents ?? "?"}',
                    const Color(0xFFD97706),
                  ),
                _miniChip(
                  student.latestClassification,
                  AppTheme.accentIndigo,
                ),
                _miniChip(
                  student.latestAnnualResult.label,
                  student.latestAnnualResult == AnnualResult.admis
                      ? AppTheme.statusActive
                      : AppTheme.statusError,
                ),
              ],
            ),
          ],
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
