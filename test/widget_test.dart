import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unimanager/main.dart';
import 'package:unimanager/models/auth_user_model.dart';
import 'package:unimanager/models/module5_models.dart';
import 'package:unimanager/models/student_model.dart';
import 'package:unimanager/screens/admin_auth_screen.dart';
import 'package:unimanager/screens/ai_assistant_screen.dart';
import 'package:unimanager/screens/login_screen.dart';
import 'package:unimanager/screens/student_detail_screen.dart';
import 'package:unimanager/services/api_config.dart';
import 'package:unimanager/services/auth_repository.dart';
import 'package:unimanager/services/student_repository.dart';
import 'package:unimanager/theme/app_theme.dart';
import 'package:unimanager/widgets/app_logo.dart';

void main() {
  setUpAll(() {
    ApiConfig.forceOfflineMode = true;
  });

  testWidgets('Full UI navigation smoke test (Login, List, Detail tabs, AI, Admin)',
      (WidgetTester tester) async {
    AuthRepository().logout();

    await tester.pumpWidget(const UniManagerApp());
    expect(find.byType(UniManagerApp), findsOneWidget);
    expect(find.byType(UniManagerLogo), findsOneWidget);
    expect(find.textContaining('Responsable :'), findsNothing);
    expect(find.textContaining('Module 1 :'), findsNothing);

    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    // Arrivée sur l'écran de connexion
    expect(find.byType(LoginScreen), findsOneWidget);

    // Connexion par email + mot de passe Administrateur (sans accès rapide)
    await tester.enterText(find.byType(TextFormField).at(0), 'admin@unimanager.edu');
    await tester.enterText(find.byType(TextFormField).at(1), 'Admin@2026');
    await tester.ensureVisible(find.text('Se connecter'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Se connecter'));
    await tester.pumpAndSettle();

    expect(find.text('Gestion des Étudiants'), findsOneWidget);
    expect(find.text('Déconnexion'), findsOneWidget);

    // Ouvrir une fiche étudiant
    await tester.scrollUntilVisible(
      find.text('Yasmine Benali'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Yasmine Benali'));
    await tester.pumpAndSettle();
    expect(find.byType(StudentDetailScreen), findsOneWidget);

    // Changer d'onglet vers Parcours & Notes puis Documents
    await tester.tap(find.text('Parcours & Notes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Documents'));
    await tester.pumpAndSettle();

    // Retour à la liste
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Ouvrir l'onglet IA
    await tester.tap(find.text('IA'));
    await tester.pumpAndSettle();
    expect(find.byType(AiAssistantScreen), findsOneWidget);

    // Ouvrir l'onglet Admin (Module 5)
    await tester.tap(find.text('Admin'));
    await tester.pumpAndSettle();
    expect(find.byType(AdminAuthScreen), findsOneWidget);

    // Test Mode Jour / Nuit
    final themeCtrl = ThemeController();
    themeCtrl.toggleTheme();
    await tester.pumpAndSettle();
    themeCtrl.setThemeMode(ThemeMode.light);
  });

  test('CDC v1.3 rules - matricule prefix, type change history, and auto status',
      () async {
    final repo = StudentRepository();

    final altMat = repo.generateNextMatricule(
        StudentType.alternant, 'Génie Logiciel', 'F');
    final initMat = repo.generateNextMatricule(
        StudentType.initial, 'Intelligence Artificielle & Data', 'M');
    expect(altMat.startsWith('ALT_GL_F_'), isTrue);
    expect(initMat.startsWith('INIT_IAD_M_'), isTrue);

    final invalidStudent = Student(
      id: 'std_test_invalid',
      matricule: '',
      studentType: StudentType.initial,
      nom: 'Test',
      prenom: 'Manual',
      dateNaissance: DateTime(2003, 1, 1),
      email: 'manual.diplome@unimanager.edu',
      telephone: '0600000000',
      filiere: 'Génie Logiciel',
      niveau: 'Licence 3 (L3)',
      classe: 'L3-GL-A',
      statut: StudentStatus.diplome,
    );
    expect(
      () => repo.addStudent(invalidStudent),
      throwsA(isA<Exception>()),
    );

    final masterStudent = Student(
      id: 'std_test_master',
      matricule: '',
      studentType: StudentType.alternant,
      nom: 'Test',
      prenom: 'Master',
      dateNaissance: DateTime(2001, 5, 5),
      email: 'test.master@unimanager.edu',
      telephone: '0611111111',
      filiere: 'Cybersécurité',
      niveau: 'Mastère 1 (M1)',
      classe: 'M1-CYBER',
      currentYear: 1,
      programDurationYears: 2,
      statut: StudentStatus.en_cours,
    );
    await repo.addStudent(masterStudent);
    final added = repo.getById('std_test_master')!;
    expect(added.matricule.startsWith('ALT_CYBER_M_'), isTrue);

    await repo.applyAnnualResult(
      added.id,
      AcademicYearRecord(
        academicYear: '2024-2025',
        yearNumber: 1,
        level: 'Mastère 1',
        className: 'M1-CYBER',
        average: 14.0,
        rank: 5,
        totalStudents: 30,
        annualResult: AnnualResult.admis,
        mention: 'Bien',
        decision: 'Admis',
        grades: [
          SubjectGrade(
              subjectCode: 'M101',
              subjectName: 'Sécurité',
              coefficient: 3,
              grade: 14.0),
        ],
      ),
    );
    expect(repo.getById(added.id)!.currentYear, equals(2));
    expect(repo.getById(added.id)!.statut, equals(StudentStatus.en_cours));

    await repo.applyAnnualResult(
      added.id,
      AcademicYearRecord(
        academicYear: '2025-2026',
        yearNumber: 2,
        level: 'Mastère 2',
        className: 'M2-CYBER',
        average: 15.5,
        rank: 2,
        totalStudents: 30,
        annualResult: AnnualResult.admis,
        mention: 'Bien',
        decision: 'Diplômé',
        grades: [
          SubjectGrade(
              subjectCode: 'M201',
              subjectName: 'Audit',
              coefficient: 4,
              grade: 15.5),
        ],
      ),
    );
    expect(repo.getById(added.id)!.statut, equals(StudentStatus.diplome));
    expect(repo.getById(added.id)!.cumulativeAverage, closeTo(14.75, 0.01));

    await repo.deleteStudent(added.id);

    final invalidAltLicence = Student(
      id: 'std_test_alt_lic',
      matricule: '',
      studentType: StudentType.alternant,
      nom: 'Test',
      prenom: 'LicenceAlt',
      dateNaissance: DateTime(2004, 1, 1),
      email: 'alt.licence@unimanager.edu',
      telephone: '0622222222',
      filiere: 'Génie Logiciel',
      niveau: 'Licence 3 (L3)',
      classe: 'L3-GL-A',
      statut: StudentStatus.en_cours,
    );
    expect(
      () => repo.addStudent(invalidAltLicence),
      throwsA(isA<Exception>()),
    );

    final invalidSuspended = Student(
      id: 'std_test_susp',
      matricule: '',
      studentType: StudentType.initial,
      nom: 'Test',
      prenom: 'Suspendu',
      dateNaissance: DateTime(2004, 1, 1),
      email: 'susp.sans.cause@unimanager.edu',
      telephone: '0633333333',
      filiere: 'Génie Logiciel',
      niveau: 'Licence 2 (L2)',
      classe: 'L2-GL-B',
      statut: StudentStatus.suspendu,
      suspensionReason: '',
    );
    expect(
      () => repo.addStudent(invalidSuspended),
      throwsA(isA<Exception>()),
    );
  });

  test('Module 5 Auth rules - login, register, profile, password & admin role control',
      () async {
    final auth = AuthRepository();
    auth.logout();
    expect(auth.isAuthenticated, isFalse);

    // Mauvais mot de passe refusé
    expect(
      () => auth.login('admin@unimanager.edu', 'wrongpass'),
      throwsA(isA<Exception>()),
    );

    // Connexion Admin valide
    await auth.login('admin@unimanager.edu', 'Admin@2026');
    expect(auth.isAuthenticated, isTrue);
    expect(auth.isAdmin, isTrue);
    expect(ApiConfig.authToken, isNotNull);

    // Auto-protection : impossible de désactiver son propre compte admin
    expect(
      () => auth.toggleUserStatus(auth.currentUser!.id, false),
      throwsA(isA<Exception>()),
    );

    // Déconnexion avant de tester l'inscription d'un nouvel étudiant
    auth.logout();

    // Inscription d'un nouvel étudiant (nécessite vérification email)
    final regResult = await auth.register(
      nom: 'Khelifi',
      prenom: 'Nabil',
      email: 'nabil.khelifi@unimanager.edu',
      password: 'Password123',
      role: UserRole.etudiant,
      departement: 'Cybersécurité',
    );
    expect(regResult.requiresVerification, isTrue);
    expect(regResult.devCode, isNotNull);
    expect(auth.isAuthenticated, isFalse);

    // Vérification email par code à 6 chiffres
    await auth.verifyEmail('nabil.khelifi@unimanager.edu', regResult.devCode!);
    expect(auth.isAuthenticated, isTrue);
    expect(auth.isAdmin, isFalse);
    expect(auth.currentUser!.emailVerified, isTrue);
    expect(auth.currentUser!.fullName, equals('Nabil Khelifi'));

    // Email déjà utilisé refusé
    expect(
      () => auth.register(
        nom: 'Autre',
        prenom: 'User',
        email: 'nabil.khelifi@unimanager.edu',
        password: 'Password123',
        role: UserRole.etudiant,
      ),
      throwsA(isA<Exception>()),
    );

    // Mise à jour du profil et mot de passe
    await auth.updateProfile(
      nom: 'Khelifi',
      prenom: 'Nabil',
      telephone: '+212 6 99 88 77 66',
      departement: 'Cybersécurité',
    );
    expect(auth.currentUser!.telephone, equals('+212 6 99 88 77 66'));

    await auth.changePassword(
      currentPassword: 'Password123',
      newPassword: 'NewPassword123',
    );
    auth.logout();
    expect(auth.isAuthenticated, isFalse);
    expect(ApiConfig.authToken, isNull);

    await auth.login('nabil.khelifi@unimanager.edu', 'NewPassword123');
    expect(auth.isAuthenticated, isTrue);
    auth.logout();

    // Flux mot de passe oublié + réinitialisation
    final resetReq = await auth.forgotPassword('nabil.khelifi@unimanager.edu');
    expect(resetReq.devCode, isNotNull);
    await auth.resetPassword(
      email: 'nabil.khelifi@unimanager.edu',
      code: resetReq.devCode!,
      newPassword: 'ResetPassword@2026',
    );
    await auth.login('nabil.khelifi@unimanager.edu', 'ResetPassword@2026');
    expect(auth.isAuthenticated, isTrue);
    auth.logout();

    // Test Filières CRUD, CSV Bulk Import, PIN Lock & Audit Logs
    await auth.login('admin@unimanager.edu', 'Admin@2026');
    final initialFilieres = auth.filieres.length;
    await auth.createFiliere(const Filiere(
      id: '',
      code: 'CLOUD',
      nom: 'Cloud & DevOps',
      departement: 'Infrastructure',
      dureeAnnees: 2,
    ));
    expect(auth.filieres.length, equals(initialFilieres + 1));

    final importRes = await auth.bulkImportCsv(
      'Prenom,Nom,Email,Role,Departement\nLina,Tazi,lina.tazi@unimanager.edu,ETUDIANT,Cloud',
    );
    expect(importRes.created, equals(1));
    expect(auth.auditLogs, isNotEmpty);

    await auth.setAppPin('4321');
    expect(auth.hasAppPin, isTrue);
    expect(auth.verifyAppPin('4321'), isTrue);
    await auth.setAppPin(null);
    auth.logout();
  });
}
