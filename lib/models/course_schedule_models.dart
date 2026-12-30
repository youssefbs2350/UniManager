import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

enum RoomType {
  salle_cours,
  labo_info,
  amphi,
  salle_td;

  String get label {
    switch (this) {
      case RoomType.salle_cours:
        return 'Salle de cours';
      case RoomType.labo_info:
        return 'Labo Info';
      case RoomType.amphi:
        return 'Amphithéâtre';
      case RoomType.salle_td:
        return 'Salle TD';
    }
  }

  IconData get icon {
    switch (this) {
      case RoomType.salle_cours:
        return Icons.meeting_room_outlined;
      case RoomType.labo_info:
        return Icons.computer_rounded;
      case RoomType.amphi:
        return Icons.stadium_outlined;
      case RoomType.salle_td:
        return Icons.groups_outlined;
    }
  }
}

enum CourseStatus {
  planifie,
  en_cours,
  termine,
  annule;

  String get label {
    switch (this) {
      case CourseStatus.planifie:
        return 'Planifié';
      case CourseStatus.en_cours:
        return 'En cours';
      case CourseStatus.termine:
        return 'Terminé';
      case CourseStatus.annule:
        return 'Annulé';
    }
  }

  Color get color {
    switch (this) {
      case CourseStatus.planifie:
        return AppTheme.secondaryCyan;
      case CourseStatus.en_cours:
        return AppTheme.statusActive;
      case CourseStatus.termine:
        return AppTheme.statusGraduated;
      case CourseStatus.annule:
        return AppTheme.statusError;
    }
  }
}

enum SessionType {
  CM,
  TD,
  TP,
  Examen,
  Soutenance;

  String get label {
    switch (this) {
      case SessionType.CM:
        return 'CM';
      case SessionType.TD:
        return 'TD';
      case SessionType.TP:
        return 'TP';
      case SessionType.Examen:
        return 'Examen';
      case SessionType.Soutenance:
        return 'Soutenance';
    }
  }

  Color get color {
    switch (this) {
      case SessionType.CM:
        return AppTheme.primaryBlue;
      case SessionType.TD:
        return AppTheme.secondaryCyan;
      case SessionType.TP:
        return AppTheme.statusActive;
      case SessionType.Examen:
        return AppTheme.statusError;
      case SessionType.Soutenance:
        return AppTheme.accentIndigo;
    }
  }
}

enum SessionStatus {
  planifiee,
  confirmee,
  annulee,
  reportee;

  String get label {
    switch (this) {
      case SessionStatus.planifiee:
        return 'Planifiée';
      case SessionStatus.confirmee:
        return 'Confirmée';
      case SessionStatus.annulee:
        return 'Annulée';
      case SessionStatus.reportee:
        return 'Reportée';
    }
  }

  Color get color {
    switch (this) {
      case SessionStatus.planifiee:
        return AppTheme.secondaryCyan;
      case SessionStatus.confirmee:
        return AppTheme.statusActive;
      case SessionStatus.annulee:
        return AppTheme.statusError;
      case SessionStatus.reportee:
        return AppTheme.statusSuspended;
    }
  }
}

class SubjectModel {
  final String id;
  final String code;
  final String libelle;
  final double volumeHoraire;
  final double coefficient;
  final String filiere;
  final String niveau;
  final String semestre;
  final String description;
  final bool archived;

  SubjectModel({
    required this.id,
    required this.code,
    required this.libelle,
    required this.volumeHoraire,
    required this.coefficient,
    required this.filiere,
    this.niveau = 'Licence 3 (L3)',
    this.semestre = 'S1',
    this.description = '',
    this.archived = false,
  });

  factory SubjectModel.fromMap(Map<String, dynamic> map) => SubjectModel(
        id: map['id']?.toString() ?? '',
        code: map['code']?.toString() ?? '',
        libelle: map['libelle']?.toString() ?? '',
        volumeHoraire: (map['volumeHoraire'] as num?)?.toDouble() ?? 30.0,
        coefficient: (map['coefficient'] as num?)?.toDouble() ?? 1.0,
        filiere: map['filiere']?.toString() ?? '',
        niveau: map['niveau']?.toString() ?? 'Licence 3 (L3)',
        semestre: map['semestre']?.toString() ?? 'S1',
        description: map['description']?.toString() ?? '',
        archived: map['archived'] == true,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'code': code,
        'libelle': libelle,
        'volumeHoraire': volumeHoraire,
        'coefficient': coefficient,
        'filiere': filiere,
        'niveau': niveau,
        'semestre': semestre,
        'description': description,
        'archived': archived,
      };

