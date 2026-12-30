import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unimanager/models/course_schedule_models.dart';
import 'package:unimanager/models/module5_models.dart';
import 'package:unimanager/models/notes_absences_models.dart';
import 'package:unimanager/screens/module4/notes_absences_screen.dart';
import 'package:unimanager/services/api_config.dart';
import 'package:unimanager/services/auth_repository.dart';
import 'package:unimanager/services/course_schedule_repository.dart';
import 'package:unimanager/services/notes_absences_repository.dart';
import 'package:unimanager/services/student_repository.dart';
import 'package:unimanager/services/teacher_repository.dart';
import 'package:unimanager/services/user_session_controller.dart';

void main() {
  setUpAll(() {
    ApiConfig.forceOfflineMode = true;
  });

  testWidgets('Module 4 Notes & Absences screen smoke test',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: NotesAbsencesScreen()));
    await tester.pumpAndSettle();

    expect(find.byType(NotesAbsencesScreen), findsOneWidget);
    expect(find.text('Notes, Moyennes & Absences'), findsOneWidget);
    expect(find.text('Notes & Relevés'), findsOneWidget);
    expect(find.text('Absences & Appel'), findsOneWidget);

    await tester.tap(find.text('Absences & Appel'));
    await tester.pumpAndSettle();
    expect(find.text('Appel depuis Planning (M3)'), findsOneWidget);

    await tester.tap(find.text('Classements'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tableau de bord'));
    await tester.pumpAndSettle();
    expect(find.text('Alertes moyennes (< 10/20)'), findsOneWidget);
  });

  test('Cross-module sync: M4->M1, M2->M3, M3 Room<->Session, M5->M1',
      () async {
    final studentRepo = StudentRepository();
    final teacherRepo = TeacherRepository();
    final scheduleRepo = CourseScheduleRepository();
    final notesRepo = NotesAbsencesRepository();
    final authRepo = AuthRepository();

    // 1. M5 Filiere syncs with M1 availableFilieres
    await authRepo.login('admin@unimanager.edu', 'Admin@2026');
    await authRepo.createFiliere(const Filiere(
      id: '',
      code: 'ROBOT',
      nom: 'Robotique & Embarqué',
      departement: 'Génie Électrique',
      dureeAnnees: 3,
    ));
    expect(
      studentRepo.availableFilieres,
      contains('Robotique & Embarqué'),
    );
    authRepo.logout();

    // 2. M2 Teachers appear in M3 availableTeachers + unavailability conflict triggers
    expect(
      scheduleRepo.availableTeachers.any((t) => t.contains('Nadia Ben Salem')),
      isTrue,
    );
    final tch01 = teacherRepo.getById('tch_01')!;
    // tch_01 a Vendredi_15:15-16:45 indisponible dans les données seed
    final friday = DateTime(2026, 12, 18); // Vendredi
    final conflictMsgs = scheduleRepo.checkCandidateConflicts(
      ScheduleSessionModel(
        id: 'ses_sync_check',
        matiereId: 'sub_gl301',
        classe: 'L3-GL-A',
        enseignantId: tch01.id,
        enseignantNom: tch01.displayName,
        salleId: 'room_b12',
        date: friday,
        heureDebut: '15:15',
        heureFin: '16:45',
      ),
    );
    expect(
      conflictMsgs.any((m) => m.contains('Module Enseignants')),
      isTrue,
    );

    // 3. M3 Room cannot be marked unavailable while active upcoming sessions use it
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    final upcomingRoom = scheduleRepo.rooms.firstWhere((r) => r.disponible);
    final upcomingSession = ScheduleSessionModel(
      id: 'ses_sync_upcoming',
      matiereId: 'sub_gl301',
      classe: 'M1-DS',
      enseignantNom: 'Pr. Amine Chraibi',
      salleId: upcomingRoom.id,
      salleNom: upcomingRoom.nom,
      date: tomorrow,
      heureDebut: '08:30',
      heureFin: '10:30',
    );
    await scheduleRepo.addSession(upcomingSession);
    expect(
      () => scheduleRepo.updateRoom(upcomingRoom.copyWith(disponible: false)),
      throwsA(isA<Exception>()),
    );

    // 4. M4 Roll call uses M3 session + publishes notes to M1 student history
    final student = studentRepo.activeDirectoryStudents.first;
    final initialAbsCount = notesRepo.absences.length;
    await notesRepo.recordSessionRollCall(
      session: upcomingSession,
      absentStudents: [student],
    );
    expect(notesRepo.absences.length, greaterThanOrEqualTo(initialAbsCount));

    await notesRepo.addNote(NoteRecordModel(
      id: 'note_sync_test',
      studentId: student.id,
      studentNom: student.nomComplet,
      matiereCode: 'TEST301',
      matiereNom: 'Qualité Logicielle',
      classe: student.classe,
      valeur: 16.0,
      coefficient: 2.0,
      date: DateTime.now(),
    ));
    await notesRepo.publishAnnualResultToStudent(student,
        academicYear: '2026-2027');
    final refreshedStudent = studentRepo.getById(student.id)!;
    expect(
      refreshedStudent.historique.any((h) => h.academicYear == '2026-2027'),
      isTrue,
    );

    // 5. Enseignant ne voit que ses propres matières/séances et ne gère pas les autres
    final sessionCtrl = UserSessionController();
    sessionCtrl.setTeacherDemoIdentity('Chaima Mansour');
    sessionCtrl.setRole(UserRole.enseignant);
    final chaimaSubjects = scheduleRepo.subjectsForTeacher('Chaima Mansour');
    final chaimaSessions = scheduleRepo.sessionsForTeacher('Chaima Mansour');
    expect(chaimaSubjects.map((s) => s.code), contains('GL303'));
    expect(chaimaSubjects.map((s) => s.code), isNot(contains('IAD401')));
    expect(chaimaSessions.every((s) => s.enseignantNom.contains('Chaima Mansour')), isTrue);

    // 6. Étudiant : classement classe + fac sans exposer les autres étudiants
    final summary = notesRepo.getStudentRankingSummary(student);
    expect(summary.classRank, greaterThanOrEqualTo(1));
    expect(summary.classTotal, greaterThanOrEqualTo(1));
    expect(summary.facultyRank, greaterThanOrEqualTo(1));
    expect(summary.facultyTotal, greaterThanOrEqualTo(summary.classTotal));

    sessionCtrl.setRole(UserRole.administrateur);
  });

  testWidgets('Student dashboard and rankings hide other students',
      (WidgetTester tester) async {
    final sessionCtrl = UserSessionController();
    sessionCtrl.setStudentDemoIdentity(
      id: 'std_01',
      name: 'Yasmine Benali',
      classe: 'L3-GL-A',
    );
    sessionCtrl.setRole(UserRole.etudiant);

    await tester.pumpWidget(const MaterialApp(home: NotesAbsencesScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Classements'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Classement dans ma classe'), findsOneWidget);
    expect(find.textContaining('Classement dans toute la fac'), findsOneWidget);
    expect(find.text('Karim El Amrani'), findsNothing);
    expect(find.text('Salma Tazi'), findsNothing);

    await tester.tap(find.text('Tableau de bord'));
    await tester.pumpAndSettle();
    expect(find.text('Mon classement'), findsOneWidget);
    expect(find.text('Dans toute la fac'), findsOneWidget);
    expect(find.text('Mes alertes personnelles'), findsOneWidget);
    expect(find.textContaining('Karim El Amrani'), findsNothing);
    expect(find.textContaining('Salma Tazi'), findsNothing);

    sessionCtrl.setRole(UserRole.administrateur);
  });
}
