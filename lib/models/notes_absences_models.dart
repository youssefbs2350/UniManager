enum AbsenceStatut {
  en_attente,
  justifiee,
  non_justifiee;

  String get label {
    switch (this) {
      case AbsenceStatut.en_attente:
        return 'En attente';
      case AbsenceStatut.justifiee:
        return 'Justifiée';
      case AbsenceStatut.non_justifiee:
        return 'Non justifiée';
    }
  }

  static AbsenceStatut fromRaw(String? raw) {
    return AbsenceStatut.values.firstWhere(
      (s) => s.name == raw,
      orElse: () => AbsenceStatut.non_justifiee,
    );
  }
}

class NoteRecordModel {
  final String id;
  final String studentId;
  final String studentNom;
  final String? matiereCode;
  final String matiereNom;
  final String classe;
  final double valeur;
  final double coefficient;
  final String type; // DS, TP, Examen
  final String semestre; // S1, S2
  final String academicYear;
  final int yearNumber;
  final DateTime date;
  final String? enseignantNom;

  const NoteRecordModel({
    required this.id,
    required this.studentId,
    required this.studentNom,
    this.matiereCode,
    required this.matiereNom,
    required this.classe,
    required this.valeur,
    this.coefficient = 1.0,
    this.type = 'DS',
    this.semestre = 'S1',
    this.academicYear = '2025-2026',
    this.yearNumber = 1,
    required this.date,
    this.enseignantNom,
  });

  factory NoteRecordModel.fromMap(Map<String, dynamic> map) {
    return NoteRecordModel(
      id: map['id']?.toString() ?? '',
      studentId: map['studentId']?.toString() ?? '',
      studentNom: map['studentNom']?.toString() ?? '',
      matiereCode: map['matiereCode']?.toString(),
      matiereNom: map['matiereNom']?.toString() ?? '',
      classe: map['classe']?.toString() ?? '',
      valeur: (map['valeur'] as num?)?.toDouble() ?? 0.0,
      coefficient: (map['coefficient'] as num?)?.toDouble() ?? 1.0,
      type: map['type']?.toString() ?? 'DS',
      semestre: map['semestre']?.toString() ?? 'S1',
      academicYear: map['academicYear']?.toString() ?? '2025-2026',
      yearNumber: (map['yearNumber'] as num?)?.toInt() ?? 1,
      date: map['date'] != null
          ? DateTime.tryParse(map['date'].toString()) ?? DateTime.now()
          : DateTime.now(),
      enseignantNom: map['enseignantNom']?.toString(),
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'studentId': studentId,
        'studentNom': studentNom,
        if (matiereCode != null) 'matiereCode': matiereCode,
        'matiereNom': matiereNom,
        'classe': classe,
        'valeur': valeur,
        'coefficient': coefficient,
        'type': type,
        'semestre': semestre,
        'academicYear': academicYear,
        'yearNumber': yearNumber,
        'date':
            '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}',
        if (enseignantNom != null) 'enseignantNom': enseignantNom,
      };

  NoteRecordModel copyWith({
    String? id,
    String? studentId,
    String? studentNom,
    String? matiereCode,
    String? matiereNom,
    String? classe,
    double? valeur,
    double? coefficient,
    String? type,
    String? semestre,
    String? academicYear,
    int? yearNumber,
    DateTime? date,
    String? enseignantNom,
  }) {
    return NoteRecordModel(
      id: id ?? this.id,
      studentId: studentId ?? this.studentId,
      studentNom: studentNom ?? this.studentNom,
      matiereCode: matiereCode ?? this.matiereCode,
      matiereNom: matiereNom ?? this.matiereNom,
      classe: classe ?? this.classe,
      valeur: valeur ?? this.valeur,
      coefficient: coefficient ?? this.coefficient,
      type: type ?? this.type,
      semestre: semestre ?? this.semestre,
      academicYear: academicYear ?? this.academicYear,
      yearNumber: yearNumber ?? this.yearNumber,
      date: date ?? this.date,
      enseignantNom: enseignantNom ?? this.enseignantNom,
    );
  }
}

class AbsenceRecordModel {
  final String id;
  final String studentId;
  final String studentNom;
  final String? sessionId;
  final String matiereNom;
  final String classe;
  final DateTime date;
  final String heure;
  final AbsenceStatut statut;
  final String? motifJustification;
  final String? enseignantNom;

