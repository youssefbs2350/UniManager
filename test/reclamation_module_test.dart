import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unimanager/models/reclamation_model.dart';
import 'package:unimanager/screens/reclamation_module_screen.dart';
import 'package:unimanager/services/api_config.dart';
import 'package:unimanager/services/user_session_controller.dart';

void main() {
  setUpAll(() {
    ApiConfig.forceOfflineMode = true;
  });

  testWidgets('Module 6 navigation and requester/staff interface smoke test',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: ReclamationModuleScreen()));
    await tester.pumpAndSettle();

    expect(find.byType(ReclamationModuleScreen), findsOneWidget);
    expect(find.text('Gestion des Réclamations'), findsOneWidget);
    expect(find.text('Mes réclamations'), findsOneWidget);
    expect(find.text('Traitement'), findsOneWidget);
  });

  testWidgets('Student reclamation creation scopes to own class and subjects',
      (WidgetTester tester) async {
    final session = UserSessionController();
    session.setStudentDemoIdentity(
      id: 'std_01',
      name: 'Yasmine Benali',
      classe: 'L3-GL-A',
    );
    session.setRole(UserRole.etudiant);

    await tester.pumpWidget(const MaterialApp(home: ReclamationModuleScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Traitement'), findsNothing);

    await tester.tap(find.text('Nouvelle réclamation'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Classe : L3-GL-A'), findsOneWidget);
    expect(find.text('Note concernée (mes notes)'), findsOneWidget);
    expect(find.text('Machine Learning Avancé'), findsNothing);

    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    session.setRole(UserRole.administrateur);
  });

  test('Complaint JSON parsing maps statuses and categories', () {
    final complaint = ReclamationModel.fromJson({
      'id': 'rec-1',
      'reference': 'REC-2026-TEST',
      'objet': 'Test',
      'category': 'NOTES',
      'description': 'Description',
      'requesterId': 'student-1',
      'requesterName': 'Test',
      'priority': 'HAUTE',
      'status': 'EN_COURS',
      'dateCreation': '2026-12-29T20:00:00Z',
    });

    expect(complaint.category, ReclamationCategory.NOTES);
    expect(complaint.priority, ReclamationPriority.HAUTE);
    expect(complaint.status, ReclamationStatus.EN_COURS);
  });

  testWidgets(
      'Teacher cannot submit NOTES reclamation and sees Traitement tab for own classes',
      (WidgetTester tester) async {
    final session = UserSessionController();
    session.setTeacherDemoIdentity('Dr. Nadia Benjelloun');
    session.setRole(UserRole.enseignant);

    await tester.pumpWidget(const MaterialApp(home: ReclamationModuleScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Traitement'), findsOneWidget);

    await tester.tap(find.text('Nouvelle réclamation'));
    await tester.pumpAndSettle();

    expect(find.text('Note concernée (mes notes)'), findsNothing);
    expect(find.text('NOTES'), findsNothing);
    expect(find.text('Demande à l\'Administration / Scolarité'), findsOneWidget);

    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    session.setRole(UserRole.administrateur);
  });
}
