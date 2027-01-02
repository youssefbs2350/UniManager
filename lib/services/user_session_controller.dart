import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

enum UserRole {
  administrateur,
  responsablePedagogique,
  enseignant,
  etudiant;

  String get label {
    switch (this) {
      case UserRole.administrateur:
        return 'Administrateur';
      case UserRole.responsablePedagogique:
        return 'Responsable pédagogique';
      case UserRole.enseignant:
        return 'Enseignant';
      case UserRole.etudiant:
        return 'Étudiant';
    }
  }

  String get headerValue {
    switch (this) {
      case UserRole.administrateur:
        return 'ADMINISTRATEUR';
      case UserRole.responsablePedagogique:
        return 'RESPONSABLE_PEDAGOGIQUE';
      case UserRole.enseignant:
        return 'ENSEIGNANT';
      case UserRole.etudiant:
        return 'ETUDIANT';
    }
  }

  IconData get icon {
    switch (this) {
      case UserRole.administrateur:
        return Icons.admin_panel_settings_outlined;
      case UserRole.responsablePedagogique:
        return Icons.supervisor_account_outlined;
      case UserRole.enseignant:
        return Icons.badge_outlined;
      case UserRole.etudiant:
        return Icons.school_outlined;
    }
  }

  Color get color {
    switch (this) {
      case UserRole.administrateur:
        return AppTheme.primaryBlue;
      case UserRole.responsablePedagogique:
        return AppTheme.accentIndigo;
      case UserRole.enseignant:
        return AppTheme.secondaryCyan;
      case UserRole.etudiant:
        return AppTheme.statusActive;
    }
  }
}

class UserSessionController extends ChangeNotifier {
  static final UserSessionController _instance =
      UserSessionController._internal();
  factory UserSessionController() => _instance;
  UserSessionController._internal();

  UserRole _role = UserRole.administrateur;
  String _teacherName = 'Dr. Nadia Benjelloun';
  String _studentId = 'std_01';
  String _studentName = 'Yasmine Benali';
  String _studentClass = 'L3-GL-A';

  UserRole get role => _role;
  String get roleLabel => _role.label;
  String get teacherName => _teacherName;
  String get studentId => _studentId;
  String get studentName => _studentName;
  String get studentClass => _studentClass;

  String get activeDisplayName {
    switch (_role) {
      case UserRole.administrateur:
        return 'Admin UniManager';
      case UserRole.responsablePedagogique:
        return 'Responsable Pédagogique';
      case UserRole.enseignant:
        return _teacherName;
      case UserRole.etudiant:
        return '$_studentName ($_studentClass)';
    }
  }

  String get identityHeaderValue {
    switch (_role) {
      case UserRole.administrateur:
        return 'admin';
      case UserRole.responsablePedagogique:
        return 'responsable';
      case UserRole.enseignant:
        return _teacherName;
      case UserRole.etudiant:
        return _studentId;
    }
  }

  // --- Matrice des permissions (CDC Section 1.2 & Section 9) ---

  bool get canManageSubjectsAndRooms => _role == UserRole.administrateur;

  bool get canManageCoursesAndSchedule =>
      _role == UserRole.administrateur ||
      _role == UserRole.responsablePedagogique;

  bool get canViewSubjects =>
      _role != UserRole.etudiant && _role != UserRole.enseignant;
  bool get canViewCourses => _role != UserRole.etudiant;
  bool get canViewRooms =>
      canManageCoursesAndSchedule || _role == UserRole.enseignant;

  bool get canViewConflictsAndGenerate => canManageCoursesAndSchedule;

  bool get canExportTeacher =>
      canManageCoursesAndSchedule || _role == UserRole.enseignant;

  bool get canExportClass =>
      canManageCoursesAndSchedule || _role == UserRole.etudiant;

  bool get isTeacherOnly => _role == UserRole.enseignant;
  bool get isStudentOnly => _role == UserRole.etudiant;

  void setRole(UserRole newRole) {
    if (_role == newRole) return;
    _role = newRole;
    notifyListeners();
  }

  void setTeacherDemoIdentity(String name) {
    _teacherName = name;
    notifyListeners();
  }

  void setStudentDemoIdentity({
    required String id,
    required String name,
    required String classe,
  }) {
    _studentId = id;
    _studentName = name;
    _studentClass = classe;
    notifyListeners();
  }
}
