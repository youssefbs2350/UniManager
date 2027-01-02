import 'package:flutter/material.dart';
import '../services/auth_repository.dart';
import '../services/course_schedule_repository.dart';
import '../services/notes_absences_repository.dart';
import '../services/student_repository.dart';
import '../services/teacher_repository.dart';
import '../services/user_session_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/app_logo.dart';
import 'admin_auth_screen.dart';
import 'ai_assistant_screen.dart';
import 'login_screen.dart';
import 'module3/timetable_module_screen.dart';
import 'module4/notes_absences_screen.dart';
import 'reclamation_module_screen.dart';
import 'student_list_screen.dart';
import 'teacher_list_screen.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;
  final AuthRepository _authRepo = AuthRepository();
  final ThemeController _themeController = ThemeController();
  final UserSessionController _sessionController = UserSessionController();

  @override
  void initState() {
    super.initState();
    _enforceRoleLandingTab();
    _sessionController.addListener(_onSessionRoleChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _authRepo.refreshFilieres();
      StudentRepository().syncWithBackend();
      TeacherRepository().syncWithBackend();
      CourseScheduleRepository().syncAllWithBackend();
      NotesAbsencesRepository().syncWithBackend();
    });
  }

  @override
  void dispose() {
    _sessionController.removeListener(_onSessionRoleChanged);
    super.dispose();
  }

  void _onSessionRoleChanged() {
    if (!mounted) return;
    _enforceRoleLandingTab();
    setState(() {});
  }

  void _enforceRoleLandingTab() {
    if (_sessionController.isTeacherOnly &&
        !const [4, 3, 6, 1].contains(_currentIndex)) {
      _currentIndex = 4;
    } else if (_sessionController.isStudentOnly &&
        !const [3, 4, 6, 1].contains(_currentIndex)) {
      _currentIndex = 3;
    }
  }

  final List<Map<String, dynamic>> _sections = [
    {
      'id': 0,
      'title': 'Étudiants',
      'subtitle': 'Dossiers, parcours & classements',
      'icon': Icons.people_alt_outlined,
      'activeIcon': Icons.people_alt,
      'description':
          'Gestion des dossiers, matricule par spécialité/parcours, calcul du statut, relevés & classement',
    },
    {
      'id': 1,
      'title': 'Assistant IA',
      'subtitle': 'Prédictions & chat intelligent',
      'icon': Icons.auto_awesome_outlined,
      'activeIcon': Icons.auto_awesome,
      'description':
          'Analyse prédictive de réussite, détection de décrochage et assistant intelligent',
    },
    {
      'id': 2,
      'title': 'Enseignants',
      'subtitle': 'Fiches, charges & disponibilités',
      'icon': Icons.badge_outlined,
      'activeIcon': Icons.badge,
      'description':
          'Fiches enseignants, charges horaires, disponibilités, radar des conflits & affectation',
    },
    {
      'id': 3,
      'title': 'Cours & Planning',
      'subtitle': 'Matières, séances & salles',
      'icon': Icons.calendar_month_outlined,
      'activeIcon': Icons.calendar_month,
      'description':
          'Matières, séances, plannings, plan architectural des salles & détection des conflits',
    },
    {
      'id': 4,
      'title': 'Notes & Absences',
      'subtitle': 'Évaluations, moyennes & appel',
      'icon': Icons.fact_check_outlined,
      'activeIcon': Icons.fact_check,
      'description':
          'Évaluations, calcul des moyennes, publication du résultat annuel & appel par séance',
    },
    {
      'id': 5,
      'title': 'Administration',
      'subtitle': 'Comptes, rôles, filières & audit',
      'icon': Icons.admin_panel_settings_outlined,
      'activeIcon': Icons.admin_panel_settings,
      'description':
          'Authentification sécurisée, 2FA, comptes, rôles, filières & journal d\'audit',
    },
    {
      'id': 6,
      'title': 'Réclamations',
      'subtitle': 'Suivi, priorités & réponses',
      'icon': Icons.support_agent_outlined,
      'activeIcon': Icons.support_agent,
      'description':
          'Dépôt, suivi, affectation, priorité, réponses motivées & historique',
    },
  ];

  bool _isSectionVisible(int index) {
    if (_sessionController.isTeacherOnly) {
      return const [4, 3, 6, 1].contains(index);
    }
    if (_sessionController.isStudentOnly) {
      return const [3, 4, 6, 1].contains(index);
    }
    return true;
  }

  void _logout() {
    _authRepo.logout();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_sessionController, _authRepo]),
      builder: (context, _) {
        final bool isTeacher = _sessionController.isTeacherOnly;
        final bool isStudent = _sessionController.isStudentOnly;
        const List<int> teacherTabs = [4, 3, 6, 1];
        const List<int> studentTabs = [3, 4, 6, 1];
        final int effectiveIndex = isTeacher
            ? (teacherTabs.contains(_currentIndex) ? _currentIndex : 4)
            : (isStudent
                ? (studentTabs.contains(_currentIndex) ? _currentIndex : 3)
                : _currentIndex);

        Widget currentBody;
        switch (effectiveIndex) {
          case 0:
            currentBody = const StudentListScreen();
            break;
          case 1:
            currentBody = const AiAssistantScreen();
            break;
          case 2:
            currentBody = const TeacherListScreen();
            break;
          case 3:
            currentBody = TimetableModuleScreen(
              key: ValueKey(_sessionController.role),
            );
            break;
          case 4:
            currentBody = const NotesAbsencesScreen();
            break;
          case 5:
            currentBody = const AdminAuthScreen();
            break;
          case 6:
            currentBody = ReclamationModuleScreen(
              key: ValueKey(_sessionController.role),
            );
            break;
          default:
            currentBody = const StudentListScreen();
        }

        final navSelectedIndex = isTeacher
            ? teacherTabs.indexOf(effectiveIndex).clamp(0, 3)
            : (isStudent
                ? studentTabs.indexOf(effectiveIndex).clamp(0, 3)
                : (effectiveIndex < 4
                    ? effectiveIndex
                    : (effectiveIndex == 5 ? 4 : 4)));
        final mustChangePwd = _authRepo.currentUser?.mustChangePassword == true;
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final activeUser = _authRepo.currentUser;
        final roleLabel = activeUser?.role.label ?? _sessionController.roleLabel;
        final activeSectionTitle =
            _sections[effectiveIndex]['title'] as String? ?? 'UniManager';

        return LayoutBuilder(
          builder: (context, constraints) {
            final isDesktop = constraints.maxWidth >= 920;

            return Scaffold(
              drawer: isDesktop ? null : _buildAppDrawer(),
              body: Row(
                children: [
                  if (isDesktop)
                    _buildDesktopSidebar(
                      effectiveIndex: effectiveIndex,
                      isDark: isDark,
                      roleLabel: roleLabel,
                    ),
                  Expanded(
                    child: Column(
                      children: [
                        _buildTopHeader(
                          isDesktop: isDesktop,
                          isDark: isDark,
                          activeSectionTitle: activeSectionTitle,
                          displayName: activeUser?.fullName ??
                              _sessionController.activeDisplayName,
                          roleLabel: roleLabel,
                        ),
                        const Divider(height: 1),
                        if (mustChangePwd && effectiveIndex != 5)
                          MaterialBanner(
                            backgroundColor:
                                AppTheme.statusSuspended.withValues(alpha: 0.15),
                            leading: const Icon(Icons.warning_amber_rounded,
                                color: AppTheme.statusSuspended),
                            content: const Text(
                              'Mot de passe temporaire : veuillez le modifier pour sécuriser votre compte.',
                              style: TextStyle(
                                  fontSize: 12, fontWeight: FontWeight.w600),
                            ),
                            actions: [
                              TextButton(
                                onPressed: () =>
                                    setState(() => _currentIndex = 5),
                                child: const Text('Changer maintenant'),
                              ),
                            ],
                          ),
                        Expanded(child: currentBody),
                      ],
                    ),
                  ),
                ],
              ),
              bottomNavigationBar: isDesktop
                  ? null
                  : NavigationBar(
                      selectedIndex: navSelectedIndex,
                      onDestinationSelected: (index) {
                        if (isTeacher) {
                          setState(() => _currentIndex = teacherTabs[index]);
                        } else if (isStudent) {
                          setState(() => _currentIndex = studentTabs[index]);
                        } else {
                          setState(
                              () => _currentIndex = index == 4 ? 5 : index);
                        }
                      },
                      destinations: isTeacher
                          ? const [
                              NavigationDestination(
                                icon: Icon(Icons.fact_check_outlined),
                                selectedIcon: Icon(Icons.fact_check,
                                    color: AppTheme.secondaryCyan),
                                label: 'Notes & Abs.',
                              ),
                              NavigationDestination(
                                icon: Icon(Icons.calendar_today_outlined),
                                selectedIcon: Icon(Icons.calendar_today,
                                    color: AppTheme.secondaryCyan),
                                label: 'Mes Séances',
                              ),
                              NavigationDestination(
                                icon: Icon(Icons.support_agent_outlined),
                                selectedIcon: Icon(Icons.support_agent,
                                    color: AppTheme.secondaryCyan),
                                label: 'Réclamations',
                              ),
                              NavigationDestination(
                                icon: Icon(Icons.auto_awesome_outlined),
                                selectedIcon: Icon(Icons.auto_awesome,
                                    color: AppTheme.secondaryCyan),
                                label: 'IA',
                              ),
                            ]
                          : (isStudent
                              ? const [
                                  NavigationDestination(
                                    icon: Icon(Icons.calendar_today_outlined),
                                    selectedIcon: Icon(Icons.calendar_today,
                                        color: AppTheme.secondaryCyan),
                                    label: 'Mon Emploi',
                                  ),
                                  NavigationDestination(
                                    icon: Icon(Icons.fact_check_outlined),
                                    selectedIcon: Icon(Icons.fact_check,
                                        color: AppTheme.secondaryCyan),
                                    label: 'Notes & Abs.',
                                  ),
                                  NavigationDestination(
                                    icon: Icon(Icons.support_agent_outlined),
                                    selectedIcon: Icon(Icons.support_agent,
                                        color: AppTheme.secondaryCyan),
                                    label: 'Réclamations',
                                  ),
                                  NavigationDestination(
                                    icon: Icon(Icons.auto_awesome_outlined),
                                    selectedIcon: Icon(Icons.auto_awesome,
                                        color: AppTheme.secondaryCyan),
                                    label: 'IA',
                                  ),
                                ]
                              : const [
                                  NavigationDestination(
                                    icon: Icon(Icons.people_outline),
                                    selectedIcon: Icon(Icons.people,
                                        color: AppTheme.secondaryCyan),
                                    label: 'Étudiants',
                                  ),
                                  NavigationDestination(
                                    icon: Icon(Icons.auto_awesome_outlined),
                                    selectedIcon: Icon(Icons.auto_awesome,
                                        color: AppTheme.secondaryCyan),
                                    label: 'IA',
                                  ),
                                  NavigationDestination(
                                    icon: Icon(Icons.badge_outlined),
                                    selectedIcon: Icon(Icons.badge,
                                        color: AppTheme.secondaryCyan),
                                    label: 'Enseignants',
                                  ),
                                  NavigationDestination(
                                    icon: Icon(Icons.calendar_today_outlined),
                                    selectedIcon: Icon(Icons.calendar_today,
                                        color: AppTheme.secondaryCyan),
                                    label: 'Planning',
                                  ),
                                  NavigationDestination(
                                    icon:
                                        Icon(Icons.admin_panel_settings_outlined),
                                    selectedIcon: Icon(
                                        Icons.admin_panel_settings,
                                        color: AppTheme.secondaryCyan),
                                    label: 'Admin',
                                  ),
                                ]),
                    ),
            );
          },
        );
      },
    );
  }

  Widget _buildTopHeader({
    required bool isDesktop,
    required bool isDark,
    required String activeSectionTitle,
    required String displayName,
    required String roleLabel,
  }) {
    return Container(
      color: isDark ? AppTheme.surfaceDark : Colors.white,
      padding: EdgeInsets.symmetric(
        horizontal: isDesktop ? 20 : 10,
        vertical: 8,
      ),
      child: SafeArea(
        bottom: false,
        child: Row(
          children: [
            if (!isDesktop)
              Builder(
                builder: (ctx) => IconButton(
                  tooltip: 'Menu',
                  icon: const Icon(Icons.menu_rounded),
                  visualDensity: VisualDensity.compact,
                  onPressed: () => Scaffold.of(ctx).openDrawer(),
                ),
              ),
            if (isDesktop) ...[
              Text(
                activeSectionTitle,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                ),
              ),
              const Spacer(),
            ],
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: _sessionController.role.color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: _sessionController.role.color.withValues(alpha: 0.25),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _sessionController.role.icon,
                    size: 14,
                    color: _sessionController.role.color,
                  ),
                  const SizedBox(width: 6),
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: isDesktop ? 280 : 170),
                    child: Text(
                      '$displayName • $roleLabel',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: isDark ? Colors.white : const Color(0xFF0F172A),
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            if (!isDesktop) const Spacer(),
            const SizedBox(width: 6),
            IconButton(
              tooltip: _themeController.isDarkMode ? 'Mode Jour' : 'Mode Nuit',
              visualDensity: VisualDensity.compact,
              icon: Icon(
                _themeController.isDarkMode
                    ? Icons.light_mode_rounded
                    : Icons.dark_mode_rounded,
                size: 20,
              ),
              onPressed: () => _themeController.toggleTheme(),
            ),
            TextButton.icon(
              style: TextButton.styleFrom(
                foregroundColor: AppTheme.statusError,
                padding: EdgeInsets.symmetric(
                  horizontal: isDesktop ? 12 : 8,
                  vertical: 4,
                ),
                minimumSize: const Size(0, 32),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              icon: const Icon(Icons.logout_rounded, size: 16),
              label: Text(
                'Déconnexion',
                style: TextStyle(
                  fontSize: isDesktop ? 12.5 : 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              onPressed: _logout,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDesktopSidebar({
    required int effectiveIndex,
    required bool isDark,
    required String roleLabel,
  }) {
    final user = _authRepo.currentUser;
    const sidebarBg = Color(0xFF0F172A);
    const borderCol = Color(0xFF1E293B);

    return Container(
      width: 266,
      decoration: const BoxDecoration(
        color: sidebarBg,
        border: Border(right: BorderSide(color: borderCol)),
      ),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF0F172A), Color(0xFF1E3A8A)],
              ),
              border: Border(bottom: BorderSide(color: Color(0xFF1E293B))),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const UniManagerLogo(
                  size: 38,
                  isDarkBackground: true,
                  subtitle: 'PORTAIL ACADÉMIQUE',
                ),
                if (user != null) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: Colors.white.withValues(alpha: 0.1)),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 15,
                          backgroundColor:
                              AppTheme.secondaryCyan.withValues(alpha: 0.22),
                          child: Text(
                            user.initials,
                            style: const TextStyle(
                              color: AppTheme.secondaryCyan,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user.fullName,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                roleLabel,
                                style: const TextStyle(
                                  color: Color(0xFF93C5FD),
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              children: [
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  child: Text(
                    'ESPACES',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF64748B),
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                ...List.generate(_sections.length, (i) {
                  if (!_isSectionVisible(i)) return const SizedBox.shrink();
                  final s = _sections[i];
                  final isSelected = effectiveIndex == i;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Material(
                      color: isSelected
                          ? AppTheme.secondaryCyan.withValues(alpha: 0.16)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        hoverColor: Colors.white.withValues(alpha: 0.05),
                        onTap: () => setState(() => _currentIndex = i),
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isSelected
                                  ? AppTheme.secondaryCyan.withValues(alpha: 0.4)
                                  : Colors.transparent,
                            ),
                          ),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 10),
                          child: Row(
                            children: [
                              Container(
                                width: 3,
                                height: 22,
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? AppTheme.secondaryCyan
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Icon(
                                isSelected ? s['activeIcon'] : s['icon'],
                                size: 20,
                                color: isSelected
                                    ? AppTheme.secondaryCyan
                                    : const Color(0xFF94A3B8),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      s['title'],
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: isSelected
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                        color: isSelected
                                            ? Colors.white
                                            : const Color(0xFFCBD5E1),
                                      ),
                                    ),
                                    Text(
                                      s['subtitle'],
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: isSelected
                                            ? const Color(0xFF93C5FD)
                                            : const Color(0xFF64748B),
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
          const Divider(height: 1, color: borderCol),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Column(
              children: [
                ListTile(
                  dense: true,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                  leading: Icon(
                    _themeController.isDarkMode
                        ? Icons.dark_mode_rounded
                        : Icons.light_mode_rounded,
                    size: 19,
                    color: const Color(0xFF94A3B8),
                  ),
                  title: const Text('Mode Nuit',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Colors.white)),
                  trailing: Switch(
                    value: _themeController.isDarkMode,
                    onChanged: (_) => _themeController.toggleTheme(),
                  ),
                  onTap: () => _themeController.toggleTheme(),
                ),
                ListTile(
                  dense: true,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                  leading: const Icon(Icons.info_outline,
                      size: 19, color: Color(0xFF94A3B8)),
                  title: const Text('À propos d\'UniManager',
                      style:
                          TextStyle(fontSize: 13, color: Color(0xFFCBD5E1))),
                  onTap: _showAboutModal,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAppDrawer() {
    final user = _authRepo.currentUser;
    final roleLabel = user?.role.label ?? _sessionController.roleLabel;

    return Drawer(
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(20, 52, 20, 20),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF0F172A), Color(0xFF1E3A8A)],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const UniManagerLogo(size: 46, isDarkBackground: true),
                const SizedBox(height: 14),
                if (user != null) ...[
                  Text(
                    user.fullName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    user.email,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.7),
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.security,
                          size: 14, color: AppTheme.secondaryCyan),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'Rôle : $roleLabel',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Mode Nuit',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  secondary: Icon(_themeController.isDarkMode
                      ? Icons.dark_mode_rounded
                      : Icons.light_mode_rounded),
                  value: _themeController.isDarkMode,
                  onChanged: (_) => _themeController.toggleTheme(),
                ),
                const Divider(),
                const SizedBox(height: 6),
                const Text(
                  'ESPACES UNIVERSITAIRES',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF94A3B8),
                    letterSpacing: 1.1,
                  ),
                ),
                const SizedBox(height: 10),
                ...List.generate(_sections.length, (i) {
                  if (!_isSectionVisible(i)) return const SizedBox.shrink();
                  final s = _sections[i];
                  final isSelected = _currentIndex == i;
                  return Card(
                    elevation: 0,
                    margin: const EdgeInsets.only(bottom: 6),
                    color: isSelected
                        ? AppTheme.secondaryCyan.withValues(alpha: 0.12)
                        : Colors.transparent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                      side: BorderSide(
                        color: isSelected
                            ? AppTheme.secondaryCyan
                            : Colors.transparent,
                      ),
                    ),
                    child: ListTile(
                      dense: true,
                      contentPadding:
                          const EdgeInsets.symmetric(horizontal: 12),
                      leading: Icon(
                        isSelected ? s['activeIcon'] : s['icon'],
                        color: isSelected
                            ? AppTheme.secondaryCyan
                            : const Color(0xFF64748B),
                      ),
                      title: Text(
                        s['title'],
                        style: TextStyle(
                          fontWeight:
                              isSelected ? FontWeight.bold : FontWeight.w500,
                          color: isSelected ? AppTheme.secondaryCyan : null,
                        ),
                      ),
                      subtitle: Text(
                        s['subtitle'],
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFF64748B),
                        ),
                      ),
                      onTap: () {
                        setState(() => _currentIndex = i);
                        Navigator.pop(context);
                      },
                    ),
                  );
                }),
              ],
            ),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.info_outline, color: Color(0xFF64748B)),
            title: const Text('À propos d\'UniManager',
                style: TextStyle(fontSize: 13)),
            onTap: _showAboutModal,
          ),
          ListTile(
            leading:
                const Icon(Icons.logout_rounded, color: AppTheme.statusError),
            title: const Text(
              'Déconnexion',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppTheme.statusError,
              ),
            ),
            onTap: _logout,
          ),
          const SizedBox(height: 10),
        ],
      ),
    );
  }

  void _showAboutModal() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const UniManagerLogo(size: 36),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'UniManager — Plateforme Universitaire',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            Text(
              'Solution unifiée de gestion académique et administrative : dossiers étudiants, corps enseignant, emplois du temps, plan des salles, notes, absences, réclamations et assistant IA.',
              style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }
}
