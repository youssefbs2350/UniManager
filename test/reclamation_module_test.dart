import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unimanager/models/reclamation_model.dart';
import 'package:unimanager/screens/reclamation_module_screen.dart';
import 'package:unimanager/services/api_config.dart';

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
}
