import 'package:flutter/foundation.dart';
import '../models/teacher_model.dart';
import 'api_config.dart';
import 'course_schedule_repository.dart';
import 'student_api_service.dart';
import 'teacher_api_service.dart';

class DepartmentWorkloadStat {
  final String departement;
  final int teacherCount;
  final double assignedHours;
  final double maxHours;
  final int conflictCount;

  const DepartmentWorkloadStat({
    required this.departement,
    required this.teacherCount,
    required this.assignedHours,
    required this.maxHours,
    required this.conflictCount,
  });

  double get ratio => maxHours > 0 ? assignedHours / maxHours : 0.0;
}

class TeacherRepository extends ChangeNotifier {
  static final TeacherRepository _instance = TeacherRepository._internal();
  factory TeacherRepository() => _instance;

  final TeacherApiService _api = TeacherApiService();

  TeacherRepository._internal() {
    _initSeedData();
    if (ApiConfig.isOnline) {
      syncWithBackend();
    }
  }

  final List<Teacher> _teachers = [];

  List<Teacher> get teachers => List.unmodifiable(_teachers);

  List<Teacher> get activeDirectoryTeachers =>
      _teachers.where((t) => !t.isArchived).toList();

  // --- Statistiques globales (hors archivés) ---

  int get totalCount => activeDirectoryTeachers.length;

  int get activeCount => activeDirectoryTeachers
      .where((t) => t.statut == TeacherStatus.actif)
      .length;

  int get onLeaveCount => activeDirectoryTeachers
      .where((t) => t.statut == TeacherStatus.en_conge)
      .length;

  int get inactiveCount => activeDirectoryTeachers
      .where((t) => t.statut == TeacherStatus.inactif)
      .length;

  int get overloadedCount => activeDirectoryTeachers
      .where((t) => t.isOverloaded)
      .length;

  int get permanentCount => activeDirectoryTeachers
      .where((t) => t.contractType == TeacherContractType.permanent)
      .length;

  int get vacataireCount => activeDirectoryTeachers
      .where((t) => t.contractType == TeacherContractType.vacataire)
      .length;

  double get totalAssignedHours => activeDirectoryTeachers.fold<double>(
      0.0, (sum, t) => sum + t.assignedWeeklyHours);

  double get totalCapacityHours => activeDirectoryTeachers
      .where((t) => t.statut == TeacherStatus.actif)
      .fold<double>(0.0, (sum, t) => sum + t.maxWeeklyHours);

  double get totalOvertimeHours => activeDirectoryTeachers.fold<double>(
      0.0, (sum, t) => sum + t.overtimeHours);

  double get averageOccupancyRate =>
      totalCapacityHours > 0 ? totalAssignedHours / totalCapacityHours : 0.0;

  // --- Référentiels alignés avec le module Étudiants ---

  List<String> get availableDepartements => [
        'Génie Logiciel',
        'Intelligence Artificielle & Data',
        'Systèmes & Réseaux Informatiques',
        'Cybersécurité',
        'Management des SI',
      ];

  List<String> get availableSpecialites => [
        'Architecture Logicielle',
        'Développement Mobile (Flutter)',
        'Spring Boot & Microservices',
        'Bases de Données',
        'Machine Learning',
        'Deep Learning & NLP',
        'Python Data Science',
        'Réseaux TCP/IP',
        'Administration Linux',
        'Cloud & DevOps',
        'Pentesting & Audit',
        'Cryptographie',
        'Gouvernance IT',
        'ERP & BI',
      ];

  List<String> get availableRooms => [
        'Amphi A',
        'Amphi B',
        'Salle B12',
        'Salle C04',
        'Salle D21',
        'Labo GL-1',
        'Labo IA-2',
        'Labo Cyber-1',
        'Labo Réseaux-3',
      ];

  List<String> getClassesForDepartement(String dept) {
    switch (dept) {
      case 'Génie Logiciel':
        return ['L3-GL-A', 'L3-GL-B', 'M1-GL', 'M2-GL', 'ING2-GL'];
      case 'Intelligence Artificielle & Data':
        return ['L3-IA-A', 'M1-DS', 'M2-IA', 'ING3-IA'];
      case 'Systèmes & Réseaux Informatiques':
        return ['L2-SRI', 'L3-SRI-A', 'M1-SRI', 'ING2-SRI'];
      case 'Cybersécurité':
        return ['M1-CYBER', 'M2-CYBER', 'ING3-CYBER'];
      case 'Management des SI':
        return ['L3-MSI', 'M1-MSI', 'M2-MSI'];
      default:
        return ['L1-COMMUN', 'L2-INFO'];
    }
  }

  String resolveDepartementCode(String dept) {
    final lower = dept.toLowerCase();
    if (lower.contains('génie logiciel') || lower.contains('genie logiciel')) {
      return 'GL';
    }
    if (lower.contains('intelligence artificielle') || lower.contains('data')) {
      return 'IAD';
    }
    if (lower.contains('systèmes') || lower.contains('réseaux')) {
      return 'SRI';
    }
    if (lower.contains('cybersécurité') || lower.contains('cybersecurite')) {
      return 'CYB';
    }
    if (lower.contains('management')) {
      return 'MSI';
    }
    final cleaned = dept.replaceAll(RegExp(r'[^A-Za-z0-9]'), '').toUpperCase();
    return cleaned.length >= 3 ? cleaned.substring(0, 3) : cleaned;
  }

  // --- Synchronisation Backend (avec fallback local transparent) ---

  Future<void> syncWithBackend({bool includeArchived = false}) async {
    try {
      final remote = await _api.fetchTeachers(includeArchived: includeArchived);
      _teachers.clear();
      _teachers.addAll(remote);
      notifyListeners();
    } catch (e) {
      debugPrint('Enseignants mode hors-ligne / API indisponible : $e');
    }
  }

  // --- Validations & Génération de matricule ---

  bool isMatriculeUnique(String matricule, {String? excludeTeacherId}) {
    final clean = matricule.trim().toUpperCase();
    return !_teachers.any(
        (t) => t.id != excludeTeacherId && t.matricule.toUpperCase() == clean);
  }

