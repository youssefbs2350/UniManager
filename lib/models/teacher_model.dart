import 'dart:typed_data';

/// Statut administratif d'un enseignant
enum TeacherStatus {
  actif,
  en_conge,
  inactif;

  String get label {
    switch (this) {
      case TeacherStatus.actif:
        return 'Actif';
      case TeacherStatus.en_conge:
        return 'En congé';
      case TeacherStatus.inactif:
        return 'Inactif';
    }
  }
}

/// Type de contrat
enum TeacherContractType {
  permanent,
  vacataire,
  contractuel;

  String get label {
    switch (this) {
      case TeacherContractType.permanent:
        return 'Permanent';
      case TeacherContractType.vacataire:
        return 'Vacataire';
      case TeacherContractType.contractuel:
        return 'Contractuel';
    }
  }

  String get shortCode {
    switch (this) {
      case TeacherContractType.permanent:
        return 'PERM';
      case TeacherContractType.vacataire:
        return 'VAC';
      case TeacherContractType.contractuel:
        return 'CONT';
    }
  }
}

/// Grade académique
enum TeacherGrade {
  professeur,
  maitre_conferences,
  maitre_assistant,
  assistant,
  ingenieur_pedagogique;

  String get label {
    switch (this) {
      case TeacherGrade.professeur:
        return 'Professeur';
      case TeacherGrade.maitre_conferences:
        return 'Maître de conférences';
      case TeacherGrade.maitre_assistant:
        return 'Maître-assistant';
      case TeacherGrade.assistant:
        return 'Assistant';
      case TeacherGrade.ingenieur_pedagogique:
        return 'Intervenant / Expert';
    }
  }

  String get shortLabel {
    switch (this) {
      case TeacherGrade.professeur:
        return 'Pr.';
      case TeacherGrade.maitre_conferences:
        return 'MCF';
      case TeacherGrade.maitre_assistant:
        return 'MA';
      case TeacherGrade.assistant:
        return 'Asst.';
      case TeacherGrade.ingenieur_pedagogique:
        return 'Exp.';
    }
  }

  double get defaultMaxWeeklyHours {
    switch (this) {
      case TeacherGrade.professeur:
        return 12.0;
      case TeacherGrade.maitre_conferences:
        return 14.0;
      case TeacherGrade.maitre_assistant:
        return 16.0;
      case TeacherGrade.assistant:
        return 18.0;
      case TeacherGrade.ingenieur_pedagogique:
        return 10.0;
    }
  }
}

/// Type de séance enseignée
enum CourseSessionType {
  cm,
  td,
  tp;

  String get label {
    switch (this) {
      case CourseSessionType.cm:
        return 'CM';
      case CourseSessionType.td:
        return 'TD';
      case CourseSessionType.tp:
        return 'TP';
    }
  }
}

/// État de disponibilité sur un créneau hebdomadaire
enum AvailabilityState {
  disponible,
  prefere,
  indisponible;

  String get label {
    switch (this) {
      case AvailabilityState.disponible:
        return 'Disponible';
      case AvailabilityState.prefere:
        return 'Préféré';
      case AvailabilityState.indisponible:
        return 'Indisponible';
    }
  }

  AvailabilityState get next {
    switch (this) {
      case AvailabilityState.disponible:
        return AvailabilityState.prefere;
      case AvailabilityState.prefere:
        return AvailabilityState.indisponible;
      case AvailabilityState.indisponible:
        return AvailabilityState.disponible;
    }
  }
}

/// Jours et créneaux standards de la semaine universitaire
class ScheduleConstants {
  static const List<String> days = [
    'Lundi',
    'Mardi',
    'Mercredi',
    'Jeudi',
    'Vendredi',
    'Samedi',
  ];

  static const List<String> dayShorts = [
    'Lun',
    'Mar',
    'Mer',
    'Jeu',
    'Ven',
    'Sam',
  ];

  static const List<String> timeSlots = [
    '08:30-10:00',
    '10:15-11:45',
    '13:30-15:00',
    '15:15-16:45',
  ];

  static String slotKey(String day, String timeSlot) => '${day}_$timeSlot';
}

