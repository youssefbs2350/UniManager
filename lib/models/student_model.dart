import 'dart:typed_data';

enum StudentType {
  alternant,
  initial;

  String get label {
    switch (this) {
      case StudentType.alternant:
        return 'Alternant';
      case StudentType.initial:
        return 'Formation initiale';
    }
  }

  String get shortTag {
    switch (this) {
      case StudentType.alternant:
        return 'ALT';
      case StudentType.initial:
        return 'INIT';
    }
  }

  String get matriculePrefix {
    switch (this) {
      case StudentType.alternant:
        return 'ALTERNANT';
      case StudentType.initial:
        return 'INITIAL';
    }
  }
}

enum StudentStatus {
  en_cours,
  suspendu,
  diplome;

  String get label {
    switch (this) {
      case StudentStatus.en_cours:
        return 'En cours';
      case StudentStatus.suspendu:
        return 'Suspendu';
      case StudentStatus.diplome:
        return 'Diplômé';
    }
  }
}

enum AnnualResult {
  en_attente,
  admis,
  redoublant;

  String get label {
    switch (this) {
      case AnnualResult.en_attente:
        return 'En attente';
      case AnnualResult.admis:
        return 'Admis';
      case AnnualResult.redoublant:
        return 'Redoublant';
    }
  }
}

class SubjectGrade {
  final String subjectCode;
  final String subjectName;
  final double coefficient;
  final double grade;

  SubjectGrade({
    required this.subjectCode,
    required this.subjectName,
    required this.coefficient,
    required this.grade,
  });

  Map<String, dynamic> toMap() => {
        'subjectCode': subjectCode,
        'subjectName': subjectName,
        'coefficient': coefficient,
        'grade': grade,
      };

  factory SubjectGrade.fromMap(Map<String, dynamic> map) => SubjectGrade(
        subjectCode: map['subjectCode'] ?? '',
        subjectName: map['subjectName'] ?? '',
        coefficient: (map['coefficient'] as num?)?.toDouble() ?? 1.0,
        grade: (map['grade'] as num?)?.toDouble() ?? 0.0,
      );
}

class StudentDocument {
  final String id;
  final String title;
  final String category; // 'Identité', 'Baccalauréat', 'Attestation', 'Médical', 'Administratif'
  final String fileName;
  final String? fileId; // ID GridFS MongoDB
  final DateTime uploadDate;
  final bool isVerified;