  SubjectModel copyWith({
    String? id,
    String? code,
    String? libelle,
    double? volumeHoraire,
    double? coefficient,
    String? filiere,
    String? niveau,
    String? semestre,
    String? description,
    bool? archived,
  }) {
    return SubjectModel(
      id: id ?? this.id,
      code: code ?? this.code,
      libelle: libelle ?? this.libelle,
      volumeHoraire: volumeHoraire ?? this.volumeHoraire,
      coefficient: coefficient ?? this.coefficient,
      filiere: filiere ?? this.filiere,
      niveau: niveau ?? this.niveau,
      semestre: semestre ?? this.semestre,
      description: description ?? this.description,
      archived: archived ?? this.archived,
    );
  }
}

class RoomModel {
  final String id;
  final String code;
  final String nom;
  final String batiment;
  final RoomType type;
  final int capacite;
  final List<String> equipements;
  final bool disponible;
  final bool archived;

  RoomModel({
    required this.id,
    required this.code,
    required this.nom,
    required this.batiment,
    this.type = RoomType.salle_cours,
    required this.capacite,
    this.equipements = const [],
    this.disponible = true,
    this.archived = false,
  });

  factory RoomModel.fromMap(Map<String, dynamic> map) => RoomModel(
        id: map['id']?.toString() ?? '',
        code: map['code']?.toString() ?? '',
        nom: map['nom']?.toString() ?? '',
        batiment: map['batiment']?.toString() ?? '',
        type: RoomType.values.firstWhere(
          (t) => t.name == map['type'],
          orElse: () => RoomType.salle_cours,
        ),
        capacite: (map['capacite'] as num?)?.toInt() ?? 30,
        equipements: (map['equipements'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            [],
        disponible: map['disponible'] ?? true,
        archived: map['archived'] == true,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'code': code,
        'nom': nom,
        'batiment': batiment,
        'type': type.name,
        'capacite': capacite,
        'equipements': equipements,
        'disponible': disponible,
        'archived': archived,
      };

  RoomModel copyWith({
    String? id,
    String? code,
    String? nom,
    String? batiment,
    RoomType? type,
    int? capacite,
    List<String>? equipements,
    bool? disponible,
    bool? archived,
  }) {
    return RoomModel(
      id: id ?? this.id,
      code: code ?? this.code,
      nom: nom ?? this.nom,
      batiment: batiment ?? this.batiment,
      type: type ?? this.type,
      capacite: capacite ?? this.capacite,
      equipements: equipements ?? this.equipements,
      disponible: disponible ?? this.disponible,
      archived: archived ?? this.archived,
    );
  }
}

class CourseModel {
  final String id;
  final String matiereId;
  final String matiereCode;
  final String matiereLibelle;
  final String classe;
  final String groupe;
  final String? enseignantId;
  final String enseignantNom;
  final String filiere;
  final String anneeUniversitaire;
  final String semestre;
  final double volumeHorairePrevu;
  final CourseStatus statut;
  final bool archived;

  CourseModel({
    required this.id,
    required this.matiereId,
    required this.matiereCode,
    required this.matiereLibelle,
    required this.classe,
    this.groupe = 'Classe entière',
    this.enseignantId,
    required this.enseignantNom,
    this.filiere = '',
    this.anneeUniversitaire = '2026-2027',
    this.semestre = 'S1',
    this.volumeHorairePrevu = 30.0,
    this.statut = CourseStatus.en_cours,
    this.archived = false,
  });

  factory CourseModel.fromMap(Map<String, dynamic> map) => CourseModel(
        id: map['id']?.toString() ?? '',
        matiereId: map['matiereId']?.toString() ?? '',
        matiereCode: map['matiereCode']?.toString() ?? '',
        matiereLibelle: map['matiereLibelle']?.toString() ?? '',
        classe: map['classe']?.toString() ?? '',
        groupe: map['groupe']?.toString() ?? 'Classe entière',
        enseignantId: map['enseignantId']?.toString(),
        enseignantNom: map['enseignantNom']?.toString() ?? '',
        filiere: map['filiere']?.toString() ?? '',
        anneeUniversitaire: map['anneeUniversitaire']?.toString() ?? '2026-2027',
        semestre: map['semestre']?.toString() ?? 'S1',
        volumeHorairePrevu:
            (map['volumeHorairePrevu'] as num?)?.toDouble() ?? 30.0,
        statut: CourseStatus.values.firstWhere(
          (s) => s.name == map['statut'],
          orElse: () => CourseStatus.en_cours,
        ),
        archived: map['archived'] == true,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'matiereId': matiereId,
        'matiereCode': matiereCode,
        'matiereLibelle': matiereLibelle,
        'classe': classe,
        'groupe': groupe,
        'enseignantId': enseignantId,
        'enseignantNom': enseignantNom,
        'filiere': filiere,
        'anneeUniversitaire': anneeUniversitaire,
        'semestre': semestre,
        'volumeHorairePrevu': volumeHorairePrevu,
        'statut': statut.name,
        'archived': archived,
      };

  CourseModel copyWith({
    String? id,
    String? matiereId,
    String? matiereCode,
    String? matiereLibelle,
    String? classe,
    String? groupe,
    String? enseignantId,
    String? enseignantNom,
    String? filiere,
    String? anneeUniversitaire,
    String? semestre,
    double? volumeHorairePrevu,
    CourseStatus? statut,
    bool? archived,
  }) {
    return CourseModel(
      id: id ?? this.id,
      matiereId: matiereId ?? this.matiereId,
      matiereCode: matiereCode ?? this.matiereCode,
      matiereLibelle: matiereLibelle ?? this.matiereLibelle,
      classe: classe ?? this.classe,
      groupe: groupe ?? this.groupe,
      enseignantId: enseignantId ?? this.enseignantId,
      enseignantNom: enseignantNom ?? this.enseignantNom,
      filiere: filiere ?? this.filiere,
      anneeUniversitaire: anneeUniversitaire ?? this.anneeUniversitaire,
      semestre: semestre ?? this.semestre,
      volumeHorairePrevu: volumeHorairePrevu ?? this.volumeHorairePrevu,
      statut: statut ?? this.statut,
      archived: archived ?? this.archived,
    );
  }
}

class ScheduleSessionModel {
  final String id;
  final String? coursId;
  final String matiereId;
  final String matiereCode;
  final String matiereLibelle;
  final String classe;
  final String groupe;
  final String? enseignantId;
  final String enseignantNom;
  final String salleId;
  final String salleNom;
  final DateTime date;
  final String heureDebut; // "HH:mm"
  final String heureFin; // "HH:mm"
  final SessionType typeSeance;
  final SessionStatus statut;
  final String notes;

  ScheduleSessionModel({
    required this.id,
    this.coursId,
    required this.matiereId,
    this.matiereCode = '',
    this.matiereLibelle = '',
    required this.classe,
    this.groupe = 'Classe entière',
    this.enseignantId,
    required this.enseignantNom,
    required this.salleId,
    this.salleNom = '',
    required this.date,
    required this.heureDebut,
    required this.heureFin,
    this.typeSeance = SessionType.CM,
    this.statut = SessionStatus.planifiee,
    this.notes = '',
  });

  double get durationHours {
    final s = _toMinutes(heureDebut);
    final e = _toMinutes(heureFin);
    if (e <= s) return 0;
    return (e - s) / 60.0;
  }

  static int _toMinutes(String hhmm) {
    final parts = hhmm.split(':');
    if (parts.length != 2) return 0;
    final h = int.tryParse(parts[0]) ?? 0;
    final m = int.tryParse(parts[1]) ?? 0;
    return h * 60 + m;
  }

  String get dateIso =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  factory ScheduleSessionModel.fromMap(Map<String, dynamic> map) {
    final rawDate = map['date']?.toString() ?? '';
    final parsedDate = DateTime.tryParse(rawDate) ?? DateTime.now();
    return ScheduleSessionModel(
      id: map['id']?.toString() ?? '',
      coursId: map['coursId']?.toString(),
      matiereId: map['matiereId']?.toString() ?? '',
      matiereCode: map['matiereCode']?.toString() ?? '',
      matiereLibelle: map['matiereLibelle']?.toString() ?? '',
      classe: map['classe']?.toString() ?? '',
      groupe: map['groupe']?.toString() ?? 'Classe entière',
      enseignantId: map['enseignantId']?.toString(),
      enseignantNom: map['enseignantNom']?.toString() ?? '',
      salleId: map['salleId']?.toString() ?? '',
      salleNom: map['salleNom']?.toString() ?? '',
      date: DateTime(parsedDate.year, parsedDate.month, parsedDate.day),
      heureDebut: map['heureDebut']?.toString() ?? '08:30',
      heureFin: map['heureFin']?.toString() ?? '10:30',
      typeSeance: SessionType.values.firstWhere(
        (t) => t.name.toLowerCase() ==
            (map['typeSeance']?.toString() ?? '').toLowerCase(),
        orElse: () => SessionType.CM,
      ),
      statut: SessionStatus.values.firstWhere(
        (s) => s.name == map['statut'],
        orElse: () => SessionStatus.planifiee,
      ),
      notes: map['notes']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        if (coursId != null) 'coursId': coursId,
        'matiereId': matiereId,
        'matiereCode': matiereCode,
        'matiereLibelle': matiereLibelle,
        'classe': classe,
        'groupe': groupe,
        if (enseignantId != null) 'enseignantId': enseignantId,
        'enseignantNom': enseignantNom,
        'salleId': salleId,
        'salleNom': salleNom,
        'date': dateIso,
        'heureDebut': heureDebut,
        'heureFin': heureFin,
        'typeSeance': typeSeance.name,
        'statut': statut.name,
        'notes': notes,
      };

  ScheduleSessionModel copyWith({
    String? id,
    String? coursId,
    String? matiereId,
    String? matiereCode,
    String? matiereLibelle,
    String? classe,
    String? groupe,
    String? enseignantId,
    String? enseignantNom,
    String? salleId,
    String? salleNom,
    DateTime? date,
    String? heureDebut,
    String? heureFin,
    SessionType? typeSeance,
    SessionStatus? statut,
    String? notes,
  }) {
    return ScheduleSessionModel(
      id: id ?? this.id,
      coursId: coursId ?? this.coursId,
      matiereId: matiereId ?? this.matiereId,
      matiereCode: matiereCode ?? this.matiereCode,
      matiereLibelle: matiereLibelle ?? this.matiereLibelle,
      classe: classe ?? this.classe,
      groupe: groupe ?? this.groupe,
      enseignantId: enseignantId ?? this.enseignantId,
      enseignantNom: enseignantNom ?? this.enseignantNom,
      salleId: salleId ?? this.salleId,
      salleNom: salleNom ?? this.salleNom,
      date: date ?? this.date,
      heureDebut: heureDebut ?? this.heureDebut,
      heureFin: heureFin ?? this.heureFin,
      typeSeance: typeSeance ?? this.typeSeance,
      statut: statut ?? this.statut,
      notes: notes ?? this.notes,
    );
  }
}

class ScheduleConflict {
  final String type; // 'SALLE' | 'ENSEIGNANT' | 'CLASSE'
  final String date;
  final String resource;
  final String message;
  final ScheduleSessionModel sessionA;
  final ScheduleSessionModel sessionB;

  ScheduleConflict({
    required this.type,
    required this.date,
    required this.resource,
    required this.message,
    required this.sessionA,
    required this.sessionB,
  });

  factory ScheduleConflict.fromMap(Map<String, dynamic> map) => ScheduleConflict(
        type: map['type']?.toString() ?? 'CONFLIT',
        date: map['date']?.toString() ?? '',
        resource: map['resource']?.toString() ?? '',
        message: map['message']?.toString() ?? '',
        sessionA: ScheduleSessionModel.fromMap(
            Map<String, dynamic>.from(map['sessionA'] ?? {})),
        sessionB: ScheduleSessionModel.fromMap(
            Map<String, dynamic>.from(map['sessionB'] ?? {})),
      );
}