/// Affectation d'un cours / charge horaire à un enseignant
class TeacherCourseAssignment {
  final String id;
  final String subjectCode;
  final String subjectName;
  final CourseSessionType sessionType;
  final String filiere;
  final String className;
  final String day; // Lundi..Samedi
  final String timeSlot; // ex: 08:30-10:00
  final String room; // ex: Amphi A, Salle B12, Labo IA-2
  final double weeklyHours;
  final String semester; // ex: S1 2026-2027

  const TeacherCourseAssignment({
    required this.id,
    required this.subjectCode,
    required this.subjectName,
    this.sessionType = CourseSessionType.cm,
    required this.filiere,
    required this.className,
    required this.day,
    required this.timeSlot,
    required this.room,
    this.weeklyHours = 1.5,
    this.semester = 'S1 2026-2027',
  });

  String get slotKey => ScheduleConstants.slotKey(day, timeSlot);

  Map<String, dynamic> toMap() => {
        'id': id,
        'subjectCode': subjectCode,
        'subjectName': subjectName,
        'sessionType': sessionType.name,
        'filiere': filiere,
        'className': className,
        'day': day,
        'timeSlot': timeSlot,
        'room': room,
        'weeklyHours': weeklyHours,
        'semester': semester,
      };

  factory TeacherCourseAssignment.fromMap(Map<String, dynamic> map) =>
      TeacherCourseAssignment(
        id: map['id'] ?? '',
        subjectCode: map['subjectCode'] ?? '',
        subjectName: map['subjectName'] ?? '',
        sessionType: CourseSessionType.values.firstWhere(
          (t) => t.name == map['sessionType'],
          orElse: () => CourseSessionType.cm,
        ),
        filiere: map['filiere'] ?? '',
        className: map['className'] ?? '',
        day: map['day'] ?? 'Lundi',
        timeSlot: map['timeSlot'] ?? '08:30-10:00',
        room: map['room'] ?? '',
        weeklyHours: (map['weeklyHours'] as num?)?.toDouble() ?? 1.5,
        semester: map['semester'] ?? 'S1 2026-2027',
      );
}

/// Document administratif / académique d'un enseignant
class TeacherDocument {
  final String id;
  final String title;
  final String category; // 'CV', 'Diplôme', 'Contrat', 'Nomination', 'Attestation'
  final String fileName;
  final String? fileId;
  final DateTime uploadDate;
  final bool isVerified;

  const TeacherDocument({
    required this.id,
    required this.title,
    required this.category,
    required this.fileName,
    this.fileId,
    required this.uploadDate,
    this.isVerified = true,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'category': category,
        'fileName': fileName,
        if (fileId != null) 'fileId': fileId,
        'uploadDate': uploadDate.toUtc().toIso8601String(),
        'verified': isVerified,
      };

  factory TeacherDocument.fromMap(Map<String, dynamic> map) => TeacherDocument(
        id: map['id'] ?? '',
        title: map['title'] ?? '',
        category: map['category'] ?? '',
        fileName: map['fileName'] ?? map['file_name'] ?? '',
        fileId: map['fileId'],
        uploadDate: map['uploadDate'] != null
            ? DateTime.parse(map['uploadDate'])
            : DateTime.now(),
        isVerified: map['verified'] ?? map['is_verified'] ?? true,
      );
}

/// Type de conflit détecté automatiquement
enum ConflictSeverity { critique, avertissement }

enum TeacherConflictType {
  chevauchementHoraire,
  indisponibilite,
  surchargeHoraire,
  conflitSalle;

  String get label {
    switch (this) {
      case TeacherConflictType.chevauchementHoraire:
        return 'Chevauchement horaire';
      case TeacherConflictType.indisponibilite:
        return 'Créneau indisponible';
      case TeacherConflictType.surchargeHoraire:
        return 'Surcharge horaire';
      case TeacherConflictType.conflitSalle:
        return 'Conflit de salle';
    }
  }
}

class TeacherConflict {
  final TeacherConflictType type;
  final ConflictSeverity severity;
  final String teacherId;
  final String teacherName;
  final String message;
  final String? day;
  final String? timeSlot;
  final String? room;
  final String? secondaryTeacherName;

  const TeacherConflict({
    required this.type,
    required this.severity,
    required this.teacherId,
    required this.teacherName,
    required this.message,
    this.day,
    this.timeSlot,
    this.room,
    this.secondaryTeacherName,
  });
}

/// Résultat du moteur de recommandation intelligente
class TeacherMatchResult {
  final Teacher teacher;
  final int score; // 0..100
  final bool hasHardConflict;
  final List<String> reasons;
  final List<String> warnings;