  bool isEmailAvailable(
    String email, {
    String? excludeTeacherId,
    TeacherStatus status = TeacherStatus.actif,
  }) {
    if (status == TeacherStatus.inactif) return true;
    final clean = email.trim().toLowerCase();
    return !_teachers.any((t) =>
        t.id != excludeTeacherId &&
        t.statut != TeacherStatus.inactif &&
        t.email.toLowerCase() == clean);
  }

  /// Génère un matricule structuré : `ENS_<DEPT>_<CONTRAT>_<SEQ>`
  /// Exemple : ENS_GL_PERM_0001
  String generateNextMatricule(
      String departement, TeacherContractType contractType) {
    final deptCode = resolveDepartementCode(departement);
    final typeCode = contractType.shortCode;
    int seq = _teachers.length + 1;
    String candidate;
    do {
      candidate =
          'ENS_${deptCode}_${typeCode}_${seq.toString().padLeft(4, '0')}';
      seq++;
    } while (!isMatriculeUnique(candidate));
    return candidate;
  }

  // --- CRUD Enseignants ---

  Future<void> addTeacher(Teacher teacher) async {
    final generatedMatricule = teacher.matricule.trim().isEmpty
        ? generateNextMatricule(teacher.departement, teacher.contractType)
        : teacher.matricule.trim().toUpperCase();

    if (!isMatriculeUnique(generatedMatricule)) {
      throw Exception('Le matricule $generatedMatricule est déjà attribué.');
    }
    if (!isEmailAvailable(teacher.email, status: teacher.statut)) {
      throw Exception(
          'L\'adresse email ${teacher.email} est déjà associée à un enseignant actif.');
    }
    if (teacher.maxWeeklyHours <= 0) {
      throw Exception(
          'La charge horaire maximale doit être supérieure à 0 heure.');
    }
    if (teacher.statut != TeacherStatus.actif &&
        (teacher.statusReason == null || teacher.statusReason!.trim().isEmpty)) {
      throw Exception(
          'Un motif est obligatoire pour le statut "${teacher.statut.label}".');
    }

    var created = teacher.copyWith(matricule: generatedMatricule);
    if (ApiConfig.isOnline) {
      try {
        created = await _api.createTeacher(created);
      } on ApiBusinessException {
        rethrow;
      } catch (e) {
        debugPrint('Création enseignant locale (API indisponible) : $e');
      }
    }

    _teachers.insert(0, created);
    notifyListeners();
  }

  Future<void> updateTeacher(Teacher teacher) async {
    final index = _teachers.indexWhere((t) => t.id == teacher.id);
    if (index == -1) throw Exception('Enseignant introuvable.');

    final existing = _teachers[index];
    if (!isEmailAvailable(teacher.email,
        excludeTeacherId: teacher.id, status: teacher.statut)) {
      throw Exception(
          'Cette adresse email est déjà utilisée par un autre enseignant actif.');
    }
    if (teacher.maxWeeklyHours <= 0) {
      throw Exception(
          'La charge horaire maximale doit être supérieure à 0 heure.');
    }
    if (teacher.statut != TeacherStatus.actif &&
        (teacher.statusReason == null || teacher.statusReason!.trim().isEmpty)) {
      throw Exception(
          'Un motif est obligatoire pour le statut "${teacher.statut.label}".');
    }

    var toSave = teacher;
    // Historisation du matricule si le département ou le type de contrat change
    if (teacher.departement != existing.departement ||
        teacher.contractType != existing.contractType) {
      final history = List<String>.from(existing.matriculeHistory)
        ..add(existing.matricule);
      toSave = teacher.copyWith(
        matricule:
            generateNextMatricule(teacher.departement, teacher.contractType),
        matriculeHistory: history,
      );
    }

    if (ApiConfig.isOnline) {
      try {
        toSave = await _api.updateTeacher(toSave);
      } on ApiBusinessException {
        rethrow;
      } catch (e) {
        debugPrint('Mise à jour enseignant locale (API indisponible) : $e');
      }
    }

    _teachers[index] = toSave;
    notifyListeners();
  }

  Future<void> updateStatus(
    String id,
    TeacherStatus newStatus, {
    String? reason,
  }) async {
    final index = _teachers.indexWhere((t) => t.id == id);
    if (index == -1) return;

    if (newStatus != TeacherStatus.actif &&
        (reason == null || reason.trim().isEmpty)) {
      throw Exception(
          'Veuillez indiquer le motif pour passer au statut "${newStatus.label}".');
    }

    final current = _teachers[index];
    if (newStatus == TeacherStatus.actif &&
        !isEmailAvailable(current.email,
            excludeTeacherId: current.id, status: newStatus)) {
      throw Exception(
          'Impossible de réactiver : cet email est déjà utilisé par un compte actif.');
    }

    final updated = current.copyWith(
      statut: newStatus,
      statusReason: newStatus == TeacherStatus.actif ? null : reason!.trim(),
      clearStatusReason: newStatus == TeacherStatus.actif,
    );

    await _persistUpdate(index, updated);
  }

  Future<void> toggleArchive(String id, bool archived) async {
    final index = _teachers.indexWhere((t) => t.id == id);
    if (index == -1) return;
    await _persistUpdate(index, _teachers[index].copyWith(isArchived: archived));
  }

  Future<void> deleteTeacher(String id) async {
    if (ApiConfig.isOnline) {
      try {
        await _api.deleteTeacher(id);
      } on ApiBusinessException {
        rethrow;
      } catch (e) {
        debugPrint('Suppression enseignant locale (API indisponible) : $e');
      }
    }
    _teachers.removeWhere((t) => t.id == id);
    notifyListeners();
  }

  Future<void> uploadAvatar(
      String teacherId, Uint8List bytes, String fileName) async {
    final index = _teachers.indexWhere((t) => t.id == teacherId);
    if (index == -1) return;

    String? fileId;
    if (ApiConfig.isOnline) {
      try {
        final uploaded = await _api.uploadFileBytes(
          bytes: bytes,
          fileName: fileName,
          teacherId: teacherId,
          category: 'avatar',
        );
        fileId = uploaded['fileId'];
      } catch (e) {
        debugPrint('Upload photo enseignant locale : $e');
      }
    }

    final updated = _teachers[index].copyWith(
      avatarFileId: fileId,
      avatarBytes: bytes,
    );
    await _persistUpdate(index, updated);
  }

  // --- Documents ---