  const AbsenceRecordModel({
    required this.id,
    required this.studentId,
    required this.studentNom,
    this.sessionId,
    required this.matiereNom,
    required this.classe,
    required this.date,
    this.heure = '08:30 - 10:30',
    this.statut = AbsenceStatut.non_justifiee,
    this.motifJustification,
    this.enseignantNom,
  });

  factory AbsenceRecordModel.fromMap(Map<String, dynamic> map) {
    return AbsenceRecordModel(
      id: map['id']?.toString() ?? '',
      studentId: map['studentId']?.toString() ?? '',
      studentNom: map['studentNom']?.toString() ?? '',
      sessionId: map['sessionId']?.toString(),
      matiereNom: map['matiereNom']?.toString() ?? '',
      classe: map['classe']?.toString() ?? '',
      date: map['date'] != null
          ? DateTime.tryParse(map['date'].toString()) ?? DateTime.now()
          : DateTime.now(),
      heure: map['heure']?.toString() ?? '08:30 - 10:30',
      statut: AbsenceStatut.fromRaw(map['statut']?.toString()),
      motifJustification: map['motifJustification']?.toString(),
      enseignantNom: map['enseignantNom']?.toString(),
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'studentId': studentId,
        'studentNom': studentNom,
        if (sessionId != null) 'sessionId': sessionId,
        'matiereNom': matiereNom,
        'classe': classe,
        'date':
            '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}',
        'heure': heure,
        'statut': statut.name,
        if (motifJustification != null) 'motifJustification': motifJustification,
        if (enseignantNom != null) 'enseignantNom': enseignantNom,
      };

  AbsenceRecordModel copyWith({
    String? id,
    String? studentId,
    String? studentNom,
    String? sessionId,
    String? matiereNom,
    String? classe,
    DateTime? date,
    String? heure,
    AbsenceStatut? statut,
    String? motifJustification,
    String? enseignantNom,
  }) {
    return AbsenceRecordModel(
      id: id ?? this.id,
      studentId: studentId ?? this.studentId,
      studentNom: studentNom ?? this.studentNom,
      sessionId: sessionId ?? this.sessionId,
      matiereNom: matiereNom ?? this.matiereNom,
      classe: classe ?? this.classe,
      date: date ?? this.date,
      heure: heure ?? this.heure,
      statut: statut ?? this.statut,
      motifJustification: motifJustification ?? this.motifJustification,
      enseignantNom: enseignantNom ?? this.enseignantNom,
    );
  }
}

class StudentAcademicRankingEntry {
  final String studentId;
  final String matricule;
  final String studentNom;
  final String classe;
  final double average;
  final int rank;
  final int totalClassmates;
  final int unjustifiedAbsences;

  const StudentAcademicRankingEntry({
    required this.studentId,
    required this.matricule,
    required this.studentNom,
    required this.classe,
    required this.average,
    required this.rank,
    required this.totalClassmates,
    required this.unjustifiedAbsences,
  });
}

class StudentRankingSummary {
  final String studentId;
  final String classe;
  final double average;
  final int classRank;
  final int classTotal;
  final double classAverage;
  final int facultyRank;
  final int facultyTotal;
  final double facultyAverage;

  const StudentRankingSummary({
    required this.studentId,
    required this.classe,
    required this.average,
    required this.classRank,
    required this.classTotal,
    required this.classAverage,
    required this.facultyRank,
    required this.facultyTotal,
    required this.facultyAverage,
  });
}