  const TeacherMatchResult({
    required this.teacher,
    required this.score,
    required this.hasHardConflict,
    required this.reasons,
    required this.warnings,
  });
}

/// Modèle principal Enseignant
class Teacher {
  final String id;
  final String matricule; // Format ENS_<DEPT>_<TYPE>_<SEQ>
  final List<String> matriculeHistory;
  final String nom;
  final String prenom;
  final String genre; // 'M' ou 'F'
  final DateTime dateNaissance;
  final DateTime dateEmbauche;
  final String email;
  final String telephone;
  final String departement; // Aligné sur les filières UniManager
  final TeacherGrade grade;
  final TeacherContractType contractType;
  final TeacherStatus statut;
  final String? statusReason; // Motif obligatoire si en congé / inactif
  final List<String> specialites;
  final String bureau;
  final String permanence; // Ex: "Mar 10h-12h, Jeu 14h-16h"
  final double maxWeeklyHours;
  final bool isArchived;
  final String? avatarFileId;
  final String? avatarUrl;
  final Uint8List? avatarBytes;
  final Map<String, AvailabilityState> availabilities;
  final List<TeacherCourseAssignment> assignments;
  final List<TeacherDocument> documents;
  final DateTime dateCreation;

  Teacher({
    required this.id,
    required this.matricule,
    this.matriculeHistory = const [],
    required this.nom,
    required this.prenom,
    this.genre = 'M',
    required this.dateNaissance,
    DateTime? dateEmbauche,
    required this.email,
    required this.telephone,
    required this.departement,
    this.grade = TeacherGrade.maitre_assistant,
    this.contractType = TeacherContractType.permanent,
    this.statut = TeacherStatus.actif,
    this.statusReason,
    this.specialites = const [],
    this.bureau = 'Bât. A - Bureau 101',
    this.permanence = 'Mar 10:00 - 12:00',
    double? maxWeeklyHours,
    this.isArchived = false,
    this.avatarFileId,
    this.avatarUrl,
    this.avatarBytes,
    Map<String, AvailabilityState>? availabilities,
    this.assignments = const [],
    this.documents = const [],
    DateTime? dateCreation,
  })  : dateEmbauche = dateEmbauche ?? DateTime.now(),
        maxWeeklyHours = maxWeeklyHours ?? grade.defaultMaxWeeklyHours,
        availabilities = availabilities ?? const {},
        dateCreation = dateCreation ?? DateTime.now();

  String get nomComplet => '$prenom $nom'.trim();
  String get displayName => '${grade.shortLabel} $nomComplet';

  String get initials {
    final p = prenom.trim().isNotEmpty ? prenom.trim()[0].toUpperCase() : '?';
    final n = nom.trim().isNotEmpty ? nom.trim()[0].toUpperCase() : '';
    return '$p$n';
  }

  /// Nombre total d'heures hebdomadaires affectées
  double get assignedWeeklyHours =>
      assignments.fold<double>(0.0, (sum, a) => sum + a.weeklyHours);

  /// Ratio de charge horaire (peut dépasser 1.0 en cas de surcharge)
  double get workloadRatio {
    if (maxWeeklyHours <= 0) return 0.0;
    return assignedWeeklyHours / maxWeeklyHours;
  }

  /// Heures supplémentaires (si dépassement de la charge max)
  double get overtimeHours =>
      (assignedWeeklyHours - maxWeeklyHours).clamp(0.0, double.infinity);

  /// Heures disponibles restantes avant saturation
  double get remainingCapacityHours =>
      (maxWeeklyHours - assignedWeeklyHours).clamp(0.0, double.infinity);

  bool get isOverloaded => assignedWeeklyHours > maxWeeklyHours;
  bool get isNearCapacity =>
      !isOverloaded && maxWeeklyHours > 0 && workloadRatio >= 0.8;

  /// Classes uniques enseignées
  Set<String> get distinctClasses =>
      assignments.map((a) => a.className).toSet();

  /// Matières uniques enseignées
  Set<String> get distinctSubjects =>
      assignments.map((a) => a.subjectName).toSet();

