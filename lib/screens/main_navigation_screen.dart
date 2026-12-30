import 'package:flutter/material.dart';
import '../services/auth_repository.dart';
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
      if (mounted) _authRepo.refreshFilieres();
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
      _currentIndex = 4; // Notes, Examens & Absences par défaut pour l'enseignant
    } else if (_sessionController.isStudentOnly &&
        !const [3, 4, 6, 1].contains(_currentIndex)) {
      _currentIndex = 3; // Mon Emploi par défaut pour l'étudiant
    }
  }

  final List<Map<String, dynamic>> _modules = [
    {
      'id': 1,
      'title': 'Gestion des étudiants',
      'member': 'Youssef (Module 1)',
      'icon': Icons.people_alt_outlined,
      'activeIcon': Icons.people_alt,
      'isImplemented': true,
      'description':
          'CRUD dossiers, matricule par spécialité/parcours, calcul auto du statut, relevés & classement',
    },
    {
      'id': 2,
      'title': 'Assistant & Prédictions IA',
      'member': 'Module IA Transverse',
      'icon': Icons.auto_awesome_outlined,
      'activeIcon': Icons.auto_awesome,
      'isImplemented': true,
      'description':
          'Analyse prédictive de réussite, détection de décrochage et chat IA Gemini',
    },
    {
      'id': 3,
      'title': 'Gestion des enseignants',
      'member': 'Chaima (Module 2)',
      'icon': Icons.badge_outlined,
      'activeIcon': Icons.badge,
      'isImplemented': true,
      'description':
          'Fiches enseignants, charges horaires, disponibilités, radar des conflits & affectation intelligente',
    },
    {
      'id': 4,
      'title': 'Cours & Emploi du temps',
      'member': 'Nour (Module 3)',
      'icon': Icons.calendar_month_outlined,
      'activeIcon': Icons.calendar_month,
      'isImplemented': true,
      'description':
          'Matières, séances, plannings, plan de salles & détection des chevauchements',
    },
    {
      'id': 5,
      'title': 'Notes & Absences',
      'member': 'Nourhene (Module 4)',
      'icon': Icons.fact_check_outlined,
      'activeIcon': Icons.fact_check,
      'isImplemented': true,
      'description':
          'Évaluations, calcul des moyennes, publication résultat annuel & appel par séance',
    },
    {
      'id': 6,
      'title': 'Admin & Statistiques',
      'member': 'Amani (Module 5)',
      'icon': Icons.admin_panel_settings_outlined,
      'activeIcon': Icons.admin_panel_settings,
      'isImplemented': true,
      'description':
          'Authentification JWT, 2FA, comptes, rôles, filières & journal d\'audit',
    },
    {
      'id': 7,
      'title': 'Réclamations',
      'member': 'Amine (Module 6)',
      'icon': Icons.support_agent_outlined,
      'activeIcon': Icons.support_agent,
      'isImplemented': true,
      'description':
          'Dépôt, suivi, affectation, priorité, réponses motivées & historique',
    },
  ];

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_sessionController, _authRepo]),
      builder: (context, _) {
        final bool isTeacher = _sessionController.isTeacherOnly;
        final bool isStudent = _sessionController.isStudentOnly;
        final List<int> teacherTabs = const [4, 3, 6, 1];
        final List<int> studentTabs = const [3, 4, 6, 1];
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
            currentBody = _buildPartnerModulePlaceholder(_modules[effectiveIndex]);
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

        return Scaffold(
          drawer: _buildAppDrawer(),
          body: Column(
            children: [
              Container(
                color: isDark ? const Color(0xFF0F172A) : Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: SafeArea(
                  bottom: false,
                  child: Row(
                    children: [
                      Icon(
                        _sessionController.role.icon,
                        size: 16,
                        color: _sessionController.role.color,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          '${activeUser?.fullName ?? _sessionController.activeDisplayName} • $roleLabel',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          foregroundColor: AppTheme.statusError,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          minimumSize: const Size(0, 32),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        icon: const Icon(Icons.logout_rounded, size: 16),
                        label: const Text(
                          'Déconnexion',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        onPressed: () {
                          _authRepo.logout();
                          Navigator.of(context).pushAndRemoveUntil(
                            MaterialPageRoute(
                                builder: (_) => const LoginScreen()),
                            (route) => false,
                          );
                        },
                      ),
                    ],
                  ),
                ),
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
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => setState(() => _currentIndex = 5),
                      child: const Text('Changer maintenant'),
                    ),
                  ],
                ),
              Expanded(child: currentBody),
            ],
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: navSelectedIndex,
            onDestinationSelected: (index) {
              if (isTeacher) {
                setState(() => _currentIndex = teacherTabs[index]);
              } else if (isStudent) {
                setState(() => _currentIndex = studentTabs[index]);
              } else {
                setState(() => _currentIndex = index == 4 ? 5 : index);
              }
            },
            destinations: isTeacher
                ? const [
                    NavigationDestination(
                      icon: Icon(Icons.fact_check_outlined),
                      selectedIcon:
                          Icon(Icons.fact_check, color: AppTheme.secondaryCyan),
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
                          selectedIcon:
                              Icon(Icons.people, color: AppTheme.secondaryCyan),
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
                          selectedIcon:
                              Icon(Icons.badge, color: AppTheme.secondaryCyan),
                          label: 'Enseignants',
                        ),
                        NavigationDestination(
                          icon: Icon(Icons.calendar_today_outlined),
                          selectedIcon: Icon(Icons.calendar_today,
                              color: AppTheme.secondaryCyan),
                          label: 'Planning',
                        ),
                        NavigationDestination(
                          icon: Icon(Icons.admin_panel_settings_outlined),
                          selectedIcon: Icon(Icons.admin_panel_settings,
                              color: AppTheme.secondaryCyan),
                          label: 'Admin',
                        ),
                      ]),
          ),
        );
      },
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
                const SizedBox(height: 6),
                Text(
                  _sessionController.activeDisplayName,
                  style: const TextStyle(
                    color: Color(0xFFBAE6FD),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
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
                  'RÉPARTITION DU PROJET (6 MEMBRES + IA)',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF94A3B8),
                    letterSpacing: 1.1,
                  ),
                ),
                const SizedBox(height: 10),
                ...List.generate(_modules.length, (i) {
                  if (_sessionController.isTeacherOnly &&
                      !const [4, 3, 6, 1].contains(i)) {
                    return const SizedBox.shrink();
                  }
                  if (_sessionController.isStudentOnly &&
                      !const [3, 4, 6, 1].contains(i)) {
                    return const SizedBox.shrink();
                  }
                  final m = _modules[i];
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
                        isSelected ? m['activeIcon'] : m['icon'],
                        color: isSelected
                            ? AppTheme.secondaryCyan
                            : const Color(0xFF64748B),
                      ),
                      title: Text(
                        m['title'],
                        style: TextStyle(
                          fontWeight:
                              isSelected ? FontWeight.bold : FontWeight.w500,
                          color: isSelected ? AppTheme.secondaryCyan : null,
                        ),
                      ),
                      subtitle: Text(
                        m['member'],
                        style: TextStyle(
                          fontSize: 11,
                          color: m['isImplemented']
                              ? AppTheme.statusActive
                              : const Color(0xFF64748B),
                          fontWeight: m['isImplemented']
                              ? FontWeight.bold
                              : FontWeight.normal,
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
            title:
                const Text('Spécifications CDC', style: TextStyle(fontSize: 13)),
            subtitle: const Text('Version 1.3 - Décembre 2026',
                style: TextStyle(fontSize: 11)),
            onTap: () => _showAboutModal(),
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
            onTap: () {
              _authRepo.logout();
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (route) => false,
              );
            },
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
              'UniManager - Application Mobile Universitaire',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            Text(
              'Projet académique Flutter / Dart unifié en 6 modules intégrés (+ Module IA) avec backend Spring Boot & MongoDB.',
              style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
            ),
            SizedBox(height: 12),
            Text(
              'Modules intégrés :',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
            Text(
              '• Module 1 : Gestion des étudiants (Youssef)\n'
              '• Module 2 : Gestion des enseignants (Chaima)\n'
              '• Module 3 : Cours & Emploi du temps (Nour)\n'
              '• Module 4 : Notes & Absences (Nourhene)\n'
              '• Module 5 : Admin & Auth JWT (Amani)\n'
              '• Module 6 : Réclamations (Amine)\n'
              '• Module IA : Prédictions & Assistant',
              style: TextStyle(
                  color: AppTheme.secondaryCyan,
                  fontWeight: FontWeight.bold,
                  fontSize: 12.5),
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

  Widget _buildPartnerModulePlaceholder(Map<String, dynamic> module) {
    return Scaffold(
      appBar: AppBar(
        title: Text(module['title']),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppTheme.secondaryCyan.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(module['icon'],
                    size: 56, color: AppTheme.secondaryCyan),
              ),
              const SizedBox(height: 24),
              Text(
                module['title'],
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Responsable : ${module['member']}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF92400E),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                module['description'],
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFF64748B), fontSize: 14),
              ),
              const SizedBox(height: 28),
              ElevatedButton.icon(
                icon: const Icon(Icons.arrow_back),
                label: const Text('Retourner au Module 1 (Étudiants)'),
                onPressed: () => setState(() => _currentIndex = 0),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
