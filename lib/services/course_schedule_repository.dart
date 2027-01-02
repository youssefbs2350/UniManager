import 'package:flutter/foundation.dart';
import '../models/course_schedule_models.dart';
import '../models/teacher_model.dart';
import 'api_config.dart';
import 'course_schedule_api_service.dart';
import 'student_api_service.dart';
import 'student_repository.dart';
import 'teacher_repository.dart';
import 'user_session_controller.dart';

class CourseScheduleRepository extends ChangeNotifier {
  static final CourseScheduleRepository _instance =
      CourseScheduleRepository._internal();
  factory CourseScheduleRepository() => _instance;

  final CourseScheduleApiService _api = CourseScheduleApiService();

  CourseScheduleRepository._internal() {
    _initSeedData();
    if (ApiConfig.isOnline) {
      syncAllWithBackend();
    }
  }

  final List<SubjectModel> _subjects = [];
  final List<RoomModel> _rooms = [];
  final List<CourseModel> _courses = [];
  final List<ScheduleSessionModel> _sessions = [];

  bool _isSyncing = false;
  bool get isSyncing => _isSyncing;

  List<SubjectModel> get subjects =>
      List.unmodifiable(_subjects.where((s) => !s.archived));
  List<RoomModel> get rooms =>
      List.unmodifiable(_rooms.where((r) => !r.archived));
  List<CourseModel> get courses =>
      List.unmodifiable(_courses.where((c) => !c.archived));
  List<ScheduleSessionModel> get sessions => List.unmodifiable(_sessions);

  // --- Synchronisation Backend ---

