import 'package:flutter/foundation.dart';
import '../models/reclamation_model.dart';
import 'api_config.dart';
import 'reclamation_api_service.dart';
import 'user_session_controller.dart';

class ReclamationRepository extends ChangeNotifier {
  static final ReclamationRepository _instance = ReclamationRepository._internal();
  factory ReclamationRepository() => _instance;
  ReclamationRepository._internal();

  final ReclamationApiService _api = ReclamationApiService();
  final List<ReclamationModel> _items = [];
  final List<ReclamationNotificationModel> _notifications = [];

  String get userId {
    final session = UserSessionController();
    if (session.isStudentOnly) return session.studentId;
    if (session.isTeacherOnly) return session.teacherName;
    return 'admin-1';
  }

  String get role => UserSessionController().role.headerValue;

  String get userName => UserSessionController().activeDisplayName;

  List<ReclamationModel> get items => List.unmodifiable(_items);
  List<ReclamationNotificationModel> get notifications => List.unmodifiable(_notifications);

  Future<void> sync() async {
    if (!ApiConfig.isOnline) return;
    try {
      _items
        ..clear()
        ..addAll(await _api.search(userId: userId, role: role));
      _notifications
        ..clear()
        ..addAll(await _api.notifications(userId: userId));
      notifyListeners();
    } catch (e) {
      debugPrint('Mode hors-ligne / Erreur réclamations: $e');
    }
  }

  void seedIfEmpty() {
    if (_items.isNotEmpty) return;
    final now = DateTime.now();
    _items.addAll([
      ReclamationModel(
        id: 'seed-1', reference: 'REC-2026-DEMO001', objet: 'Erreur de note en Architecture',
        category: ReclamationCategory.NOTES, description: 'La note du contrôle final ne correspond pas à la copie corrigée.',
        requesterId: userId, requesterName: userName, priority: ReclamationPriority.HAUTE,
        status: ReclamationStatus.EN_COURS, dateCreation: now.subtract(const Duration(days: 2)),
      ),
      ReclamationModel(
        id: 'seed-2', reference: 'REC-2026-DEMO002', objet: 'Absence injustifiée',
        category: ReclamationCategory.ABSENCES, description: 'Demande de vérification de la présence du 18/12.',
        requesterId: userId, requesterName: userName, priority: ReclamationPriority.NORMALE,
        status: ReclamationStatus.EN_ATTENTE, dateCreation: now.subtract(const Duration(hours: 8)),
      ),
    ]);
  }

  Future<void> create(ReclamationModel model) async {
    if (ApiConfig.isOnline) {
      final created = await _api.create(model, userId: userId, role: role);
      _items.removeWhere((item) => item.id == created.id);
      _items.insert(0, created);
    } else {
      _items.insert(0, model);
    }
    notifyListeners();
  }
}