  Future<void> uploadDocument(
    String teacherId, {
    required String title,
    required String category,
    required Uint8List bytes,
    required String fileName,
  }) async {
    final index = _teachers.indexWhere((t) => t.id == teacherId);
    if (index == -1) return;

    String? fileId;
    if (ApiConfig.isOnline) {
      try {
        final uploaded = await _api.uploadFileBytes(
          bytes: bytes,
          fileName: fileName,
          teacherId: teacherId,
          category: category,
        );
        fileId = uploaded['fileId'];
      } catch (e) {
        debugPrint('Upload document enseignant locale : $e');
      }
    }

    final newDoc = TeacherDocument(
      id: 'tdoc_${DateTime.now().millisecondsSinceEpoch}',
      title: title,
      category: category,
      fileName: fileName,
      fileId: fileId,
      uploadDate: DateTime.now(),
      isVerified: true,
    );

    final docs = List<TeacherDocument>.from(_teachers[index].documents)
      ..add(newDoc);
    await _persistUpdate(index, _teachers[index].copyWith(documents: docs));
  }

  Future<void> deleteDocument(String teacherId, String docId) async {
    final index = _teachers.indexWhere((t) => t.id == teacherId);
    if (index == -1) return;
    final docs = List<TeacherDocument>.from(_teachers[index].documents)
      ..removeWhere((d) => d.id == docId);
    await _persistUpdate(index, _teachers[index].copyWith(documents: docs));
  }

  // --- Gestion des Charges & Cours ---

  Future<void> addAssignment(
      String teacherId, TeacherCourseAssignment assignment) async {
    final index = _teachers.indexWhere((t) => t.id == teacherId);
    if (index == -1) throw Exception('Enseignant introuvable.');

    final list = List<TeacherCourseAssignment>.from(_teachers[index].assignments)
      ..add(assignment);
    await _persistUpdate(index, _teachers[index].copyWith(assignments: list));
  }

  Future<void> removeAssignment(String teacherId, String assignmentId) async {
    final index = _teachers.indexWhere((t) => t.id == teacherId);
    if (index == -1) return;
    final list = List<TeacherCourseAssignment>.from(_teachers[index].assignments)
      ..removeWhere((a) => a.id == assignmentId);
    await _persistUpdate(index, _teachers[index].copyWith(assignments: list));
  }

  // --- Gestion des Disponibilités ---

  Future<void> setAvailability(
    String teacherId,
    String day,
    String timeSlot,
    AvailabilityState state,
  ) async {
    final index = _teachers.indexWhere((t) => t.id == teacherId);
    if (index == -1) return;

    final map = Map<String, AvailabilityState>.from(
        _teachers[index].availabilities);
    map[ScheduleConstants.slotKey(day, timeSlot)] = state;
    await _persistUpdate(index, _teachers[index].copyWith(availabilities: map));
  }

  Future<void> setAllAvailabilities(
      String teacherId, AvailabilityState state) async {
    final index = _teachers.indexWhere((t) => t.id == teacherId);
    if (index == -1) return;

    final map = <String, AvailabilityState>{};
    for (final day in ScheduleConstants.days) {
      for (final slot in ScheduleConstants.timeSlots) {
        map[ScheduleConstants.slotKey(day, slot)] = state;
      }
    }
    await _persistUpdate(index, _teachers[index].copyWith(availabilities: map));
  }

  Future<void> setDayAvailability(
      String teacherId, String day, AvailabilityState state) async {
    final index = _teachers.indexWhere((t) => t.id == teacherId);
    if (index == -1) return;

    final map = Map<String, AvailabilityState>.from(
        _teachers[index].availabilities);
    for (final slot in ScheduleConstants.timeSlots) {
      map[ScheduleConstants.slotKey(day, slot)] = state;
    }
    await _persistUpdate(index, _teachers[index].copyWith(availabilities: map));
  }

  Future<void> _persistUpdate(int index, Teacher updated) async {
    var saved = updated;
    if (ApiConfig.isOnline) {
      try {
        saved = await _api.updateTeacher(saved);
      } on ApiBusinessException {
        rethrow;
      } catch (e) {
        debugPrint('Mise à jour locale enseignant (API indisponible) : $e');
      }
    }
    _teachers[index] = saved;
    notifyListeners();
  }

  Teacher? getById(String id) {
    try {
      return _teachers.firstWhere((t) => t.id == id);
    } catch (_) {
      return null;
    }
  }

  // --- Recherche & Filtrage ---

  List<Teacher> filterTeachers({
    String query = '',
    TeacherStatus? statusFilter,
    TeacherContractType? contractFilter,
    String? departementFilter,
    bool onlyOverloaded = false,
    bool onlyWithConflicts = false,
    bool showArchived = false,
    String sortBy = 'name_asc',
  }) {
    var result = _teachers.where((t) => t.isArchived == showArchived).toList();

    if (query.trim().isNotEmpty) {
      final q = query.toLowerCase().trim();
      result = result.where((t) {
        final matchSpeciality =
            t.specialites.any((s) => s.toLowerCase().contains(q));
        final matchSubject = t.assignments.any((a) =>
            a.subjectName.toLowerCase().contains(q) ||
            a.subjectCode.toLowerCase().contains(q) ||
            a.className.toLowerCase().contains(q));
        return t.nom.toLowerCase().contains(q) ||
            t.prenom.toLowerCase().contains(q) ||
            t.matricule.toLowerCase().contains(q) ||
            t.email.toLowerCase().contains(q) ||
            t.departement.toLowerCase().contains(q) ||
            t.grade.label.toLowerCase().contains(q) ||
            matchSpeciality ||
            matchSubject;
      }).toList();
    }

    if (statusFilter != null) {
      result = result.where((t) => t.statut == statusFilter).toList();
    }
    if (contractFilter != null) {
      result = result.where((t) => t.contractType == contractFilter).toList();
    }
    if (departementFilter != null &&
        departementFilter.isNotEmpty &&
        departementFilter != 'Tous') {
      result =
          result.where((t) => t.departement == departementFilter).toList();
    }
    if (onlyOverloaded) {
      result = result.where((t) => t.isOverloaded).toList();
    }
    if (onlyWithConflicts) {
      result = result.where((t) => t.hasConflicts).toList();
    }

    switch (sortBy) {
      case 'name_asc':
        result.sort((a, b) => a.nom.compareTo(b.nom));
        break;
      case 'name_desc':
        result.sort((a, b) => b.nom.compareTo(a.nom));
        break;
      case 'workload_desc':
        result.sort((a, b) => b.workloadRatio.compareTo(a.workloadRatio));
        break;
      case 'workload_asc':
        result.sort((a, b) => a.workloadRatio.compareTo(b.workloadRatio));
        break;
      case 'matricule':
        result.sort((a, b) => a.matricule.compareTo(b.matricule));
        break;
    }

    return result;
  }

