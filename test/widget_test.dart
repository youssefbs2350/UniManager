import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unimanager/main.dart';
import 'package:unimanager/models/student_model.dart';
import 'package:unimanager/screens/ai_assistant_screen.dart';
import 'package:unimanager/screens/student_detail_screen.dart';
import 'package:unimanager/services/api_config.dart';
import 'package:unimanager/services/student_repository.dart';
import 'package:unimanager/theme/app_theme.dart';
import 'package:unimanager/widgets/app_logo.dart';

void main() {
  setUpAll(() {
    ApiConfig.forceOfflineMode = true;
  });

  testWidgets('Full UI navigation smoke test (List, Detail tabs, AI screen)',
      (WidgetTester tester) async {
    await tester.pumpWidget(const UniManagerApp());
    expect(find.byType(UniManagerApp), findsOneWidget);
    expect(find.byType(UniManagerLogo), findsOneWidget);

    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    expect(find.text('Gestion des Étudiants'), findsOneWidget);

    // Ouvrir une fiche étudiant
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
}