  Future<void> syncAllWithBackend() async {
    if (!ApiConfig.isOnline) return;
    _isSyncing = true;
    notifyListeners();
    try {
      final session = UserSessionController();
      if (session.isStudentOnly) {
        final remoteSessions = await _api.fetchSessions();
        _sessions
          ..clear()
          ..addAll(remoteSessions);
        return;
      }
      if (session.isTeacherOnly) {
        final results = await Future.wait([
          _api.fetchSubjects(),
          _api.fetchRooms(),
          _api.fetchCourses(),
          _api.fetchSessions(),
        ]);
        _subjects
          ..clear()
          ..addAll(results[0] as List<SubjectModel>);
        _rooms
          ..clear()
          ..addAll(results[1] as List<RoomModel>);
        _courses
          ..clear()
          ..addAll(results[2] as List<CourseModel>);
        _sessions
          ..clear()
          ..addAll(results[3] as List<ScheduleSessionModel>);
        return;
      }

      final results = await Future.wait([
        _api.fetchSubjects(),
        _api.fetchRooms(),
        _api.fetchCourses(),
        _api.fetchSessions(),
      ]);
      _subjects
        ..clear()
        ..addAll(results[0] as List<SubjectModel>);
      _rooms
        ..clear()
        ..addAll(results[1] as List<RoomModel>);
      _courses
        ..clear()
        ..addAll(results[2] as List<CourseModel>);
      _sessions
        ..clear()
        ..addAll(results[3] as List<ScheduleSessionModel>);
    } catch (e) {
      debugPrint('Module 3 mode hors-ligne / Erreur Spring Boot : $e');
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  // --- Listes de référence ---

  List<String> get availableClasses {
    final set = <String>{
      'L3-GL-A',
      'L3-GL-B',
      'M1-DS',
      'L2-SRI',
      'M2-CYBER',
      'L2-GL-B',
      'M1-MSI',
    };
    for (final s in StudentRepository().activeDirectoryStudents) {
      if (s.classe.isNotEmpty) set.add(s.classe);
    }
    for (final c in _courses) {
      if (c.classe.isNotEmpty) set.add(c.classe);
    }
    for (final s in _sessions) {
      if (s.classe.isNotEmpty) set.add(s.classe);
    }
    final list = set.toList()..sort();
    return list;
  }

  List<String> get availableGroups => [
        'Classe entière',
        'Groupe 1',
        'Groupe 2',
        'Groupe A',
        'Groupe B',
      ];

  List<String> get availableTeachers {
    final set = <String>{
      'Dr. Nadia Benjelloun',
      'Pr. Youssef El Fassi',
      'Pr. Karim Idrissi',
      'Ing. Hicham Berrada',
      'Dr. Salma Alaoui',
      'Pr. Amine Chraibi',
    };
    for (final t in TeacherRepository().activeDirectoryTeachers) {
      set.add(t.displayName);
    }
    for (final c in _courses) {
      if (c.enseignantNom.isNotEmpty) set.add(c.enseignantNom);
    }
    for (final s in _sessions) {
      if (s.enseignantNom.isNotEmpty) set.add(s.enseignantNom);
    }
    final list = set.toList()..sort();
    return list;
  }

  // --- KPIs ---

  double get totalWeeklyHours {
    final now = DateTime.now();
    final monday = _startOfWeek(now);
    final sunday = monday.add(const Duration(days: 6));
    return _sessions
        .where((s) =>
            s.statut != SessionStatus.annulee &&
            !s.date.isBefore(monday) &&
            !s.date.isAfter(sunday))
        .fold<double>(0.0, (acc, s) => acc + s.durationHours);
  }

  int get activeRoomsCount => rooms.where((r) => r.disponible).length;

  List<ScheduleConflict> detectAllConflicts() {
    final active = _sessions
        .where((s) => s.statut != SessionStatus.annulee)
        .toList()
      ..sort((a, b) {
        final cmp = a.date.compareTo(b.date);
        return cmp != 0 ? cmp : a.heureDebut.compareTo(b.heureDebut);
      });

    final conflicts = <ScheduleConflict>[];
    for (int i = 0; i < active.length; i++) {
      final a = active[i];
      final aStart = _toMinutes(a.heureDebut);
      final aEnd = _toMinutes(a.heureFin);
      for (int j = i + 1; j < active.length; j++) {
        final b = active[j];
        if (!_isSameDay(a.date, b.date)) continue;
        final bStart = _toMinutes(b.heureDebut);
        final bEnd = _toMinutes(b.heureFin);
        if (!(aStart < bEnd && aEnd > bStart)) continue;

        if (a.salleId == b.salleId) {
          conflicts.add(ScheduleConflict(
            type: 'SALLE',
            date: a.dateIso,
            resource: a.salleNom.isNotEmpty ? a.salleNom : a.salleId,
            message:
                'Double occupation de ${a.salleNom.isNotEmpty ? a.salleNom : a.salleId}',
            sessionA: a,
            sessionB: b,
          ));
        }
        if (a.enseignantNom.trim().toLowerCase() ==
            b.enseignantNom.trim().toLowerCase()) {
          conflicts.add(ScheduleConflict(
            type: 'ENSEIGNANT',
            date: a.dateIso,
            resource: a.enseignantNom,
            message: 'Chevauchement enseignant : ${a.enseignantNom}',
            sessionA: a,
            sessionB: b,
          ));
        }
        if (a.classe.trim().toLowerCase() == b.classe.trim().toLowerCase() &&
            _groupsOverlap(a.groupe, b.groupe)) {
          conflicts.add(ScheduleConflict(
            type: 'CLASSE',
            date: a.dateIso,
            resource: '${a.classe} (${a.groupe})',
            message: 'Chevauchement classe : ${a.classe}',
            sessionA: a,
            sessionB: b,
          ));
        }
      }
    }
    return conflicts;
  }

  /// Vérifie les conflits potentiels pour une séance candidate (avant création / édition)
  List<String> checkCandidateConflicts(
    ScheduleSessionModel candidate, {
    String? excludeSessionId,
  }) {
    final messages = <String>[];
    final start = _toMinutes(candidate.heureDebut);
    final end = _toMinutes(candidate.heureFin);
    if (end <= start) {
      messages.add(
          'L\'heure de fin (${candidate.heureFin}) doit être postérieure à l\'heure de début (${candidate.heureDebut}).');
      return messages;
    }

    if (candidate.statut == SessionStatus.annulee) {
      return messages;
    }

    final room = getRoomById(candidate.salleId);
    if (room != null && !room.disponible) {
      messages.add(
          'La salle ${room.nom} est marquée indisponible (maintenance/fermée).');
    }

    // Vérification croisée avec le module Enseignants (Module 2)
    final matchedTeacher = _findLinkedTeacher(candidate);
    if (matchedTeacher != null) {
      if (matchedTeacher.statut != TeacherStatus.actif) {
        messages.add(
            'Enseignant indisponible : ${matchedTeacher.displayName} a le statut "${matchedTeacher.statut.label}".');
      } else if (_hasTeacherSlotUnavailability(
          matchedTeacher, candidate.date, start, end)) {
        messages.add(
            'Indisponibilité déclarée (Module Enseignants) : ${matchedTeacher.displayName} est indisponible sur ${candidate.heureDebut}-${candidate.heureFin}.');
      }
    }

    for (final other in _sessions) {
      if (other.id == excludeSessionId) continue;
      if (other.statut == SessionStatus.annulee) continue;
      if (!_isSameDay(candidate.date, other.date)) continue;

      final oStart = _toMinutes(other.heureDebut);
      final oEnd = _toMinutes(other.heureFin);
      if (!(start < oEnd && end > oStart)) continue;

      if (candidate.salleId == other.salleId) {
        messages.add(
            'Conflit de salle : ${other.salleNom} est déjà occupée de ${other.heureDebut} à ${other.heureFin} (${other.matiereLibelle} - ${other.classe}).');
      }
      if (candidate.enseignantNom.trim().toLowerCase() ==
          other.enseignantNom.trim().toLowerCase()) {
        messages.add(
            'Conflit d\'enseignant : ${other.enseignantNom} assure déjà ${other.matiereLibelle} (${other.classe}) de ${other.heureDebut} à ${other.heureFin}.');
      }
      if (candidate.classe.trim().toLowerCase() ==
              other.classe.trim().toLowerCase() &&
          _groupsOverlap(candidate.groupe, other.groupe)) {
        messages.add(
            'Conflit de classe : ${other.classe} (${other.groupe}) a déjà ${other.matiereLibelle} de ${other.heureDebut} à ${other.heureFin} en ${other.salleNom}.');
      }
    }
    return messages;
  }

  /// Résout automatiquement les conflits détectés (changement de salle libre en priorité,
  /// sinon décalage vers le prochain créneau disponible sans conflit).
  Future<Map<String, dynamic>> autoResolveConflicts() async {
    int resolvedCount = 0;
    final details = <String>[];
    const standardSlots = [
      ['08:30', '10:00'],
      ['10:15', '11:45'],
      ['13:30', '15:00'],
      ['15:15', '16:45'],
      ['17:00', '18:30'],
    ];

    // On itère tant qu'on arrive à résoudre au moins un conflit (max 25 passes par sécurité)
    for (int pass = 0; pass < 25; pass++) {
      final conflicts = detectAllConflicts();
      if (conflicts.isEmpty) break;

      bool resolvedInPass = false;
      for (final conflict in conflicts) {
        final target = conflict.sessionB;
        final currentRoom = getRoomById(target.salleId);

        // 1. Si conflit de salle : chercher une autre salle disponible sur le même créneau
        if (conflict.type == 'SALLE') {
          final candidateRooms = rooms
              .where((r) =>
                  !r.archived && r.disponible && r.id != target.salleId)
              .toList()
            ..sort((a, b) {
              final aSameType = a.type == currentRoom?.type ? 0 : 1;
              final bSameType = b.type == currentRoom?.type ? 0 : 1;
              if (aSameType != bSameType) return aSameType.compareTo(bSameType);
              final aEnoughCap =
                  a.capacite >= (currentRoom?.capacite ?? 0) ? 0 : 1;
              final bEnoughCap =
                  b.capacite >= (currentRoom?.capacite ?? 0) ? 0 : 1;
              if (aEnoughCap != bEnoughCap) {
                return aEnoughCap.compareTo(bEnoughCap);
              }
              return a.capacite.compareTo(b.capacite);
            });

          RoomModel? freeRoom;
          for (final r in candidateRooms) {
            final candidate = target.copyWith(
              salleId: r.id,
              salleNom: r.nom,
            );
            if (checkCandidateConflicts(candidate, excludeSessionId: target.id)
                .isEmpty) {
              freeRoom = r;
              break;
            }
          }

          if (freeRoom != null) {
            await updateSession(target.copyWith(
              salleId: freeRoom.id,
              salleNom: freeRoom.nom,
            ));
            resolvedCount++;
            details.add(
                '${target.matiereCode} (${target.classe}) : salle ${target.salleNom} → ${freeRoom.nom}');
            resolvedInPass = true;
            break;
          }
        }

        // 2. Sinon (conflit enseignant/classe ou aucune salle libre sur ce créneau) :
        // chercher le prochain créneau + salle libre sur les 6 prochains jours ouvrables
        ScheduleSessionModel? movedSession;
        for (int dayOffset = 0; dayOffset <= 6 && movedSession == null; dayOffset++) {
          final candidateDate = DateTime(
            target.date.year,
            target.date.month,
            target.date.day,
          ).add(Duration(days: dayOffset));
          if (candidateDate.weekday == DateTime.sunday) continue;

          for (final slot in standardSlots) {
            if (dayOffset == 0 &&
                slot[0] == target.heureDebut &&
                slot[1] == target.heureFin) {
              continue;
            }

            // Essayer d'abord la salle actuelle, puis les autres salles disponibles
            final candidateRooms = <RoomModel>[
              if (currentRoom != null && currentRoom.disponible) currentRoom,
              ...rooms.where((r) =>
                  !r.archived && r.disponible && r.id != target.salleId),
            ];

            for (final r in candidateRooms) {
              final candidate = target.copyWith(
                date: candidateDate,
                heureDebut: slot[0],
                heureFin: slot[1],
                salleId: r.id,
                salleNom: r.nom,
              );
              if (checkCandidateConflicts(candidate,
                      excludeSessionId: target.id)
                  .isEmpty) {
                movedSession = candidate;
                break;
              }
            }
            if (movedSession != null) break;
          }
        }

        if (movedSession != null) {
          await updateSession(movedSession);
          resolvedCount++;
          details.add(
              '${target.matiereCode} (${target.classe}) : déplacé au ${movedSession.dateIso} ${movedSession.heureDebut}-${movedSession.heureFin} (${movedSession.salleNom})');
          resolvedInPass = true;
          break;
        }
      }

      if (!resolvedInPass) break;
    }

    final remaining = detectAllConflicts().length;
    return {
      'resolvedCount': resolvedCount,
      'remainingCount': remaining,
      'details': details,
    };
  }

  // --- CRUD MATIÈRES ---

  SubjectModel? getSubjectById(String id) {
    try {
      return _subjects.firstWhere((s) => s.id == id);
    } catch (_) {
      return null;
    }
  }

  Future<void> addSubject(SubjectModel subject) async {
    final code = subject.code.trim().toUpperCase();
    if (code.isEmpty || subject.libelle.trim().isEmpty) {
      throw Exception('Le code et le libellé de la matière sont obligatoires.');
    }
    if (subject.volumeHoraire <= 0 || subject.coefficient <= 0) {
      throw Exception(
          'Le volume horaire et le coefficient doivent être supérieurs à 0.');
    }
    if (_subjects
        .any((s) => !s.archived && s.code.toUpperCase() == code)) {
      throw Exception('Le code matière $code existe déjà.');
    }

    var toSave = subject.copyWith(code: code, libelle: subject.libelle.trim());
    if (ApiConfig.isOnline) {
      try {
        toSave = await _api.createSubject(toSave);
      } on ApiBusinessException {
        rethrow;
      } catch (e) {
        debugPrint('Création matière locale : $e');
      }
    }
    _subjects.insert(0, toSave);
    notifyListeners();
  }

  Future<void> updateSubject(SubjectModel subject) async {
    final index = _subjects.indexWhere((s) => s.id == subject.id);
    if (index == -1) throw Exception('Matière introuvable.');
    final code = subject.code.trim().toUpperCase();
    if (subject.volumeHoraire <= 0 || subject.coefficient <= 0) {
      throw Exception(
          'Le volume horaire et le coefficient doivent être supérieurs à 0.');
    }
    if (_subjects.any((s) =>
        s.id != subject.id && !s.archived && s.code.toUpperCase() == code)) {
      throw Exception('Le code matière $code est déjà utilisé.');
    }

    var toSave = subject.copyWith(code: code, libelle: subject.libelle.trim());
    if (ApiConfig.isOnline) {
      try {
        toSave = await _api.updateSubject(toSave);
      } on ApiBusinessException {
        rethrow;
      } catch (e) {
        debugPrint('Mise à jour matière locale : $e');
      }
    }

    _subjects[index] = toSave;
    // Propager les libellés localement
    for (int i = 0; i < _courses.length; i++) {
      if (_courses[i].matiereId == toSave.id) {
        _courses[i] = _courses[i].copyWith(
          matiereCode: toSave.code,
          matiereLibelle: toSave.libelle,
        );
      }
    }
    for (int i = 0; i < _sessions.length; i++) {
      if (_sessions[i].matiereId == toSave.id) {
        _sessions[i] = _sessions[i].copyWith(
          matiereCode: toSave.code,
          matiereLibelle: toSave.libelle,
        );
      }
    }
    notifyListeners();
  }

  Future<void> deleteSubject(String id) async {
    if (_sessions.any((s) => s.matiereId == id)) {
      throw Exception(
          'Impossible de supprimer cette matière : des séances de planning y sont rattachées.');
    }
    if (_courses.any((c) => c.matiereId == id && !c.archived)) {
      throw Exception(
          'Impossible de supprimer cette matière : des cours y sont associés.');
    }
    if (ApiConfig.isOnline) {
      try {
        await _api.deleteSubject(id);
      } on ApiBusinessException {
        rethrow;
      } catch (e) {
        debugPrint('Suppression matière locale : $e');
      }
    }
    _subjects.removeWhere((s) => s.id == id);
    notifyListeners();
  }

  // --- CRUD SALLES ---

  RoomModel? getRoomById(String id) {
    try {
      return _rooms.firstWhere((r) => r.id == id);
    } catch (_) {
      return null;
    }
  }

  Future<void> addRoom(RoomModel room) async {
    final code = room.code.trim().toUpperCase();
    if (code.isEmpty || room.nom.trim().isEmpty || room.batiment.trim().isEmpty) {
      throw Exception('Le code, le nom et le bâtiment de la salle sont obligatoires.');
    }
    if (room.capacite <= 0) {
      throw Exception('La capacité doit être supérieure à 0.');
    }
    if (_rooms.any((r) => !r.archived && r.code.toUpperCase() == code)) {
      throw Exception('Le code salle $code existe déjà.');
    }

    var toSave = room.copyWith(
      code: code,
      nom: room.nom.trim(),
      batiment: room.batiment.trim(),
    );
    if (ApiConfig.isOnline) {
      try {
        toSave = await _api.createRoom(toSave);
      } on ApiBusinessException {
        rethrow;
      } catch (e) {
        debugPrint('Création salle locale : $e');
      }
    }
    _rooms.insert(0, toSave);
    notifyListeners();
  }

  Future<void> updateRoom(RoomModel room) async {
    final index = _rooms.indexWhere((r) => r.id == room.id);
    if (index == -1) throw Exception('Salle introuvable.');
    final code = room.code.trim().toUpperCase();
    if (room.capacite <= 0) {
      throw Exception('La capacité doit être supérieure à 0.');
    }
    if (!room.disponible) {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final activeUpcoming = _sessions
          .where((s) =>
              s.salleId == room.id &&
              s.statut != SessionStatus.annulee &&
              !DateTime(s.date.year, s.date.month, s.date.day).isBefore(today))
          .length;
      if (activeUpcoming > 0) {
        throw Exception(
            'Impossible de marquer la salle indisponible : $activeUpcoming séance(s) active(s) y sont planifiées.');
      }
    }
    if (_rooms.any((r) =>
        r.id != room.id && !r.archived && r.code.toUpperCase() == code)) {
      throw Exception('Le code salle $code est déjà utilisé.');
    }

    var toSave = room.copyWith(
      code: code,
      nom: room.nom.trim(),
      batiment: room.batiment.trim(),
    );
    if (ApiConfig.isOnline) {
      try {
        toSave = await _api.updateRoom(toSave);
      } on ApiBusinessException {
        rethrow;
      } catch (e) {
        debugPrint('Mise à jour salle locale : $e');
      }
    }
    _rooms[index] = toSave;
    for (int i = 0; i < _sessions.length; i++) {
      if (_sessions[i].salleId == toSave.id) {
        _sessions[i] = _sessions[i].copyWith(salleNom: toSave.nom);
      }
    }
    notifyListeners();
  }

  Future<void> deleteRoom(String id) async {
    if (_sessions.any((s) => s.salleId == id)) {
      throw Exception(
          'Impossible de supprimer cette salle : des séances y sont planifiées.');
    }
    if (ApiConfig.isOnline) {
      try {
        await _api.deleteRoom(id);
      } on ApiBusinessException {
        rethrow;
      } catch (e) {
        debugPrint('Suppression salle locale : $e');
      }
    }
    _rooms.removeWhere((r) => r.id == id);
    notifyListeners();
  }

  // --- CRUD COURS ---

  Future<void> addCourse(CourseModel course) async {
    final subject = getSubjectById(course.matiereId);
    if (subject == null) {
      throw Exception('Matière sélectionnée introuvable.');
    }
    if (course.classe.trim().isEmpty || course.enseignantNom.trim().isEmpty) {
      throw Exception('La classe et l\'enseignant sont obligatoires.');
    }
    final duplicate = _courses.any((c) =>
        !c.archived &&
        c.matiereId == course.matiereId &&
        c.classe.toLowerCase() == course.classe.trim().toLowerCase() &&
        c.groupe.toLowerCase() == course.groupe.trim().toLowerCase() &&
        c.semestre.toLowerCase() == course.semestre.toLowerCase());
    if (duplicate) {
      throw Exception(
          'Ce cours (${subject.code} - ${course.classe} / ${course.groupe}) existe déjà pour ce semestre.');
    }

    var toSave = course.copyWith(
      matiereCode: subject.code,
      matiereLibelle: subject.libelle,
      filiere: course.filiere.isEmpty ? subject.filiere : course.filiere,
      classe: course.classe.trim(),
      groupe: course.groupe.trim(),
      enseignantNom: course.enseignantNom.trim(),
    );
    if (ApiConfig.isOnline) {
      try {
        toSave = await _api.createCourse(toSave);
      } on ApiBusinessException {
        rethrow;
      } catch (e) {
        debugPrint('Création cours local : $e');
      }
    }
    _courses.insert(0, toSave);
    notifyListeners();
  }

  Future<void> updateCourse(CourseModel course) async {
    final index = _courses.indexWhere((c) => c.id == course.id);
    if (index == -1) throw Exception('Cours introuvable.');
    final subject = getSubjectById(course.matiereId);
    if (subject == null) {
      throw Exception('Matière sélectionnée introuvable.');
    }

    final duplicate = _courses.any((c) =>
        c.id != course.id &&
        !c.archived &&
        c.matiereId == course.matiereId &&
        c.classe.toLowerCase() == course.classe.trim().toLowerCase() &&
        c.groupe.toLowerCase() == course.groupe.trim().toLowerCase() &&
        c.semestre.toLowerCase() == course.semestre.toLowerCase());
    if (duplicate) {
      throw Exception(
          'Un autre cours identique existe déjà pour ce semestre.');
    }

    var toSave = course.copyWith(
      matiereCode: subject.code,
      matiereLibelle: subject.libelle,
      filiere: course.filiere.isEmpty ? subject.filiere : course.filiere,
      classe: course.classe.trim(),
      groupe: course.groupe.trim(),
      enseignantNom: course.enseignantNom.trim(),
    );
    if (ApiConfig.isOnline) {
      try {
        toSave = await _api.updateCourse(toSave);
      } on ApiBusinessException {
        rethrow;
      } catch (e) {
        debugPrint('Mise à jour cours local : $e');
      }
    }
    _courses[index] = toSave;
    notifyListeners();
  }

  Future<void> deleteCourse(String id) async {
    if (ApiConfig.isOnline) {
      try {
        await _api.deleteCourse(id);
      } on ApiBusinessException {
        rethrow;
      } catch (e) {
        debugPrint('Suppression cours local : $e');
      }
    }
    _courses.removeWhere((c) => c.id == id);
    notifyListeners();
  }

  // --- CRUD SÉANCES ---

  Future<void> addSession(ScheduleSessionModel session) async {
    final prepared = _prepareAndValidateSession(session, excludeId: null);
    var toSave = prepared;
    if (ApiConfig.isOnline) {
      try {
        toSave = await _api.createSession(prepared);
      } on ApiBusinessException {
        rethrow;
      } catch (e) {
        debugPrint('Création séance locale : $e');
      }
    }
    _sessions.add(toSave);
    notifyListeners();
  }

  Future<void> updateSession(ScheduleSessionModel session) async {
    final index = _sessions.indexWhere((s) => s.id == session.id);
    if (index == -1) throw Exception('Séance introuvable.');
    final prepared = _prepareAndValidateSession(session, excludeId: session.id);
    var toSave = prepared;
    if (ApiConfig.isOnline) {
      try {
        toSave = await _api.updateSession(prepared);
      } on ApiBusinessException {
        rethrow;
      } catch (e) {
        debugPrint('Mise à jour séance locale : $e');
      }
    }
    _sessions[index] = toSave;
    notifyListeners();
  }

  Future<void> deleteSession(String id) async {
    if (ApiConfig.isOnline) {
      try {
        await _api.deleteSession(id);
      } on ApiBusinessException {
        rethrow;
      } catch (e) {
        debugPrint('Suppression séance locale : $e');
      }
    }
    _sessions.removeWhere((s) => s.id == id);
    notifyListeners();
  }

  ScheduleSessionModel _prepareAndValidateSession(
    ScheduleSessionModel session, {
    String? excludeId,
  }) {
    final subject = getSubjectById(session.matiereId);
    if (subject == null) {
      throw Exception('Veuillez sélectionner une matière valide.');
    }
    final room = getRoomById(session.salleId);
    if (room == null) {
      throw Exception('Veuillez sélectionner une salle valide.');
    }
    if (session.classe.trim().isEmpty) {
      throw Exception('La classe est obligatoire.');
    }
    if (session.enseignantNom.trim().isEmpty) {
      throw Exception('L\'enseignant est obligatoire.');
    }

    final prepared = session.copyWith(
      matiereCode: subject.code,
      matiereLibelle: subject.libelle,
      salleNom: room.nom,
      classe: session.classe.trim(),
      groupe: session.groupe.trim().isEmpty
          ? 'Classe entière'
          : session.groupe.trim(),
      enseignantNom: session.enseignantNom.trim(),
    );

    final conflicts = checkCandidateConflicts(
      prepared,
      excludeSessionId: excludeId,
    );
    if (conflicts.isNotEmpty) {
      throw Exception(conflicts.join('\n'));
    }
    return prepared;
  }

  // --- GÉNÉRATION ASSISTÉE DE PLANNING (Fonctionnalité avancée facultative) ---

  Future<Map<String, dynamic>> generateAssistedSchedule({
    required DateTime startDate,
    required DateTime endDate,
    required List<String> courseIds,
    List<Map<String, String>> unavailabilities = const [],
    bool dryRun = true,
  }) async {
    if (ApiConfig.isOnline) {
      try {
        final remote = await _api.generateAssistedSchedule(
          startDate: startDate,
          endDate: endDate,
          courseIds: courseIds,
          unavailabilities: unavailabilities,
          dryRun: dryRun,
        );
        final list = (remote['sessions'] as List<dynamic>? ?? [])
            .map((e) =>
                ScheduleSessionModel.fromMap(Map<String, dynamic>.from(e)))
            .toList();
        if (!dryRun && list.isNotEmpty) {
          _sessions.addAll(list);
          notifyListeners();
        }
        return {
          'dryRun': dryRun,
          'generatedCount': remote['generatedCount'] ?? list.length,
          'unplacedCount': remote['unplacedCount'] ?? 0,
          'unplacedCourses': (remote['unplacedCourses'] as List<dynamic>? ?? [])
              .map((e) => e.toString())
              .toList(),
          'sessions': list,
        };
      } on ApiBusinessException {
        rethrow;
      } catch (e) {
        debugPrint('Génération locale (API indisponible) : $e');
      }
    }

    // Fallback offline déterministe
    final targetCourses = courseIds.isEmpty
        ? courses.where((c) => c.statut != CourseStatus.annule).toList()
        : courses.where((c) => courseIds.contains(c.id)).toList();
    final availRooms = rooms.where((r) => r.disponible).toList()
      ..sort((a, b) => a.capacite.compareTo(b.capacite));
    if (availRooms.isEmpty) {
      throw Exception('Aucune salle disponible pour générer un planning.');
    }

    const slots = [
      ['08:30', '10:30'],
      ['10:45', '12:45'],
      ['14:00', '16:00'],
      ['16:15', '18:15'],
    ];

    final proposed = <ScheduleSessionModel>[];
    final unplaced = <String>[];
    final tempSessions = List<ScheduleSessionModel>.from(_sessions);

    for (final course in targetCourses) {
      bool placed = false;
      DateTime cursor = DateTime(startDate.year, startDate.month, startDate.day);
      final endOnly = DateTime(endDate.year, endDate.month, endDate.day);
      while (!cursor.isAfter(endOnly) && !placed) {
        if (cursor.weekday == DateTime.sunday) {
          cursor = cursor.add(const Duration(days: 1));
          continue;
        }
        for (final slot in slots) {
          final isUnavail = unavailabilities.any((u) =>
              (u['enseignantNom'] ?? '').toLowerCase() ==
                  course.enseignantNom.toLowerCase() &&
              (u['date'] ?? '') ==
                  '${cursor.year.toString().padLeft(4, '0')}-${cursor.month.toString().padLeft(2, '0')}-${cursor.day.toString().padLeft(2, '0')}' &&
              (u['heureDebut'] ?? '') == slot[0]);
          if (isUnavail) continue;

          for (final room in availRooms) {
            final candidate = ScheduleSessionModel(
              id: 'gen_${DateTime.now().microsecondsSinceEpoch}_${proposed.length}',
              coursId: course.id,
              matiereId: course.matiereId,
              matiereCode: course.matiereCode,
              matiereLibelle: course.matiereLibelle,
              classe: course.classe,
              groupe: course.groupe,
              enseignantId: course.enseignantId,
              enseignantNom: course.enseignantNom,
              salleId: room.id,
              salleNom: room.nom,
              date: cursor,
              heureDebut: slot[0],
              heureFin: slot[1],
              typeSeance:
                  room.type == RoomType.labo_info ? SessionType.TP : SessionType.CM,
              statut: SessionStatus.planifiee,
              notes: 'Générée par assistant de planning',
            );

            if (_isConflictFreeAgainst(candidate, tempSessions)) {
              proposed.add(candidate);
              tempSessions.add(candidate);
              placed = true;
              break;
            }
          }
          if (placed) break;
        }
        cursor = cursor.add(const Duration(days: 1));
      }
      if (!placed) {
        unplaced.add('${course.matiereLibelle} (${course.classe})');
      }
    }

    if (!dryRun && proposed.isNotEmpty) {
      _sessions.addAll(proposed);
      notifyListeners();
    }

    return {
      'dryRun': dryRun,
      'generatedCount': proposed.length,
      'unplacedCount': unplaced.length,
      'unplacedCourses': unplaced,
      'sessions': proposed,
    };
  }

  bool _isConflictFreeAgainst(
      ScheduleSessionModel candidate, List<ScheduleSessionModel> existing) {
    final start = _toMinutes(candidate.heureDebut);
    final end = _toMinutes(candidate.heureFin);
    for (final other in existing) {
      if (other.statut == SessionStatus.annulee) continue;
      if (!_isSameDay(candidate.date, other.date)) continue;
      final oStart = _toMinutes(other.heureDebut);
      final oEnd = _toMinutes(other.heureFin);
      if (!(start < oEnd && end > oStart)) continue;

      if (candidate.salleId == other.salleId) return false;
      if (candidate.enseignantNom.toLowerCase() ==
          other.enseignantNom.toLowerCase()) {
        return false;
      }
      if (candidate.classe.toLowerCase() == other.classe.toLowerCase() &&
          _groupsOverlap(candidate.groupe, other.groupe)) {
        return false;
      }
    }
    return true;
  }

  // --- Filtrage Planning ---

  List<ScheduleSessionModel> filterSessions({
    required DateTime startDate,
    required DateTime endDate,
    String? classe,
    String? enseignant,
    String? salleId,
    String? studentId,
    SessionType? typeFilter,
  }) {
    String? resolvedClasse = classe;
    if (studentId != null && studentId.isNotEmpty) {
      final student = StudentRepository().getById(studentId);
      if (student != null) {
        resolvedClasse = student.classe;
      }
    }

    final sOnly = DateTime(startDate.year, startDate.month, startDate.day);
    final eOnly = DateTime(endDate.year, endDate.month, endDate.day);

    final list = _sessions.where((s) {
      final d = DateTime(s.date.year, s.date.month, s.date.day);
      if (d.isBefore(sOnly) || d.isAfter(eOnly)) return false;
      if (resolvedClasse != null &&
          resolvedClasse.isNotEmpty &&
          s.classe.toLowerCase() != resolvedClasse.toLowerCase()) {
        return false;
      }
      if (enseignant != null &&
          enseignant.isNotEmpty &&
          !teacherMatches(s.enseignantNom, enseignant)) {
        return false;
      }
      if (salleId != null && salleId.isNotEmpty && s.salleId != salleId) {
        return false;
      }
      if (typeFilter != null && s.typeSeance != typeFilter) return false;
      return true;
    }).toList();

    list.sort((a, b) {
      final cmp = a.date.compareTo(b.date);
      return cmp != 0 ? cmp : a.heureDebut.compareTo(b.heureDebut);
    });
    return list;
  }

  // --- Disponibilité horaire des salles & Maquette architecturale ---

  static const List<List<String>> standardTimeSlots = [
    ['08:30', '10:30'],
    ['10:45', '12:45'],
    ['14:00', '16:00'],
    ['16:15', '18:15'],
  ];

  List<String> get availableBuildings {
    final set = <String>{};
    for (final r in rooms) {
      if (r.batiment.trim().isNotEmpty) set.add(r.batiment.trim());
    }
    final list = set.toList()..sort();
    return list;
  }

  List<ScheduleSessionModel> getRoomSessionsForDay(
      String roomId, DateTime date) {
    final list = _sessions
        .where((s) =>
            s.statut != SessionStatus.annulee &&
            s.salleId == roomId &&
            _isSameDay(s.date, date))
        .toList();
    list.sort((a, b) => a.heureDebut.compareTo(b.heureDebut));
    return list;
  }

  ScheduleSessionModel? getRoomOccupationAt(
    String roomId,
    DateTime date,
    String heureDebut,
    String heureFin,
  ) {
    final start = _toMinutes(heureDebut);
    final end = _toMinutes(heureFin);
    if (end <= start) return null;

    for (final s in _sessions) {
      if (s.statut == SessionStatus.annulee) continue;
      if (s.salleId != roomId || !_isSameDay(s.date, date)) continue;
      final oStart = _toMinutes(s.heureDebut);
      final oEnd = _toMinutes(s.heureFin);
      if (start < oEnd && end > oStart) {
        return s;
      }
    }
    return null;
  }

  List<ScheduleSessionModel> getSessionsForExport({
    required bool isTeacher,
    String? target,
    DateTime? startDate,
    DateTime? endDate,
  }) {
    final sOnly = startDate != null
        ? DateTime(startDate.year, startDate.month, startDate.day)
        : null;
    final eOnly = endDate != null
        ? DateTime(endDate.year, endDate.month, endDate.day)
        : null;

    final list = _sessions.where((s) {
      if (s.statut == SessionStatus.annulee) return false;
      final d = DateTime(s.date.year, s.date.month, s.date.day);
      if (sOnly != null && d.isBefore(sOnly)) return false;
      if (eOnly != null && d.isAfter(eOnly)) return false;
      if (target != null && target.isNotEmpty) {
        if (isTeacher) {
          return teacherMatches(s.enseignantNom, target);
        } else {
          return s.classe.toLowerCase() == target.toLowerCase();
        }
      }
      return true;
    }).toList();

    list.sort((a, b) {
      final cmp = a.date.compareTo(b.date);
      return cmp != 0 ? cmp : a.heureDebut.compareTo(b.heureDebut);
    });
    return list;
  }

  List<SubjectModel> filterSubjects({
    String query = '',
    String? filiere,
    String? semestre,
    String sortBy = 'code_asc',
  }) {
    var list = subjects.where((s) {
      if (query.trim().isNotEmpty) {
        final q = query.trim().toLowerCase();
        final match = s.code.toLowerCase().contains(q) ||
            s.libelle.toLowerCase().contains(q) ||
            s.filiere.toLowerCase().contains(q);
        if (!match) return false;
      }
      if (filiere != null && filiere.isNotEmpty && s.filiere != filiere) {
        return false;
      }
      if (semestre != null && semestre.isNotEmpty && s.semestre != semestre) {
        return false;
      }
      return true;
    }).toList();

    switch (sortBy) {
      case 'libelle_asc':
        list.sort((a, b) => a.libelle.compareTo(b.libelle));
        break;
      case 'volume_desc':
        list.sort((a, b) => b.volumeHoraire.compareTo(a.volumeHoraire));
        break;
      case 'coeff_desc':
        list.sort((a, b) => b.coefficient.compareTo(a.coefficient));
        break;
      default:
        list.sort((a, b) => a.code.compareTo(b.code));
    }
    return list;
  }

  List<CourseModel> filterCourses({
    String query = '',
    String? classe,
    CourseStatus? status,
  }) {
    return courses.where((c) {
      if (query.trim().isNotEmpty) {
        final q = query.trim().toLowerCase();
        final match = c.matiereCode.toLowerCase().contains(q) ||
            c.matiereLibelle.toLowerCase().contains(q) ||
            c.classe.toLowerCase().contains(q) ||
            c.groupe.toLowerCase().contains(q) ||
            c.enseignantNom.toLowerCase().contains(q);
        if (!match) return false;
      }
      if (classe != null && classe.isNotEmpty && c.classe != classe) {
        return false;
      }
      if (status != null && c.statut != status) return false;
      return true;
    }).toList();
  }

  List<RoomModel> filterRooms({
    String query = '',
    RoomType? type,
    bool onlyAvailable = false,
  }) {
    return rooms.where((r) {
      if (query.trim().isNotEmpty) {
        final q = query.trim().toLowerCase();
        final match = r.code.toLowerCase().contains(q) ||
            r.nom.toLowerCase().contains(q) ||
            r.batiment.toLowerCase().contains(q);
        if (!match) return false;
      }
      if (type != null && r.type != type) return false;
      if (onlyAvailable && !r.disponible) return false;
      return true;
    }).toList();
  }

  // --- Helpers dates/heures ---

  DateTime _startOfWeek(DateTime d) {
    final clean = DateTime(d.year, d.month, d.day);
    return clean.subtract(Duration(days: clean.weekday - 1));
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  int _toMinutes(String hhmm) {
    final parts = hhmm.split(':');
    if (parts.length != 2) return 0;
    return (int.tryParse(parts[0]) ?? 0) * 60 + (int.tryParse(parts[1]) ?? 0);
  }

  bool _groupsOverlap(String g1, String g2) {
    final a = g1.trim().isEmpty ? 'Classe entière' : g1.trim();
    final b = g2.trim().isEmpty ? 'Classe entière' : g2.trim();
    return a.toLowerCase() == 'classe entière' ||
        b.toLowerCase() == 'classe entière' ||
        a.toLowerCase() == b.toLowerCase();
  }

  // --- Seed Offline ---

  void _initSeedData() {
    _subjects.addAll([
      SubjectModel(
        id: 'sub_gl301',
        code: 'GL301',
        libelle: 'Architecture Microservices & Spring',
        volumeHoraire: 42,
        coefficient: 3.0,
        filiere: 'Génie Logiciel',
        niveau: 'Licence 3 (L3)',
        semestre: 'S1',
        description:
            'Conception d\'APIs RESTful, Spring Boot, MongoDB et conteneurisation.',
      ),
      SubjectModel(
        id: 'sub_gl302',
        code: 'GL302',
        libelle: 'Développement Mobile Flutter',
        volumeHoraire: 36,
        coefficient: 3.0,
        filiere: 'Génie Logiciel',
        niveau: 'Licence 3 (L3)',
        semestre: 'S1',
        description:
            'Interfaces réactives Material 3, gestion d\'état et intégration REST.',
      ),
      SubjectModel(
        id: 'sub_gl303',
        code: 'GL303',
        libelle: 'Tests Logiciels & Qualité',
        volumeHoraire: 32,
        coefficient: 2.5,
        filiere: 'Génie Logiciel',
        niveau: 'Licence 3 (L3)',
        semestre: 'S1',
        description:
            'Tests unitaires, intégration continue, couverture et audit qualité.',
      ),
      SubjectModel(
        id: 'sub_iad401',
        code: 'IAD401',
        libelle: 'Machine Learning Avancé',
        volumeHoraire: 48,
        coefficient: 3.5,
        filiere: 'Intelligence Artificielle & Data',
        niveau: 'Mastère 1 (M1)',
        semestre: 'S1',
        description:
            'Apprentissage supervisé, réseaux neuronaux et évaluation de modèles.',
      ),
      SubjectModel(
        id: 'sub_sri201',
        code: 'SRI201',
        libelle: 'Administration Systèmes Linux',
        volumeHoraire: 30,
        coefficient: 2.5,
        filiere: 'Systèmes & Réseaux Informatiques',
        niveau: 'Licence 2 (L2)',
        semestre: 'S1',
        description:
            'Services réseau, scripts Bash, virtualisation et sécurité système.',
      ),
      SubjectModel(
        id: 'sub_cyb501',
        code: 'CYB501',
        libelle: 'Audit de Sécurité & Pentesting',
        volumeHoraire: 40,
        coefficient: 4.0,
        filiere: 'Cybersécurité',
        niveau: 'Mastère 2 (M2)',
        semestre: 'S1',
        description:
            'Tests d\'intrusion, durcissement applicatif et conformité ISO 27001.',
      ),
      SubjectModel(
        id: 'sub_msi401',
        code: 'MSI401',
        libelle: 'Gouvernance & Urbanisation SI',
        volumeHoraire: 28,
        coefficient: 2.0,
        filiere: 'Management des SI',
        niveau: 'Mastère 1 (M1)',
        semestre: 'S1',
        description:
            'Alignement stratégique IT, COBIT, ITIL et gestion de portefeuille projets.',
      ),
    ]);

    _rooms.addAll([
      RoomModel(
        id: 'room_a101',
        code: 'A101',
        nom: 'Salle A101',
        batiment: 'Bâtiment A',
        type: RoomType.salle_cours,
        capacite: 45,
        equipements: ['Vidéoprojecteur', 'Tableau Blanc', 'Climatisation'],
        disponible: true,
      ),
      RoomModel(
        id: 'room_info1',
        code: 'INFO-01',
        nom: 'Labo Info 01',
        batiment: 'Bloc Informatique',
        type: RoomType.labo_info,
        capacite: 30,
        equipements: ['30 Postes Linux/Win', 'Vidéoprojecteur', 'Fibre 1Gbps'],
        disponible: true,
      ),
      RoomModel(
        id: 'room_info2',
        code: 'INFO-02',
        nom: 'Labo Réseaux & Sécurité',
        batiment: 'Bloc Informatique',
        type: RoomType.labo_info,
        capacite: 25,
        equipements: ['25 Postes', 'Baie Cisco', 'Switchs L3'],
        disponible: true,
      ),
      RoomModel(
        id: 'room_amphi1',
        code: 'AMPHI-A',
        nom: 'Amphithéâtre Ibn Khaldoun',
        batiment: 'Bâtiment Central',
        type: RoomType.amphi,
        capacite: 180,
        equipements: ['Double Écran', 'Sonorisation', 'Captation Vidéo'],
        disponible: true,
      ),
      RoomModel(
        id: 'room_td204',
        code: 'TD-204',
        nom: 'Salle TD 204',
        batiment: 'Bâtiment B',
        type: RoomType.salle_td,
        capacite: 35,
        equipements: ['Écran Interactif', 'Tableau'],
        disponible: true,
      ),
      RoomModel(
        id: 'room_amphi2',
        code: 'AMPHI-B',
        nom: 'Amphithéâtre Al-Khwarizmi',
        batiment: 'Bâtiment Central',
        type: RoomType.amphi,
        capacite: 140,
        equipements: ['Double Écran', 'Sonorisation'],
        disponible: true,
      ),
      RoomModel(
        id: 'room_c01',
        code: 'C01',
        nom: 'Salle Conférences C01',
        batiment: 'Bâtiment Central',
        type: RoomType.salle_cours,
        capacite: 60,
        equipements: ['Vidéoprojecteur', 'Visioconférence'],
        disponible: true,
      ),
      RoomModel(
        id: 'room_a102',
        code: 'A102',
        nom: 'Salle A102',
        batiment: 'Bâtiment A',
        type: RoomType.salle_cours,
        capacite: 40,
        equipements: ['Vidéoprojecteur', 'Tableau Blanc'],
        disponible: true,
      ),
      RoomModel(
        id: 'room_a201',
        code: 'A201',
        nom: 'Salle A201',
        batiment: 'Bâtiment A',
        type: RoomType.salle_cours,
        capacite: 40,
        equipements: ['Écran Interactif', 'Climatisation'],
        disponible: true,
      ),
      RoomModel(
        id: 'room_td201',
        code: 'TD-201',
        nom: 'Salle TD 201',
        batiment: 'Bâtiment B',
        type: RoomType.salle_td,
        capacite: 35,
        equipements: ['Tableau Blanc', 'Vidéoprojecteur'],
        disponible: true,
      ),
      RoomModel(
        id: 'room_td202',
        code: 'TD-202',
        nom: 'Salle TD 202',
        batiment: 'Bâtiment B',
        type: RoomType.salle_td,
        capacite: 30,
        equipements: ['Tableau Blanc'],
        disponible: true,
      ),
      RoomModel(
        id: 'room_info3',
        code: 'INFO-03',
        nom: 'Labo IA & Big Data',
        batiment: 'Bloc Informatique',
        type: RoomType.labo_info,
        capacite: 28,
        equipements: ['28 Postes GPU', 'Fibre 1Gbps'],
        disponible: true,
      ),
    ]);

    _courses.addAll([
      CourseModel(
        id: 'crs_01',
        matiereId: 'sub_gl301',
        matiereCode: 'GL301',
        matiereLibelle: 'Architecture Microservices & Spring',
        classe: 'L3-GL-A',
        groupe: 'Classe entière',
        enseignantId: 'ens_01',
        enseignantNom: 'Dr. Nadia Benjelloun',
        filiere: 'Génie Logiciel',
        semestre: 'S1',
        volumeHorairePrevu: 42,
        statut: CourseStatus.en_cours,
      ),
      CourseModel(
        id: 'crs_02',
        matiereId: 'sub_gl302',
        matiereCode: 'GL302',
        matiereLibelle: 'Développement Mobile Flutter',
        classe: 'L3-GL-A',
        groupe: 'Groupe 1',
        enseignantId: 'ens_02',
        enseignantNom: 'Pr. Youssef El Fassi',
        filiere: 'Génie Logiciel',
        semestre: 'S1',
        volumeHorairePrevu: 36,
        statut: CourseStatus.en_cours,
      ),
      CourseModel(
        id: 'crs_03',
        matiereId: 'sub_iad401',
        matiereCode: 'IAD401',
        matiereLibelle: 'Machine Learning Avancé',
        classe: 'M1-DS',
        groupe: 'Classe entière',
        enseignantId: 'ens_03',
        enseignantNom: 'Pr. Karim Idrissi',
        filiere: 'Intelligence Artificielle & Data',
        semestre: 'S1',
        volumeHorairePrevu: 48,
        statut: CourseStatus.en_cours,
      ),
      CourseModel(
        id: 'crs_04',
        matiereId: 'sub_sri201',
        matiereCode: 'SRI201',
        matiereLibelle: 'Administration Systèmes Linux',
        classe: 'L2-SRI',
        groupe: 'Classe entière',
        enseignantId: 'ens_04',
        enseignantNom: 'Ing. Hicham Berrada',
        filiere: 'Systèmes & Réseaux Informatiques',
        semestre: 'S1',
        volumeHorairePrevu: 30,
        statut: CourseStatus.en_cours,
      ),
      CourseModel(
        id: 'crs_05',
        matiereId: 'sub_msi401',
        matiereCode: 'MSI401',
        matiereLibelle: 'Gouvernance & Urbanisation SI',
        classe: 'M1-MSI',
        groupe: 'Classe entière',
        enseignantId: 'ens_05',
        enseignantNom: 'Dr. Salma Alaoui',
        filiere: 'Management des SI',
        semestre: 'S1',
        volumeHorairePrevu: 28,
        statut: CourseStatus.planifie,
      ),
      CourseModel(
        id: 'crs_06',
        matiereId: 'sub_gl303',
        matiereCode: 'GL303',
        matiereLibelle: 'Tests Logiciels & Qualité',
        classe: 'L3-GL-A',
        groupe: 'Classe entière',
        enseignantId: 'usr_02',
        enseignantNom: 'Pr. Chaima Mansour',
        filiere: 'Génie Logiciel',
        semestre: 'S1',
        volumeHorairePrevu: 32,
        statut: CourseStatus.en_cours,
      ),
    ]);

    final monday = _startOfWeek(DateTime.now());
    _sessions.addAll([
      ScheduleSessionModel(
        id: 'ses_01',
        coursId: 'crs_01',
        matiereId: 'sub_gl301',
        matiereCode: 'GL301',
        matiereLibelle: 'Architecture Microservices & Spring',
        classe: 'L3-GL-A',
        groupe: 'Classe entière',
        enseignantId: 'ens_01',
        enseignantNom: 'Dr. Nadia Benjelloun',
        salleId: 'room_amphi1',
        salleNom: 'Amphithéâtre Ibn Khaldoun',
        date: monday,
        heureDebut: '08:30',
        heureFin: '10:30',
        typeSeance: SessionType.CM,
        statut: SessionStatus.confirmee,
        notes: 'Chapitre 1 : Pattern API Gateway & Discovery',
      ),
      ScheduleSessionModel(
        id: 'ses_02',
        coursId: 'crs_02',
        matiereId: 'sub_gl302',
        matiereCode: 'GL302',
        matiereLibelle: 'Développement Mobile Flutter',
        classe: 'L3-GL-A',
        groupe: 'Groupe 1',
        enseignantId: 'ens_02',
        enseignantNom: 'Pr. Youssef El Fassi',
        salleId: 'room_info1',
        salleNom: 'Labo Info 01',
        date: monday,
        heureDebut: '10:45',
        heureFin: '12:45',
        typeSeance: SessionType.TP,
        statut: SessionStatus.confirmee,
        notes: 'TP3 : Consommation d\'API REST Spring Boot',
      ),
      ScheduleSessionModel(
        id: 'ses_03',
        coursId: 'crs_03',
        matiereId: 'sub_iad401',
        matiereCode: 'IAD401',
        matiereLibelle: 'Machine Learning Avancé',
        classe: 'M1-DS',
        groupe: 'Classe entière',
        enseignantId: 'ens_03',
        enseignantNom: 'Pr. Karim Idrissi',
        salleId: 'room_a101',
        salleNom: 'Salle A101',
        date: monday.add(const Duration(days: 1)),
        heureDebut: '08:30',
        heureFin: '10:30',
        typeSeance: SessionType.CM,
        statut: SessionStatus.confirmee,
        notes: 'Régression logistique & SVM',
      ),
      ScheduleSessionModel(
        id: 'ses_04',
        coursId: 'crs_01',
        matiereId: 'sub_gl301',
        matiereCode: 'GL301',
        matiereLibelle: 'Architecture Microservices & Spring',
        classe: 'L3-GL-A',
        groupe: 'Classe entière',
        enseignantId: 'ens_01',
        enseignantNom: 'Dr. Nadia Benjelloun',
        salleId: 'room_info1',
        salleNom: 'Labo Info 01',
        date: monday.add(const Duration(days: 2)),
        heureDebut: '14:00',
        heureFin: '16:00',
        typeSeance: SessionType.TP,
        statut: SessionStatus.planifiee,
        notes: 'Atelier Spring Data MongoDB',
      ),
      ScheduleSessionModel(
        id: 'ses_05',
        coursId: 'crs_04',
        matiereId: 'sub_sri201',
        matiereCode: 'SRI201',
        matiereLibelle: 'Administration Systèmes Linux',
        classe: 'L2-SRI',
        groupe: 'Classe entière',
        enseignantId: 'ens_04',
        enseignantNom: 'Ing. Hicham Berrada',
        salleId: 'room_info2',
        salleNom: 'Labo Réseaux & Sécurité',
        date: monday.add(const Duration(days: 3)),
        heureDebut: '10:45',
        heureFin: '12:45',
        typeSeance: SessionType.TP,
        statut: SessionStatus.confirmee,
        notes: 'Configuration pare-feu & VLAN',
      ),
      ScheduleSessionModel(
        id: 'ses_06',
        coursId: 'crs_05',
        matiereId: 'sub_msi401',
        matiereCode: 'MSI401',
        matiereLibelle: 'Gouvernance & Urbanisation SI',
        classe: 'M1-MSI',
        groupe: 'Classe entière',
        enseignantId: 'ens_05',
        enseignantNom: 'Dr. Salma Alaoui',
        salleId: 'room_td204',
        salleNom: 'Salle TD 204',
        date: monday.add(const Duration(days: 4)),
        heureDebut: '08:30',
        heureFin: '10:30',
        typeSeance: SessionType.TD,
        statut: SessionStatus.planifiee,
        notes: 'Étude de cas : Cartographie applicative',
      ),
      ScheduleSessionModel(
        id: 'ses_07',
        coursId: 'crs_02',
        matiereId: 'sub_gl302',
        matiereCode: 'GL302',
        matiereLibelle: 'Développement Mobile Flutter',
        classe: 'L3-GL-A',
        groupe: 'Classe entière',
        enseignantId: 'ens_02',
        enseignantNom: 'Pr. Youssef El Fassi',
        salleId: 'room_a101',
        salleNom: 'Salle A101',
        date: monday.add(const Duration(days: 4)),
        heureDebut: '14:00',
        heureFin: '16:00',
        typeSeance: SessionType.CM,
        statut: SessionStatus.planifiee,
        notes: 'State Management & Tests Widget',
      ),
      ScheduleSessionModel(
        id: 'ses_08',
        coursId: 'crs_06',
        matiereId: 'sub_gl303',
        matiereCode: 'GL303',
        matiereLibelle: 'Tests Logiciels & Qualité',
        classe: 'L3-GL-A',
        groupe: 'Classe entière',
        enseignantId: 'usr_02',
        enseignantNom: 'Pr. Chaima Mansour',
        salleId: 'room_a101',
        salleNom: 'Salle A101',
        date: monday.add(const Duration(days: 1)),
        heureDebut: '10:45',
        heureFin: '12:45',
        typeSeance: SessionType.Examen,
        statut: SessionStatus.confirmee,
        notes: 'Examen surveillé : JUnit 5, Mockito & Flutter Widget Tests',
      ),
    ]);
  }

  bool teacherMatches(String a, String b) {
    final na = _normalizePersonName(a);
    final nb = _normalizePersonName(b);
    return na.isNotEmpty && na == nb;
  }

  List<CourseModel> coursesForTeacher(String teacherName) {
    return courses
        .where((c) => teacherMatches(c.enseignantNom, teacherName))
        .toList();
  }

  List<ScheduleSessionModel> sessionsForTeacher(String teacherName) {
    return _sessions
        .where((s) =>
            s.statut != SessionStatus.annulee &&
            teacherMatches(s.enseignantNom, teacherName))
        .toList();
  }

  List<SubjectModel> subjectsForTeacher(String teacherName) {
    final allowedIds = <String>{};
    final allowedCodes = <String>{};
    for (final c in coursesForTeacher(teacherName)) {
      if (c.matiereId.isNotEmpty) allowedIds.add(c.matiereId);
      if (c.matiereCode.isNotEmpty) {
        allowedCodes.add(c.matiereCode.trim().toUpperCase());
      }
    }
    for (final s in sessionsForTeacher(teacherName)) {
      if (s.matiereId.isNotEmpty) allowedIds.add(s.matiereId);
      if (s.matiereCode.isNotEmpty) {
        allowedCodes.add(s.matiereCode.trim().toUpperCase());
      }
    }
    return subjects
        .where((sub) =>
            allowedIds.contains(sub.id) ||
            allowedCodes.contains(sub.code.trim().toUpperCase()))
        .toList();
  }

  List<String> classesForTeacher(String teacherName) {
    final set = <String>{};
    for (final c in coursesForTeacher(teacherName)) {
      if (c.classe.isNotEmpty) set.add(c.classe);
    }
    for (final s in sessionsForTeacher(teacherName)) {
      if (s.classe.isNotEmpty) set.add(s.classe);
    }
    return set.toList()..sort();
  }

  Teacher? _findLinkedTeacher(ScheduleSessionModel session) {
    final teachers = TeacherRepository().activeDirectoryTeachers;
    if (session.enseignantId != null && session.enseignantId!.isNotEmpty) {
      final byId =
          teachers.where((t) => t.id == session.enseignantId).firstOrNull;
      if (byId != null) return byId;
    }
    final normTarget = _normalizePersonName(session.enseignantNom);
    if (normTarget.isEmpty) return null;
    return teachers.where((t) {
      final f1 = _normalizePersonName(t.nomComplet);
      final f2 = _normalizePersonName('${t.nom} ${t.prenom}');
      final f3 = _normalizePersonName(t.displayName);
      return f1 == normTarget || f2 == normTarget || f3 == normTarget;
    }).firstOrNull;
  }

  String _normalizePersonName(String raw) {
    return raw
        .toLowerCase()
        .replaceAll(RegExp(r'\b(dr|pr|m|mme|mlle|mcf|ma|asst|exp)\b\.?'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  bool _hasTeacherSlotUnavailability(
      Teacher teacher, DateTime date, int startMin, int endMin) {
    const weekdays = {
      DateTime.monday: 'Lundi',
      DateTime.tuesday: 'Mardi',
      DateTime.wednesday: 'Mercredi',
      DateTime.thursday: 'Jeudi',
      DateTime.friday: 'Vendredi',
      DateTime.saturday: 'Samedi',
      DateTime.sunday: 'Dimanche',
    };
    final dayFr = weekdays[date.weekday] ?? '';
    for (final entry in teacher.availabilities.entries) {
      if (entry.value != AvailabilityState.indisponible) continue;
      if (!entry.key.startsWith('${dayFr}_')) continue;
      final bounds = entry.key.substring(dayFr.length + 1).split('-');
      if (bounds.length != 2) continue;
      final uStart = _toMinutes(bounds[0].trim());
      final uEnd = _toMinutes(bounds[1].trim());
      if (startMin < uEnd && endMin > uStart) return true;
    }
    return false;
  }
}
