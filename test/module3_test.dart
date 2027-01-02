import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unimanager/main.dart';
import 'package:unimanager/models/course_schedule_models.dart';
import 'package:unimanager/screens/login_screen.dart';
import 'package:unimanager/screens/module3/drag_drop_schedule_sheet.dart';
import 'package:unimanager/screens/module3/room_architecture_view.dart';
import 'package:unimanager/screens/module3/timetable_module_screen.dart';
import 'package:unimanager/services/api_config.dart';
import 'package:unimanager/services/auth_repository.dart';
import 'package:unimanager/services/course_schedule_repository.dart';
import 'package:unimanager/services/timetable_export_helper.dart';
import 'package:unimanager/services/user_session_controller.dart';

void main() {
  setUpAll(() {
    ApiConfig.forceOfflineMode = true;
  });

  testWidgets('Module 3 UI navigation & tabs smoke test',
      (WidgetTester tester) async {
    AuthRepository().logout();
    await tester.pumpWidget(const UniManagerApp());
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    if (find.byType(LoginScreen).evaluate().isNotEmpty) {
      await tester.enterText(find.byType(TextFormField).at(0), 'admin@unimanager.edu');
      await tester.enterText(find.byType(TextFormField).at(1), 'Admin@2026');
      await tester.ensureVisible(find.text('Se connecter'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Se connecter'));
      await tester.pumpAndSettle();
    }

    // Naviguer vers l'onglet Planning (Module 3)
    await tester.tap(find.text('Planning'));
    await tester.pumpAndSettle();

    expect(find.byType(TimetableModuleScreen), findsOneWidget);
    expect(find.text('Cours & Emploi du temps'), findsOneWidget);

    // Basculer sur les 4 onglets du Module 3
    await tester.tap(find.text('Matières'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(CustomScrollView).first, const Offset(0, -150));
    await tester.pumpAndSettle();
    expect(find.text('GL301'), findsOneWidget);

    await tester.tap(find.text('Cours'));
    await tester.pumpAndSettle();
    expect(find.text('Dr. Nadia Benjelloun'), findsWidgets);

    await tester.tap(find.text('Salles'));
    await tester.pumpAndSettle();
    expect(find.byType(RoomArchitectureView), findsOneWidget);
    expect(find.text('Plan Architecture'), findsOneWidget);
    expect(find.text('ADMINISTRATION & DIRECTION CENTRALE'), findsOneWidget);
    expect(find.text('Dispos / Heure'), findsOneWidget);
    expect(find.text('Salle A101'), findsOneWidget);

    await tester.tap(find.text('Dispos / Heure'));
    await tester.pumpAndSettle();
    expect(find.text('A101'), findsOneWidget);

    // Ouvrir le préparateur Drag & Drop
    await tester.tap(find.byTooltip('Préparation Drag & Drop'));
    await tester.pumpAndSettle();
    expect(find.byType(DragDropScheduleSheet), findsOneWidget);
    expect(find.text('Préparation Emploi (Drag & Drop)'), findsOneWidget);
  });

  test('Module 3 CDC rules - time ordering, room/teacher/class conflict & assisted planning',
      () async {
    final repo = CourseScheduleRepository();
    final testDate = DateTime(2026, 12, 22);

    // 1. Règle CDC : L'heure de fin doit être postérieure à l'heure de début
    final invalidTimeSession = ScheduleSessionModel(
      id: 'ses_bad_time',
      matiereId: 'sub_gl301',
      classe: 'L3-GL-B',
      enseignantNom: 'Pr. Test Temps',
      salleId: 'room_a101',
      date: testDate,
      heureDebut: '14:00',
      heureFin: '12:00',
    );
    expect(
      () => repo.addSession(invalidTimeSession),
      throwsA(isA<Exception>()),
    );

    // 2. Créer une séance valide
    final validSession = ScheduleSessionModel(
      id: 'ses_valid_test',
      matiereId: 'sub_gl301',
      classe: 'L3-GL-B',
      groupe: 'Classe entière',
      enseignantNom: 'Dr. Test Conflit',
      salleId: 'room_a101',
      date: testDate,
      heureDebut: '08:30',
      heureFin: '10:30',
    );
    await repo.addSession(validSession);

    // 3. Règle CDC : Une salle ne peut accueillir qu'une séance à la fois
    final roomConflict = ScheduleSessionModel(
      id: 'ses_room_conflict',
      matiereId: 'sub_gl302',
      classe: 'M1-DS',
      enseignantNom: 'Pr. Autre Enseignant',
      salleId: 'room_a101',
      date: testDate,
      heureDebut: '09:30',
      heureFin: '11:30',
    );
    expect(
      () => repo.addSession(roomConflict),
      throwsA(isA<Exception>()),
    );

    // 4. Conflit d'enseignant sur un autre créneau qui chevauche
    final teacherConflict = ScheduleSessionModel(
      id: 'ses_teacher_conflict',
      matiereId: 'sub_gl302',
      classe: 'M1-DS',
      enseignantNom: 'Dr. Test Conflit',
      salleId: 'room_td204',
      date: testDate,
      heureDebut: '09:00',
      heureFin: '11:00',
    );
    expect(
      () => repo.addSession(teacherConflict),
      throwsA(isA<Exception>()),
    );

    // 5. Génération assistée sans conflit
    final generated = await repo.generateAssistedSchedule(
      startDate: DateTime(2027, 1, 4),
      endDate: DateTime(2027, 1, 8),
      courseIds: ['crs_01', 'crs_03'],
      dryRun: true,
    );
    expect(generated['generatedCount'], equals(2));
    expect(generated['unplacedCount'], equals(0));

    await repo.deleteSession('ses_valid_test');
  });

  test('Module 3 room hourly availability & teacher/class PDF/CSV export',
      () async {
    final repo = CourseScheduleRepository();
    final teacherSessions = repo.getSessionsForExport(
      isTeacher: true,
      target: 'Dr. Nadia Benjelloun',
    );
    expect(teacherSessions, isNotEmpty);

    final classSessions = repo.getSessionsForExport(
      isTeacher: false,
      target: 'L3-GL-A',
    );
    expect(classSessions, isNotEmpty);

    final pdfBytes = await TimetableExportHelper.generatePdfBytes(
      scopeLabel: 'Enseignant',
      targetName: 'Dr. Nadia Benjelloun',
      sessions: teacherSessions,
    );
    expect(pdfBytes.length, greaterThan(500));

    final csvBytes = TimetableExportHelper.generateCsvBytes(classSessions);
    final csvStr = utf8.decode(csvBytes);
    expect(csvStr.contains('L3-GL-A'), isTrue);
    expect(csvStr.contains('GL301'), isTrue);

    final occ = repo.getRoomOccupationAt(
      teacherSessions.first.salleId,
      teacherSessions.first.date,
      teacherSessions.first.heureDebut,
      teacherSessions.first.heureFin,
    );
    expect(occ, isNotNull);
  });

  test('Module 3 CDC 1.2 roles & permissions matrix', () {
    final session = UserSessionController();

    session.setRole(UserRole.administrateur);
    expect(session.canManageSubjectsAndRooms, isTrue);
    expect(session.canManageCoursesAndSchedule, isTrue);
    expect(session.canViewConflictsAndGenerate, isTrue);
    expect(session.canExportTeacher, isTrue);
    expect(session.canExportClass, isTrue);

    session.setRole(UserRole.responsablePedagogique);
    expect(session.canManageSubjectsAndRooms, isFalse);
    expect(session.canManageCoursesAndSchedule, isTrue);
    expect(session.canViewConflictsAndGenerate, isTrue);
    expect(session.canViewSubjects, isTrue);

    session.setRole(UserRole.enseignant);
    expect(session.canManageSubjectsAndRooms, isFalse);
    expect(session.canManageCoursesAndSchedule, isFalse);
    expect(session.canViewConflictsAndGenerate, isFalse);
    expect(session.canViewSubjects, isFalse);
    expect(session.canViewRooms, isTrue);
    expect(session.canExportTeacher, isTrue);
    expect(session.canExportClass, isFalse);

    session.setRole(UserRole.etudiant);
    expect(session.canManageSubjectsAndRooms, isFalse);
    expect(session.canManageCoursesAndSchedule, isFalse);
    expect(session.canViewSubjects, isFalse);
    expect(session.canViewCourses, isFalse);
    expect(session.canViewRooms, isFalse);
    expect(session.canExportTeacher, isFalse);
    expect(session.canExportClass, isTrue);

    // Restaurer le rôle par défaut
    session.setRole(UserRole.administrateur);
  });

  testWidgets('Module 3 UI adapts tabs and actions to active user role',
      (WidgetTester tester) async {
    final session = UserSessionController();
    AuthRepository().logout();

    await tester.pumpWidget(const UniManagerApp());
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    if (find.byType(LoginScreen).evaluate().isNotEmpty) {
      await tester.enterText(find.byType(TextFormField).at(0), 'admin@unimanager.edu');
      await tester.enterText(find.byType(TextFormField).at(1), 'Admin@2026');
      await tester.ensureVisible(find.text('Se connecter'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Se connecter'));
      await tester.pumpAndSettle();
    }

    await tester.tap(find.text('Planning'));
    await tester.pumpAndSettle();

    session.setRole(UserRole.etudiant);
    await tester.pumpAndSettle();

    // L'étudiant voit uniquement 'Mon Emploi' et aucun onglet Matières/Salles/Enseignants ni bouton de création
    expect(find.text('Mon Emploi'), findsWidgets);
    expect(find.text('Matières'), findsNothing);
    expect(find.text('Salles'), findsNothing);
    expect(find.text('Enseignants'), findsNothing);
    expect(find.text('Nouvelle séance'), findsNothing);

    // Basculer en Enseignant : voit Mes Séances, Mes Cours & Salles (lecture seule), pas Matières
    session.setRole(UserRole.enseignant);
    await tester.pumpAndSettle();
    expect(find.text('Mes Séances'), findsWidgets);
    expect(find.text('Mes Cours'), findsOneWidget);
    expect(find.text('Salles'), findsOneWidget);
    expect(find.text('Matières'), findsNothing);
    expect(find.text('Nouvelle séance'), findsNothing);

    session.setRole(UserRole.administrateur);
    await tester.pumpAndSettle();
  });

  test('All student and teacher accounts exist in AuthRepository', () {
    final auth = AuthRepository();
    expect(auth.studentUsersCount, greaterThanOrEqualTo(6));
    expect(
      auth.users.any((u) => u.email == 'karim.elamrani@unimanager.edu'),
      isTrue,
    );
    expect(
      auth.users.any((u) => u.email == 'nadia.bensalem@unimanager.edu'),
      isTrue,
    );
    expect(
      auth.users.any((u) => u.email == 'rami.bouazizi@unimanager.edu'),
      isTrue,
    );
  });

  test('autoResolveConflicts resolves room and schedule conflicts automatically', () async {
    final repo = CourseScheduleRepository();
    await repo.autoResolveConflicts();
    expect(repo.detectAllConflicts(), isEmpty);
  });
}