  // --- FONCTIONNALITÉ AVANCÉE 1 : Radar global des conflits & équilibre des charges ---

  /// Détecte tous les conflits (individuels + conflits de salle inter-enseignants)
  List<TeacherConflict> detectAllConflicts() {
    final List<TeacherConflict> all = [];
    final active = activeDirectoryTeachers;

    // 1. Conflits internes (chevauchement, indispo, surcharge)
    for (final t in active) {
      all.addAll(t.internalConflicts);
    }

    // 2. Conflits de salle partagée entre plusieurs enseignants
    final Map<String, List<({Teacher teacher, TeacherCourseAssignment course})>>
        roomSlots = {};
    for (final t in active) {
      for (final a in t.assignments) {
        if (a.room.trim().isEmpty) continue;
        final key =
            '${a.day}_${a.timeSlot}_${a.room.trim().toLowerCase()}';
        roomSlots.putIfAbsent(key, () => []).add((teacher: t, course: a));
      }
    }

    roomSlots.forEach((_, entries) {
      if (entries.length > 1) {
        final first = entries.first;
        for (int i = 1; i < entries.length; i++) {
          final other = entries[i];
          if (other.teacher.id != first.teacher.id) {
            all.add(
              TeacherConflict(
                type: TeacherConflictType.conflitSalle,
                severity: ConflictSeverity.critique,
                teacherId: first.teacher.id,
                teacherName: first.teacher.nomComplet,
                secondaryTeacherName: other.teacher.nomComplet,
                day: first.course.day,
                timeSlot: first.course.timeSlot,
                room: first.course.room,
                message:
                    'Salle ${first.course.room} réservée simultanément (${first.course.day} ${first.course.timeSlot}) par ${first.teacher.nomComplet} (${first.course.className}) et ${other.teacher.nomComplet} (${other.course.className}).',
              ),
            );
          }
        }
      }
    });

    // Trier : critiques d'abord
    all.sort((a, b) => a.severity.index.compareTo(b.severity.index));
    return all;
  }

  /// Vérifie si une salle est déjà occupée sur un créneau donné
  TeacherCourseAssignment? findRoomConflict({
    required String day,
    required String timeSlot,
    required String room,
    String? excludeAssignmentId,
  }) {
    final cleanRoom = room.trim().toLowerCase();
    if (cleanRoom.isEmpty) return null;
    for (final t in activeDirectoryTeachers) {
      for (final a in t.assignments) {
        if (a.id == excludeAssignmentId) continue;
        if (a.day == day &&
            a.timeSlot == timeSlot &&
            a.room.trim().toLowerCase() == cleanRoom) {
          return a;
        }
      }
    }
    return null;
  }

