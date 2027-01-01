import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unimanager/main.dart';
import 'package:unimanager/models/teacher_model.dart';
import 'package:unimanager/screens/login_screen.dart';
import 'package:unimanager/screens/teacher_analytics_screen.dart';
import 'package:unimanager/screens/teacher_detail_screen.dart';
import 'package:unimanager/screens/teacher_list_screen.dart';
import 'package:unimanager/services/api_config.dart';
import 'package:unimanager/services/auth_repository.dart';
import 'package:unimanager/services/teacher_repository.dart';

void main() {
  setUpAll(() {
    ApiConfig.forceOfflineMode = true;
  });

  testWidgets('Teacher module navigation & advanced screens smoke test',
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

    // Aller vers l'onglet Enseignants
    await tester.tap(find.text('Enseignants'));
    await tester.pumpAndSettle();
    expect(find.byType(TeacherListScreen), findsOneWidget);
    expect(find.text('Gestion des Enseignants'), findsOneWidget);

    // Ouvrir le Radar Conflits & Charges (Fonctionnalité avancée 1)
    await tester.tap(find.text('Radar Conflits'));
    await tester.pumpAndSettle();
    expect(find.byType(TeacherAnalyticsScreen), findsOneWidget);
    expect(find.text('Conflits détectés automatiquement'), findsOneWidget);

    // Ouvrir Affectation Intelligente (Fonctionnalité avancée 2)
    await tester.tap(find.text('Affectation IA'));
    await tester.pumpAndSettle();
    expect(find.text('Affectation Intelligente'), findsOneWidget);
    expect(find.text('Enseignants recommandés'), findsOneWidget);

    // Fermer la modal puis revenir à la liste
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Ouvrir la fiche d'un enseignant
    await tester.scrollUntilVisible(
      find.text('Pr. Nadia Ben Salem'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Pr. Nadia Ben Salem'));
    await tester.pumpAndSettle();
    expect(find.byType(TeacherDetailScreen), findsOneWidget);

    // Parcourir les 4 onglets
    await tester.tap(find.text('Charges & Cours'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Disponibilités'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Documents'));
    await tester.pumpAndSettle();
  });

  test('Teacher rules, conflict radar & smart recommendation engine', () async {
    final repo = TeacherRepository();

    // 1. Matricule structuré
    final mat = repo.generateNextMatricule(
        'Génie Logiciel', TeacherContractType.permanent);
    expect(mat.startsWith('ENS_GL_PERM_'), isTrue);

    // 2. Détection de conflits sur les données seed (surcharge, indispo, salle)
    final initialConflicts = repo.detectAllConflicts();
    expect(
      initialConflicts
          .any((c) => c.type == TeacherConflictType.surchargeHoraire),
      isTrue,
    );
    expect(
      initialConflicts
          .any((c) => c.type == TeacherConflictType.indisponibilite),
      isTrue,
    );
    expect(
      initialConflicts.any((c) => c.type == TeacherConflictType.conflitSalle),
      isTrue,
    );

    // 3. Rejet motif manquant pour statut En congé
    final invalidTeacher = Teacher(
      id: 'tch_test_invalid',
      matricule: '',
      nom: 'Test',
      prenom: 'SansMotif',
      dateNaissance: DateTime(1985, 1, 1),
      email: 'sans.motif@unimanager.edu',
      telephone: '00000000',
      departement: 'Génie Logiciel',
      statut: TeacherStatus.en_conge,
      statusReason: '',
    );
    expect(
      () => repo.addTeacher(invalidTeacher),
      throwsA(isA<Exception>()),
    );

    // 4. Ajout valide + historisation matricule sur changement de contrat
    final teacher = Teacher(
      id: 'tch_test_ok',
      matricule: '',
      nom: 'Ziani',
      prenom: 'Amine',
      dateNaissance: DateTime(1987, 5, 10),
      email: 'amine.ziani@unimanager.edu',
      telephone: '+216 20 111 222',
      departement: 'Génie Logiciel',
      contractType: TeacherContractType.vacataire,
      grade: TeacherGrade.maitre_assistant,
      specialites: ['Architecture Logicielle'],
      maxWeeklyHours: 12.0,
    );
    await repo.addTeacher(teacher);
    final created = repo.getById('tch_test_ok')!;
    final oldMat = created.matricule;
    expect(oldMat.startsWith('ENS_GL_VAC_'), isTrue);

    await repo.updateTeacher(
      created.copyWith(contractType: TeacherContractType.permanent),
    );
    final updated = repo.getById('tch_test_ok')!;
    expect(updated.matricule.startsWith('ENS_GL_PERM_'), isTrue);
    expect(updated.matriculeHistory, contains(oldMat));

    // 5. Affectation Intelligente recommande un enseignant pertinent sans conflit
    final recs = repo.recommendTeachers(
      departement: 'Génie Logiciel',
      keyword: 'Architecture',
      day: 'Samedi',
      timeSlot: '10:15-11:45',
      weeklyHours: 3.0,
    );
    expect(recs, isNotEmpty);
    expect(recs.first.hasHardConflict, isFalse);
    expect(recs.first.score, greaterThanOrEqualTo(60));

    // Nettoyage
    await repo.deleteTeacher('tch_test_ok');
  });

  test('TeacherRepository autoResolveConflicts clears radar conflicts', () async {
    final repo = TeacherRepository();
    await repo.autoResolveConflicts();
    expect(repo.detectAllConflicts(), isEmpty);
  });
}