  /// Récupère l'état de disponibilité d'un créneau (Disponible par défaut)
  AvailabilityState availabilityFor(String day, String timeSlot) {
    final key = ScheduleConstants.slotKey(day, timeSlot);
    return availabilities[key] ?? AvailabilityState.disponible;
  }

  /// Affectations planifiées sur un créneau donné
  List<TeacherCourseAssignment> assignmentsAt(String day, String timeSlot) {
    return assignments
        .where((a) => a.day == day && a.timeSlot == timeSlot)
        .toList();
  }

  /// Conflits internes propres à l'enseignant (chevauchement, indispo, surcharge)
  List<TeacherConflict> get internalConflicts {
    final List<TeacherConflict> conflicts = [];

    // 1. Chevauchement horaire
    final Map<String, List<TeacherCourseAssignment>> bySlot = {};
    for (final a in assignments) {
      bySlot.putIfAbsent(a.slotKey, () => []).add(a);
    }
    bySlot.forEach((_, list) {
      if (list.length > 1) {
        final first = list.first;
        final names = list.map((e) => '${e.subjectCode} (${e.className})').join(' & ');
        conflicts.add(
          TeacherConflict(
            type: TeacherConflictType.chevauchementHoraire,
            severity: ConflictSeverity.critique,
            teacherId: id,
            teacherName: nomComplet,
            day: first.day,
            timeSlot: first.timeSlot,
            message:
                '${list.length} cours simultanés le ${first.day} (${first.timeSlot}) : $names',
          ),
        );
      }
    });

    // 2. Cours placé sur un créneau marqué indisponible
    for (final a in assignments) {
      if (availabilityFor(a.day, a.timeSlot) == AvailabilityState.indisponible) {
        conflicts.add(
          TeacherConflict(
            type: TeacherConflictType.indisponibilite,
            severity: ConflictSeverity.avertissement,
            teacherId: id,
            teacherName: nomComplet,
            day: a.day,
            timeSlot: a.timeSlot,
            room: a.room,
            message:
                '${a.subjectName} (${a.className}) programmé sur un créneau indisponible (${a.day} ${a.timeSlot}).',
          ),
        );
      }
    }

    // 3. Surcharge horaire
    if (isOverloaded) {
      conflicts.add(
        TeacherConflict(
          type: TeacherConflictType.surchargeHoraire,
          severity: ConflictSeverity.critique,
          teacherId: id,
          teacherName: nomComplet,
          message:
              'Charge dépassée : ${assignedWeeklyHours.toStringAsFixed(1)}h / ${maxWeeklyHours.toStringAsFixed(1)}h (+${overtimeHours.toStringAsFixed(1)}h sup.).',
        ),
      );
    }

    return conflicts;
  }

  bool get hasConflicts => internalConflicts.isNotEmpty;

  String get workloadLabel {
    if (isOverloaded) return 'Surchargé';
    if (isNearCapacity) return 'Proche du max';
    if (assignedWeeklyHours == 0) return 'Aucune charge';
    return 'Équilibré';
  }