  /// Résout automatiquement les conflits détectés par le Radar (salles, chevauchements, indisponibilités)
  Future<Map<String, dynamic>> autoResolveConflicts() async {
    int resolvedCount = 0;
    final details = <String>[];
    final scheduleRepo = CourseScheduleRepository();
    final roomPool = <String>{
      ...scheduleRepo.rooms
          .where((r) => !r.archived && r.disponible)
          .map((r) => r.nom),
      'Amphi A',
      'Amphi B',
      'Salle A101',
      'Salle A102',
      'Salle B12',
      'Labo GL-1',
      'Labo IA-2',
    }.toList();

    for (int pass = 0; pass < 25; pass++) {
      final conflicts = detectAllConflicts();
      if (conflicts.isEmpty) break;

      bool changed = false;

      for (final conflict in conflicts) {
        if (conflict.type == TeacherConflictType.conflitSalle) {
          final secondaryName = conflict.secondaryTeacherName;
          final targetTeacher = activeDirectoryTeachers
              .where((t) =>
                  (secondaryName != null && t.nomComplet == secondaryName) ||
                  t.id == conflict.teacherId)
              .firstOrNull;
          if (targetTeacher == null) continue;

          final targetAssign = targetTeacher.assignments
              .where((a) =>
                  a.day == conflict.day &&
                  a.timeSlot == conflict.timeSlot &&
                  a.room.trim().toLowerCase() ==
                      (conflict.room ?? '').trim().toLowerCase())
              .firstOrNull;
          if (targetAssign == null) continue;

          final freeRoom = roomPool
              .where((r) =>
                  r.toLowerCase() != targetAssign.room.toLowerCase() &&
                  findRoomConflict(
                        day: targetAssign.day,
                        timeSlot: targetAssign.timeSlot,
                        room: r,
                        excludeAssignmentId: targetAssign.id,
                      ) ==
                      null)
              .firstOrNull;

          if (freeRoom != null) {
            final updatedAssign = TeacherCourseAssignment(
              id: targetAssign.id,
              subjectCode: targetAssign.subjectCode,
              subjectName: targetAssign.subjectName,
              sessionType: targetAssign.sessionType,
              filiere: targetAssign.filiere,
              className: targetAssign.className,
              day: targetAssign.day,
              timeSlot: targetAssign.timeSlot,
              room: freeRoom,
              weeklyHours: targetAssign.weeklyHours,
              semester: targetAssign.semester,
            );
            final updatedList = targetTeacher.assignments
                .map((a) => a.id == targetAssign.id ? updatedAssign : a)
                .toList();
            await updateTeacher(targetTeacher.copyWith(assignments: updatedList));
            resolvedCount++;
            details.add(
                '${targetTeacher.nomComplet} (${targetAssign.subjectCode}) : salle ${targetAssign.room} → $freeRoom');
            changed = true;
            break;
          }
        }

        if (conflict.type == TeacherConflictType.chevauchementHoraire ||
            conflict.type == TeacherConflictType.indisponibilite ||
            conflict.type == TeacherConflictType.surchargeHoraire) {
          final teacher = activeDirectoryTeachers
              .where((t) => t.id == conflict.teacherId)
              .firstOrNull;
          if (teacher == null) continue;

          // Surcharge : transférer une séance vers un collègue disponible (même dept en priorité, sinon autre dept)
          if (conflict.type == TeacherConflictType.surchargeHoraire &&
              teacher.assignments.isNotEmpty) {
            final lastAssign = teacher.assignments.last;
            final candidates = activeDirectoryTeachers
                .where((other) =>
                    other.id != teacher.id &&
                    other.statut == TeacherStatus.actif &&
                    other.remainingCapacityHours >= lastAssign.weeklyHours)
                .toList()
              ..sort((a, b) {
                final aSame = a.departement == teacher.departement ? 0 : 1;
                final bSame = b.departement == teacher.departement ? 0 : 1;
                if (aSame != bSame) return aSame.compareTo(bSame);
                return b.remainingCapacityHours
                    .compareTo(a.remainingCapacityHours);
              });

            Teacher? targetColleague;
            TeacherCourseAssignment? transferredAssign;

            for (final colleague in candidates) {
              // 1) Essayer le même créneau
              if (colleague.availabilityFor(
                          lastAssign.day, lastAssign.timeSlot) !=
                      AvailabilityState.indisponible &&
                  colleague
                      .assignmentsAt(lastAssign.day, lastAssign.timeSlot)
                      .isEmpty) {
                targetColleague = colleague;
                transferredAssign = lastAssign;
                break;
              }
              // 2) Sinon chercher un autre créneau libre pour le collègue
              for (final d in ScheduleConstants.days) {
                for (final slot in ScheduleConstants.timeSlots) {
                  if (colleague.availabilityFor(d, slot) ==
                      AvailabilityState.indisponible) {
                    continue;
                  }
                  if (colleague.assignmentsAt(d, slot).isNotEmpty) continue;
                  final freeRoom = roomPool
                      .where((r) =>
                          findRoomConflict(
                            day: d,
                            timeSlot: slot,
                            room: r,
                            excludeAssignmentId: lastAssign.id,
                          ) ==
                          null)
                      .firstOrNull;
                  if (freeRoom != null) {
                    targetColleague = colleague;
                    transferredAssign = TeacherCourseAssignment(
                      id: lastAssign.id,
                      subjectCode: lastAssign.subjectCode,
                      subjectName: lastAssign.subjectName,
                      sessionType: lastAssign.sessionType,
                      filiere: lastAssign.filiere,
                      className: lastAssign.className,
                      day: d,
                      timeSlot: slot,
                      room: freeRoom,
                      weeklyHours: lastAssign.weeklyHours,
                      semester: lastAssign.semester,
                    );
                    break;
                  }
                }
                if (targetColleague != null) break;
              }
              if (targetColleague != null) break;
            }

            if (targetColleague != null && transferredAssign != null) {
              final reduced = List<TeacherCourseAssignment>.from(
                  teacher.assignments)
                ..removeWhere((a) => a.id == lastAssign.id);
              final added = List<TeacherCourseAssignment>.from(
                  targetColleague.assignments)
                ..add(transferredAssign);
              await updateTeacher(teacher.copyWith(assignments: reduced));
              await updateTeacher(
                  targetColleague.copyWith(assignments: added));
              resolvedCount++;
              details.add(
                  '${lastAssign.subjectCode} (${lastAssign.className}) : transféré de ${teacher.nomComplet} → ${targetColleague.nomComplet} (${transferredAssign.day} ${transferredAssign.timeSlot})');
              changed = true;
              break;
            }
            continue;
          }

          final matching = teacher.assignments
              .where((a) =>
                  a.day == conflict.day && a.timeSlot == conflict.timeSlot)
              .toList();
          if (matching.isEmpty) continue;
          final toMove = matching.last;

          TeacherCourseAssignment? relocated;
          for (final d in ScheduleConstants.days) {
            for (final slot in ScheduleConstants.timeSlots) {
              if (teacher.availabilityFor(d, slot) ==
                  AvailabilityState.indisponible) {
                continue;
              }
              if (teacher.assignmentsAt(d, slot).isNotEmpty) continue;
              final freeRoom = roomPool
                  .where((r) =>
                      findRoomConflict(
                        day: d,
                        timeSlot: slot,
                        room: r,
                        excludeAssignmentId: toMove.id,
                      ) ==
                      null)
                  .firstOrNull;
              if (freeRoom != null) {
                relocated = TeacherCourseAssignment(
                  id: toMove.id,
                  subjectCode: toMove.subjectCode,
                  subjectName: toMove.subjectName,
                  sessionType: toMove.sessionType,
                  filiere: toMove.filiere,
                  className: toMove.className,
                  day: d,
                  timeSlot: slot,
                  room: freeRoom,
                  weeklyHours: toMove.weeklyHours,
                  semester: toMove.semester,
                );
                break;
              }
            }
            if (relocated != null) break;
          }

          if (relocated != null) {
            final updatedList = teacher.assignments
                .map((a) => a.id == toMove.id ? relocated! : a)
                .toList();
            await updateTeacher(teacher.copyWith(assignments: updatedList));
            resolvedCount++;
            details.add(
                '${teacher.nomComplet} (${toMove.subjectCode}) : déplacé vers ${relocated.day} ${relocated.timeSlot} (${relocated.room})');
            changed = true;
            break;
          }
        }
      }

      if (!changed) break;
    }

    // Synchroniser aussi le planning des séances
    final scheduleRes = await scheduleRepo.autoResolveConflicts();
    final scheduleResolved = (scheduleRes['resolvedCount'] as int?) ?? 0;
    resolvedCount += scheduleResolved;
    details.addAll(List<String>.from(scheduleRes['details'] ?? []));

    return {
      'resolvedCount': resolvedCount,
      'remainingCount': detectAllConflicts().length,
      'details': details,
    };
  }