  StudentDocument({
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

  factory StudentDocument.fromMap(Map<String, dynamic> map) => StudentDocument(
        id: map['id'] ?? '',
        title: map['title'] ?? '',
        category: map['category'] ?? '',
        fileName: map['fileName'] ?? map['file_name'] ?? '',
        fileId: map['fileId'],
        uploadDate: DateTime.parse(map['uploadDate'] ?? map['upload_date']),
        isVerified: map['verified'] ?? map['is_verified'] ?? true,
      );
}

class AcademicYearRecord {
  final String academicYear; // e.g. "2024-2025"
  final int yearNumber; // 1, 2, 3...
  final String level; // "Licence 2"
  final String className; // "L2 INFO-A"
  final double average; // e.g. 16.20
  final int? rank; // e.g. 1
  final int? totalStudents; // e.g. 38
  final AnnualResult annualResult;
  final String mention; // "Très Bien"
  final String decision; // "Admis"
  final List<SubjectGrade> grades;

  AcademicYearRecord({
    required this.academicYear,
    this.yearNumber = 1,
    required this.level,
    required this.className,
    required this.average,
    this.rank,
    this.totalStudents,
    this.annualResult = AnnualResult.admis,
    required this.mention,
    required this.decision,
    this.grades = const [],
  });

  Map<String, dynamic> toMap() => {
        'academicYear': academicYear,
        'yearNumber': yearNumber,
        'level': level,
        'className': className,
        'average': average,
        'rank': rank,
        'totalStudents': totalStudents,
        'annualResult': annualResult.name,
        'mention': mention,
        'decision': decision,
        'grades': grades.map((g) => g.toMap()).toList(),
      };

  factory AcademicYearRecord.fromMap(Map<String, dynamic> map) => AcademicYearRecord(
        academicYear: map['academicYear'] ?? map['academic_year'] ?? '',
        yearNumber: map['yearNumber'] ?? 1,
        level: map['level'] ?? '',
        className: map['className'] ?? map['class_name'] ?? '',
        average: (map['average'] as num?)?.toDouble() ?? 0.0,
        rank: map['rank'],
        totalStudents: map['totalStudents'],
        annualResult: AnnualResult.values.firstWhere(
          (r) => r.name == map['annualResult'],
          orElse: () => AnnualResult.admis,
        ),
        mention: map['mention'] ?? '',
        decision: map['decision'] ?? '',
        grades: (map['grades'] as List<dynamic>?)
                ?.map((g) => SubjectGrade.fromMap(g))
                .toList() ??
            [],
      );
}

class Student {
  final String id; // Identifiant technique immuable
  final String matricule; // Format TYPE-ANNÉE-NUMÉRO (ex: ALTERNANT-2026-0001)
  final StudentType studentType;
  final List<String> matriculeHistory;
  final String nom;
  final String prenom;
  final DateTime dateNaissance;
  final String email; // Unique parmi les comptes actifs
  final String telephone;
  final String filiere; // e.g. "Génie Logiciel"
  final String niveau; // e.g. "Licence 3 (L3)"
  final String classe; // e.g. "L3-GL-A"
  final int currentYear;
  final int programDurationYears; // Licence: 3, Mastère: 2
  final StudentStatus statut;
  final String? suspensionReason;
  final bool isArchived;
  final String? avatarFileId;
  final String? avatarUrl;
  final Uint8List? avatarBytes;
  final String genre; // 'M' ou 'F'
  final String adresse;
  final List<StudentDocument> documents;
  final List<AcademicYearRecord> historique;
  final DateTime dateCreation;

  Student({
    required this.id,
    required this.matricule,
    this.studentType = StudentType.initial,
    this.matriculeHistory = const [],
    required this.nom,
    required this.prenom,
    required this.dateNaissance,
    required this.email,
    required this.telephone,
    required this.filiere,
    required this.niveau,
    required this.classe,
    this.currentYear = 1,
    this.programDurationYears = 3,
    required this.statut,
    this.suspensionReason,
    this.isArchived = false,
    this.avatarFileId,
    this.avatarUrl,
    this.avatarBytes,
    this.genre = 'M',
    this.adresse = 'Campus Universitaire',
    this.documents = const [],
    this.historique = const [],
    DateTime? dateCreation,
  }) : dateCreation = dateCreation ?? DateTime.now();

  String get nomComplet => '$prenom $nom'.trim();

  String get initials {
    final p = prenom.trim().isNotEmpty ? prenom.trim()[0].toUpperCase() : '?';
    final n = nom.trim().isNotEmpty ? nom.trim()[0].toUpperCase() : '';
    return '$p$n';
  }

  AcademicYearRecord? get latestRecord =>
      historique.isEmpty ? null : historique.last;

  double? get latestAverage => latestRecord?.average;
  int? get latestRank => latestRecord?.rank;
  int? get latestTotalStudents => latestRecord?.totalStudents;
  AnnualResult get latestAnnualResult =>
      latestRecord?.annualResult ?? AnnualResult.en_attente;

  /// Moyenne générale sur l'ensemble du parcours (toutes les années)
  double? get cumulativeAverage {
    if (historique.isEmpty) return null;
    final sum = historique.fold<double>(0.0, (acc, r) => acc + r.average);
    return sum / historique.length;
  }

  /// Meilleur classement obtenu durant le parcours
  int? get bestRank {
    final ranks = historique.where((r) => r.rank != null).map((r) => r.rank!);
    if (ranks.isEmpty) return null;
    return ranks.reduce((a, b) => a < b ? a : b);
  }

  /// Nombre d'années validées avec relevé complet (notes + moyenne >= 10 + classement)
  int get completedYearsCount {
    int count = 0;
    for (int y = 1; y <= programDurationYears; y++) {
      final rec = historique.where((r) => r.yearNumber == y).firstOrNull;
      if (rec != null &&
          rec.annualResult == AnnualResult.admis &&
          rec.average >= 10.0 &&
          rec.rank != null &&
          rec.totalStudents != null &&
          rec.grades.isNotEmpty) {
        count++;
      }
    }
    return count;
  }

  bool get hasCompleteTranscriptsForGraduation =>
      completedYearsCount >= programDurationYears && programDurationYears > 0;

  String get latestClassification {
    if (latestRecord != null && latestRecord!.mention.isNotEmpty) {
      return latestRecord!.mention;
    }
    final avg = latestAverage;
    if (avg == null) return 'En attente';
    if (avg >= 16) return 'Très Bien';
    if (avg >= 14) return 'Bien';
    if (avg >= 12) return 'Assez Bien';
    if (avg >= 10) return 'Passable';
    return 'Insuffisant';
  }

  int get remainingYears {
    if (statut == StudentStatus.diplome) return 0;
    return (programDurationYears - currentYear)
        .clamp(0, programDurationYears);
  }

  String get remainingYearsLabel {
    if (statut == StudentStatus.diplome) {
      return 'Parcours terminé (Diplômé)';
    }
    if (remainingYears == 0) {
      return 'Dernière année en cours';
    }
    return 'Reste $remainingYears an${remainingYears > 1 ? 's' : ''}';
  }

  double get progressRatio {
    if (statut == StudentStatus.diplome) return 1.0;
    if (programDurationYears <= 0) return 0.0;
    return (currentYear / programDurationYears).clamp(0.0, 1.0);
  }

  Student copyWith({
    String? id,
    String? matricule,
    StudentType? studentType,
    List<String>? matriculeHistory,
    String? nom,
    String? prenom,
    DateTime? dateNaissance,
    String? email,
    String? telephone,
    String? filiere,
    String? niveau,
    String? classe,
    int? currentYear,
    int? programDurationYears,
    StudentStatus? statut,
    String? suspensionReason,
    bool? isArchived,
    String? avatarFileId,
    String? avatarUrl,
    Uint8List? avatarBytes,
    String? genre,
    String? adresse,
    List<StudentDocument>? documents,
    List<AcademicYearRecord>? historique,
  }) {
    return Student(
      id: id ?? this.id,
      matricule: matricule ?? this.matricule,
      studentType: studentType ?? this.studentType,
      matriculeHistory: matriculeHistory ?? this.matriculeHistory,
      nom: nom ?? this.nom,
      prenom: prenom ?? this.prenom,
      dateNaissance: dateNaissance ?? this.dateNaissance,
      email: email ?? this.email,
      telephone: telephone ?? this.telephone,
      filiere: filiere ?? this.filiere,
      niveau: niveau ?? this.niveau,
      classe: classe ?? this.classe,
      currentYear: currentYear ?? this.currentYear,
      programDurationYears: programDurationYears ?? this.programDurationYears,
      statut: statut ?? this.statut,
      suspensionReason: suspensionReason ?? this.suspensionReason,
      isArchived: isArchived ?? this.isArchived,
      avatarFileId: avatarFileId ?? this.avatarFileId,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      avatarBytes: avatarBytes ?? this.avatarBytes,
      genre: genre ?? this.genre,
      adresse: adresse ?? this.adresse,
      documents: documents ?? this.documents,
      historique: historique ?? this.historique,
      dateCreation: dateCreation,
    );
  }
}