  Teacher copyWith({
    String? id,
    String? matricule,
    List<String>? matriculeHistory,
    String? nom,
    String? prenom,
    String? genre,
    DateTime? dateNaissance,
    DateTime? dateEmbauche,
    String? email,
    String? telephone,
    String? departement,
    TeacherGrade? grade,
    TeacherContractType? contractType,
    TeacherStatus? statut,
    String? statusReason,
    bool clearStatusReason = false,
    List<String>? specialites,
    String? bureau,
    String? permanence,
    double? maxWeeklyHours,
    bool? isArchived,
    String? avatarFileId,
    String? avatarUrl,
    Uint8List? avatarBytes,
    Map<String, AvailabilityState>? availabilities,
    List<TeacherCourseAssignment>? assignments,
    List<TeacherDocument>? documents,
  }) {
    return Teacher(
      id: id ?? this.id,
      matricule: matricule ?? this.matricule,
      matriculeHistory: matriculeHistory ?? this.matriculeHistory,
      nom: nom ?? this.nom,
      prenom: prenom ?? this.prenom,
      genre: genre ?? this.genre,
      dateNaissance: dateNaissance ?? this.dateNaissance,
      dateEmbauche: dateEmbauche ?? this.dateEmbauche,
      email: email ?? this.email,
      telephone: telephone ?? this.telephone,
      departement: departement ?? this.departement,
      grade: grade ?? this.grade,
      contractType: contractType ?? this.contractType,
      statut: statut ?? this.statut,
      statusReason:
          clearStatusReason ? null : (statusReason ?? this.statusReason),
      specialites: specialites ?? this.specialites,
      bureau: bureau ?? this.bureau,
      permanence: permanence ?? this.permanence,
      maxWeeklyHours: maxWeeklyHours ?? this.maxWeeklyHours,
      isArchived: isArchived ?? this.isArchived,
      avatarFileId: avatarFileId ?? this.avatarFileId,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      avatarBytes: avatarBytes ?? this.avatarBytes,
      availabilities: availabilities ?? this.availabilities,
      assignments: assignments ?? this.assignments,
      documents: documents ?? this.documents,
      dateCreation: dateCreation,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'matricule': matricule,
        'matriculeHistory': matriculeHistory,
        'nom': nom,
        'prenom': prenom,
        'genre': genre,
        'dateNaissance': dateNaissance.toIso8601String().split('T')[0],
        'dateEmbauche': dateEmbauche.toIso8601String().split('T')[0],
        'email': email,
        'telephone': telephone,
        'departement': departement,
        'grade': grade.name,
        'contractType': contractType.name,
        'statut': statut.name,
        'statusReason': statusReason,
        'specialites': specialites,
        'bureau': bureau,
        'permanence': permanence,
        'maxWeeklyHours': maxWeeklyHours,
        'archived': isArchived,
        'avatarFileId': avatarFileId,
        'avatarUrl': avatarUrl,
        'availabilities':
            availabilities.map((k, v) => MapEntry(k, v.name)),
        'assignments': assignments.map((a) => a.toMap()).toList(),
        'documents': documents.map((d) => d.toMap()).toList(),
      };

  factory Teacher.fromMap(Map<String, dynamic> map) {
    final rawAvail = map['availabilities'] as Map<String, dynamic>? ?? {};
    final parsedAvail = <String, AvailabilityState>{};
    rawAvail.forEach((k, v) {
      parsedAvail[k] = AvailabilityState.values.firstWhere(
        (s) => s.name == v?.toString(),
        orElse: () => AvailabilityState.disponible,
      );
    });

    return Teacher(
      id: map['id'] ?? '',
      matricule: map['matricule'] ?? '',
      matriculeHistory: (map['matriculeHistory'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      nom: map['nom'] ?? '',
      prenom: map['prenom'] ?? '',
      genre: map['genre'] ?? 'M',
      dateNaissance: map['dateNaissance'] != null
          ? DateTime.parse(map['dateNaissance'])
          : DateTime(1985, 1, 1),
      dateEmbauche: map['dateEmbauche'] != null
          ? DateTime.parse(map['dateEmbauche'])
          : DateTime(2020, 9, 1),
      email: map['email'] ?? '',
      telephone: map['telephone'] ?? '',
      departement: map['departement'] ?? 'Génie Logiciel',
      grade: TeacherGrade.values.firstWhere(
        (g) => g.name == map['grade'],
        orElse: () => TeacherGrade.maitre_assistant,
      ),
      contractType: TeacherContractType.values.firstWhere(
        (c) => c.name == map['contractType'],
        orElse: () => TeacherContractType.permanent,
      ),
      statut: TeacherStatus.values.firstWhere(
        (s) => s.name == map['statut'],
        orElse: () => TeacherStatus.actif,
      ),
      statusReason: map['statusReason'],
      specialites: (map['specialites'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      bureau: map['bureau'] ?? 'Bât. A - Bureau 101',
      permanence: map['permanence'] ?? 'Mar 10:00 - 12:00',
      maxWeeklyHours: (map['maxWeeklyHours'] as num?)?.toDouble(),
      isArchived: map['archived'] ?? false,
      avatarFileId: map['avatarFileId'],
      avatarUrl: map['avatarUrl'],
      availabilities: parsedAvail,
      assignments: (map['assignments'] as List<dynamic>?)
              ?.map((a) => TeacherCourseAssignment.fromMap(a))
              .toList() ??
          [],
      documents: (map['documents'] as List<dynamic>?)
              ?.map((d) => TeacherDocument.fromMap(d))
              .toList() ??
          [],
      dateCreation: map['dateCreation'] != null
          ? DateTime.parse(map['dateCreation'])
          : DateTime.now(),
    );
  }
}