  List<DepartmentWorkloadStat> getDepartmentWorkloadStats() {
    final active = activeDirectoryTeachers;
    final conflicts = detectAllConflicts();

    return availableDepartements.map((dept) {
      final members = active.where((t) => t.departement == dept).toList();
      final assigned = members.fold<double>(
          0.0, (sum, t) => sum + t.assignedWeeklyHours);
      final maxH = members
          .where((t) => t.statut == TeacherStatus.actif)
          .fold<double>(0.0, (sum, t) => sum + t.maxWeeklyHours);
      final deptTeacherIds = members.map((t) => t.id).toSet();
      final deptConflicts =
          conflicts.where((c) => deptTeacherIds.contains(c.teacherId)).length;

      return DepartmentWorkloadStat(
        departement: dept,
        teacherCount: members.length,
        assignedHours: assigned,
        maxHours: maxH,
        conflictCount: deptConflicts,
      );
    }).where((s) => s.teacherCount > 0).toList();
  }

  // --- FONCTIONNALITÉ AVANCÉE 2 : Moteur d'Affectation Intelligente ---

  /// Classe les enseignants actifs par pertinence (0–100) pour un besoin de cours
  List<TeacherMatchResult> recommendTeachers({
    required String departement,
    String keyword = '',
    required String day,
    required String timeSlot,
    required double weeklyHours,
    String room = '',
  }) {
    final q = keyword.trim().toLowerCase();
    final hasRoomClash = room.trim().isNotEmpty &&
        findRoomConflict(day: day, timeSlot: timeSlot, room: room) != null;

    final candidates = activeDirectoryTeachers
        .where((t) => t.statut == TeacherStatus.actif)
        .toList();

    final results = candidates.map((t) {
      int score = 0;
      bool hardConflict = false;
      final List<String> reasons = [];
      final List<String> warnings = [];

      // 1. Adéquation département / spécialité (max 35 pts)
      final deptMatch = t.departement == departement;
      final specMatch = q.isNotEmpty &&
          t.specialites.any((s) => s.toLowerCase().contains(q));
      final subjectHistoryMatch = q.isNotEmpty &&
          t.assignments.any((a) => a.subjectName.toLowerCase().contains(q));

      if (deptMatch && (specMatch || subjectHistoryMatch)) {
        score += 35;
        reasons.add('Spécialité & département exacts');
      } else if (specMatch || subjectHistoryMatch) {
        score += 28;
        reasons.add('Compétence correspondante');
      } else if (deptMatch) {
        score += 22;
        reasons.add('Même département');
      } else {
        warnings.add('Hors département cible');
      }

      // 2. Disponibilité déclarée sur le créneau (max 25 pts)
      final avail = t.availabilityFor(day, timeSlot);
      if (avail == AvailabilityState.prefere) {
        score += 25;
        reasons.add('Créneau préféré');
      } else if (avail == AvailabilityState.disponible) {
        score += 18;
        reasons.add('Créneau disponible');
      } else {
        score -= 25;
        hardConflict = true;
        warnings.add('Marqué indisponible');
      }

      // 3. Absence de chevauchement horaire (max 20 pts)
      final overlap = t.assignmentsAt(day, timeSlot);
      if (overlap.isEmpty) {
        score += 20;
        reasons.add('Aucun conflit horaire');
      } else {
        score -= 35;
        hardConflict = true;
        warnings.add('Déjà en cours (${overlap.first.className})');
      }

      // 4. Équilibre de la charge horaire (max 20 pts)
      final projected = t.assignedWeeklyHours + weeklyHours;
      if (projected <= t.maxWeeklyHours) {
        final freeAfter = t.maxWeeklyHours - projected;
        final ratioBoost = (t.remainingCapacityHours / t.maxWeeklyHours)
            .clamp(0.0, 1.0);
        score += (12 + (ratioBoost * 8)).round();
        reasons.add('+${freeAfter.toStringAsFixed(1)}h de marge restante');
      } else {
        final over = projected - t.maxWeeklyHours;
        warnings.add('Surcharge (+${over.toStringAsFixed(1)}h sup.)');
        score -= 10;
      }

      if (hasRoomClash) {
        warnings.add('Salle $room déjà occupée');
      }

      return TeacherMatchResult(
        teacher: t,
        score: score.clamp(0, 100),
        hasHardConflict: hardConflict,
        reasons: reasons,
        warnings: warnings,
      );
    }).toList();

    results.sort((a, b) {
      if (a.hasHardConflict != b.hasHardConflict) {
        return a.hasHardConflict ? 1 : -1;
      }
      return b.score.compareTo(a.score);
    });

    return results;
  }

  // --- Données de démonstration réalistes ---

  void _initSeedData() {
    _teachers.addAll([
      Teacher(
        id: 'tch_01',
        matricule: 'ENS_GL_PERM_0001',
        nom: 'Ben Salem',
        prenom: 'Nadia',
        genre: 'F',
        dateNaissance: DateTime(1981, 3, 12),
        dateEmbauche: DateTime(2014, 9, 1),
        email: 'nadia.bensalem@unimanager.edu',
        telephone: '+216 22 410 890',
        departement: 'Génie Logiciel',
        grade: TeacherGrade.professeur,
        contractType: TeacherContractType.permanent,
        statut: TeacherStatus.actif,
        specialites: [
          'Architecture Logicielle',
          'Spring Boot & Microservices',
          'Bases de Données',
        ],
        bureau: 'Bât. A - Bureau 204',
        permanence: 'Mar 10:00 - 12:00 • Jeu 14:00 - 16:00',
        maxWeeklyHours: 12.0,
        availabilities: {
          ScheduleConstants.slotKey('Lundi', '08:30-10:00'):
              AvailabilityState.prefere,
          ScheduleConstants.slotKey('Mardi', '10:15-11:45'):
              AvailabilityState.prefere,
          ScheduleConstants.slotKey('Vendredi', '15:15-16:45'):
              AvailabilityState.indisponible,
          ScheduleConstants.slotKey('Samedi', '08:30-10:00'):
              AvailabilityState.indisponible,
        },
        assignments: [
          const TeacherCourseAssignment(
            id: 'asg_101',
            subjectCode: 'GL301',
            subjectName: 'Architecture Microservices',
            sessionType: CourseSessionType.cm,
            filiere: 'Génie Logiciel',
            className: 'L3-GL-A',
            day: 'Lundi',
            timeSlot: '08:30-10:00',
            room: 'Amphi A',
            weeklyHours: 3.0,
          ),
          const TeacherCourseAssignment(
            id: 'asg_102',
            subjectCode: 'GL402',
            subjectName: 'Spring Boot Avancé',
            sessionType: CourseSessionType.tp,
            filiere: 'Génie Logiciel',
            className: 'M1-GL',
            day: 'Mardi',
            timeSlot: '10:15-11:45',
            room: 'Labo GL-1',
            weeklyHours: 3.0,
          ),
          const TeacherCourseAssignment(
            id: 'asg_103',
            subjectCode: 'BDD305',
            subjectName: 'NoSQL & MongoDB',
            sessionType: CourseSessionType.cm,
            filiere: 'Génie Logiciel',
            className: 'ING2-GL',
            day: 'Jeudi',
            timeSlot: '13:30-15:00',
            room: 'Salle B12',
            weeklyHours: 3.0,
          ),
        ],
        documents: [
          TeacherDocument(
            id: 'tdoc_1',
            title: 'Doctorat en Informatique',
            category: 'Diplôme',
            fileName: 'doctorat_nadia_bensalem.pdf',
            uploadDate: DateTime(2024, 9, 5),
          ),
          TeacherDocument(
            id: 'tdoc_2',
            title: 'CV Académique 2026',
            category: 'CV',
            fileName: 'cv_nadia_2026.pdf',
            uploadDate: DateTime(2026, 2, 18),
          ),
        ],
      ),
      Teacher(
        id: 'tch_02',
        matricule: 'ENS_IAD_PERM_0002',
        nom: 'Khelifi',
        prenom: 'Mehdi',
        genre: 'M',
        dateNaissance: DateTime(1984, 7, 24),
        dateEmbauche: DateTime(2017, 9, 15),
        email: 'mehdi.khelifi@unimanager.edu',
        telephone: '+216 54 128 334',
        departement: 'Intelligence Artificielle & Data',
        grade: TeacherGrade.maitre_conferences,
        contractType: TeacherContractType.permanent,
        statut: TeacherStatus.actif,
        specialites: [
          'Machine Learning',
          'Deep Learning & NLP',
          'Python Data Science',
        ],
        bureau: 'Bât. B - Labo IA-1',
        permanence: 'Mer 09:00 - 11:00',
        maxWeeklyHours: 14.0,
        availabilities: {
          ScheduleConstants.slotKey('Lundi', '10:15-11:45'):
              AvailabilityState.prefere,
          ScheduleConstants.slotKey('Mercredi', '13:30-15:00'):
              AvailabilityState.indisponible, // Conflit intentionnel pour démo
        },
        // Surcharge horaire intentionnelle (16.5h / 14h) + créneau indisponible
        assignments: [
          const TeacherCourseAssignment(
            id: 'asg_201',
            subjectCode: 'IA401',
            subjectName: 'Machine Learning',
            sessionType: CourseSessionType.cm,
            filiere: 'Intelligence Artificielle & Data',
            className: 'M1-DS',
            day: 'Lundi',
            timeSlot: '10:15-11:45',
            room: 'Amphi B',
            weeklyHours: 4.5,
          ),
          const TeacherCourseAssignment(
            id: 'asg_202',
            subjectCode: 'IA502',
            subjectName: 'Deep Learning & NLP',
            sessionType: CourseSessionType.tp,
            filiere: 'Intelligence Artificielle & Data',
            className: 'M2-IA',
            day: 'Mercredi',
            timeSlot: '13:30-15:00',
            room: 'Labo IA-2',
            weeklyHours: 4.5,
          ),
          const TeacherCourseAssignment(
            id: 'asg_203',
            subjectCode: 'DS303',
            subjectName: 'Python Data Science',
            sessionType: CourseSessionType.tp,
            filiere: 'Intelligence Artificielle & Data',
            className: 'L3-IA-A',
            day: 'Jeudi',
            timeSlot: '08:30-10:00',
            room: 'Labo IA-2',
            weeklyHours: 4.5,
          ),
          const TeacherCourseAssignment(
            id: 'asg_204',
            subjectCode: 'IA509',
            subjectName: 'Vision par Ordinateur',
            sessionType: CourseSessionType.td,
            filiere: 'Intelligence Artificielle & Data',
            className: 'ING3-IA',
            day: 'Vendredi',
            timeSlot: '10:15-11:45',
            room: 'Salle C04',
            weeklyHours: 3.0,
          ),
        ],
        documents: [
          TeacherDocument(
            id: 'tdoc_3',
            title: 'Arrêté de nomination MCF',
            category: 'Nomination',
            fileName: 'arrete_mcf_khelifi.pdf',
            uploadDate: DateTime(2023, 11, 10),
          ),
        ],
      ),
      Teacher(
        id: 'tch_03',
        matricule: 'ENS_SRI_PERM_0003',
        nom: 'Gharbi',
        prenom: 'Sonia',
        genre: 'F',
        dateNaissance: DateTime(1988, 1, 19),
        dateEmbauche: DateTime(2019, 9, 1),
        email: 'sonia.gharbi@unimanager.edu',
        telephone: '+216 98 765 112',
        departement: 'Systèmes & Réseaux Informatiques',
        grade: TeacherGrade.maitre_assistant,
        contractType: TeacherContractType.permanent,
        statut: TeacherStatus.actif,
        specialites: [
          'Réseaux TCP/IP',
          'Administration Linux',
          'Cloud & DevOps',
        ],
        bureau: 'Bât. C - Bureau 112',
        permanence: 'Lun 14:00 - 16:00',
        maxWeeklyHours: 16.0,
        availabilities: {
          ScheduleConstants.slotKey('Mardi', '08:30-10:00'):
              AvailabilityState.prefere,
          ScheduleConstants.slotKey('Jeudi', '13:30-15:00'):
              AvailabilityState.prefere,
        },
        assignments: [
          const TeacherCourseAssignment(
            id: 'asg_301',
            subjectCode: 'SRI201',
            subjectName: 'Réseaux TCP/IP',
            sessionType: CourseSessionType.cm,
            filiere: 'Systèmes & Réseaux Informatiques',
            className: 'L2-SRI',
            day: 'Mardi',
            timeSlot: '08:30-10:00',
            room: 'Labo Réseaux-3',
            weeklyHours: 3.0,
          ),
          // Conflit de salle intentionnel avec Nadia (Salle B12 Jeudi 13:30-15:00)
          const TeacherCourseAssignment(
            id: 'asg_302',
            subjectCode: 'DEV402',
            subjectName: 'Docker & Kubernetes',
            sessionType: CourseSessionType.tp,
            filiere: 'Systèmes & Réseaux Informatiques',
            className: 'M1-SRI',
            day: 'Jeudi',
            timeSlot: '13:30-15:00',
            room: 'Salle B12',
            weeklyHours: 3.0,
          ),
        ],
      ),
      Teacher(
        id: 'tch_04',
        matricule: 'ENS_CYB_VAC_0004',
        nom: 'Trabelsi',
        prenom: 'Yassine',
        genre: 'M',
        dateNaissance: DateTime(1990, 9, 5),
        dateEmbauche: DateTime(2023, 2, 1),
        email: 'yassine.trabelsi@unimanager.edu',
        telephone: '+216 29 551 774',
        departement: 'Cybersécurité',
        grade: TeacherGrade.ingenieur_pedagogique,
        contractType: TeacherContractType.vacataire,
        statut: TeacherStatus.actif,
        specialites: [
          'Pentesting & Audit',
          'Cryptographie',
          'Cloud & DevOps',
        ],
        bureau: 'Espace Vacataires - Bât. D',
        permanence: 'Ven 13:00 - 15:00',
        maxWeeklyHours: 10.0,
        availabilities: {
          ScheduleConstants.slotKey('Lundi', '08:30-10:00'):
              AvailabilityState.indisponible,
          ScheduleConstants.slotKey('Mardi', '13:30-15:00'):
              AvailabilityState.prefere,
          ScheduleConstants.slotKey('Vendredi', '13:30-15:00'):
              AvailabilityState.prefere,
        },
        assignments: [
          const TeacherCourseAssignment(
            id: 'asg_401',
            subjectCode: 'SEC501',
            subjectName: 'Pentesting & Audit',
            sessionType: CourseSessionType.tp,
            filiere: 'Cybersécurité',
            className: 'M2-CYBER',
            day: 'Mardi',
            timeSlot: '13:30-15:00',
            room: 'Labo Cyber-1',
            weeklyHours: 3.0,
          ),
          // Chevauchement interne intentionnel? Non, laissons-le équilibré pour le matcher IA!
          const TeacherCourseAssignment(
            id: 'asg_402',
            subjectCode: 'CRY502',
            subjectName: 'Cryptographie Appliquée',
            sessionType: CourseSessionType.cm,
            filiere: 'Cybersécurité',
            className: 'M1-CYBER',
            day: 'Vendredi',
            timeSlot: '13:30-15:00',
            room: 'Salle D21',
            weeklyHours: 3.0,
          ),
        ],
        documents: [
          TeacherDocument(
            id: 'tdoc_4',
            title: 'Contrat de vacation S1 2026',
            category: 'Contrat',
            fileName: 'contrat_vacation_trabelsi.pdf',
            uploadDate: DateTime(2026, 9, 2),
          ),
        ],
      ),
      Teacher(
        id: 'tch_05',
        matricule: 'ENS_GL_CONT_0005',
        nom: 'Haddad',
        prenom: 'Ines',
        genre: 'F',
        dateNaissance: DateTime(1993, 6, 17),
        dateEmbauche: DateTime(2024, 9, 1),
        email: 'ines.haddad@unimanager.edu',
        telephone: '+216 51 890 442',
        departement: 'Génie Logiciel',
        grade: TeacherGrade.assistant,
        contractType: TeacherContractType.contractuel,
        statut: TeacherStatus.actif,
        specialites: [
          'Développement Mobile (Flutter)',
          'Architecture Logicielle',
          'Bases de Données',
        ],
        bureau: 'Bât. A - Bureau 118',
        permanence: 'Mer 10:00 - 12:00',
        maxWeeklyHours: 18.0,
        availabilities: {
          ScheduleConstants.slotKey('Lundi', '13:30-15:00'):
              AvailabilityState.prefere,
          ScheduleConstants.slotKey('Mercredi', '08:30-10:00'):
              AvailabilityState.prefere,
          ScheduleConstants.slotKey('Jeudi', '10:15-11:45'):
              AvailabilityState.prefere,
        },
        assignments: [
          const TeacherCourseAssignment(
            id: 'asg_501',
            subjectCode: 'MOB304',
            subjectName: 'Développement Flutter',
            sessionType: CourseSessionType.tp,
            filiere: 'Génie Logiciel',
            className: 'L3-GL-B',
            day: 'Lundi',
            timeSlot: '13:30-15:00',
            room: 'Labo GL-1',
            weeklyHours: 3.0,
          ),
          const TeacherCourseAssignment(
            id: 'asg_502',
            subjectCode: 'GL302',
            subjectName: 'UML & Design Patterns',
            sessionType: CourseSessionType.td,
            filiere: 'Génie Logiciel',
            className: 'L3-GL-A',
            day: 'Mercredi',
            timeSlot: '08:30-10:00',
            room: 'Salle C04',
            weeklyHours: 3.0,
          ),
        ],
      ),
      Teacher(
        id: 'tch_06',
        matricule: 'ENS_MSI_PERM_0006',
        nom: 'Bouazizi',
        prenom: 'Rami',
        genre: 'M',
        dateNaissance: DateTime(1979, 12, 3),
        dateEmbauche: DateTime(2012, 9, 1),
        email: 'rami.bouazizi@unimanager.edu',
        telephone: '+216 97 320 651',
        departement: 'Management des SI',
        grade: TeacherGrade.professeur,
        contractType: TeacherContractType.permanent,
        statut: TeacherStatus.en_conge,
        statusReason: 'Congé sabbatique recherche (Semestre 1)',
        specialites: [
          'Gouvernance IT',
          'ERP & BI',
        ],
        bureau: 'Bât. E - Bureau 301',
        permanence: 'Sur rendez-vous',
        maxWeeklyHours: 12.0,
        assignments: const [],
        documents: [
          TeacherDocument(
            id: 'tdoc_5',
            title: 'Décision de congé sabbatique',
            category: 'Attestation',
            fileName: 'decision_conge_bouazizi.pdf',
            uploadDate: DateTime(2026, 8, 25),
          ),
        ],
      ),
    ]);
  }
}
