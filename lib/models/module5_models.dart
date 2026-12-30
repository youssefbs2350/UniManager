class Filiere {
  final String id;
  final String code;
  final String nom;
  final String departement;
  final int dureeAnnees;
  final String? responsable;
  final bool active;

  const Filiere({
    required this.id,
    required this.code,
    required this.nom,
    required this.departement,
    required this.dureeAnnees,
    this.responsable,
    this.active = true,
  });

  factory Filiere.fromJson(Map<String, dynamic> json) {
    return Filiere(
      id: (json['id'] ?? '').toString(),
      code: (json['code'] ?? '').toString(),
      nom: (json['nom'] ?? '').toString(),
      departement: (json['departement'] ?? '').toString(),
      dureeAnnees: (json['dureeAnnees'] as num?)?.toInt() ?? 3,
      responsable: json['responsable']?.toString(),
      active: json['active'] is bool ? json['active'] as bool : true,
    );
  }

  Map<String, dynamic> toJson() => {
        'code': code,
        'nom': nom,
        'departement': departement,
        'dureeAnnees': dureeAnnees,
        'responsable': responsable,
        'active': active,
      };
}

class AuditLogEntry {
  final String id;
  final String action;
  final String actorEmail;
  final String? targetEmail;
  final String details;
  final DateTime? timestamp;

  const AuditLogEntry({
    required this.id,
    required this.action,
    required this.actorEmail,
    this.targetEmail,
    required this.details,
    this.timestamp,
  });

  factory AuditLogEntry.fromJson(Map<String, dynamic> json) {
    return AuditLogEntry(
      id: (json['id'] ?? '').toString(),
      action: (json['action'] ?? '').toString(),
      actorEmail: (json['actorEmail'] ?? '').toString(),
      targetEmail: json['targetEmail']?.toString(),
      details: (json['details'] ?? '').toString(),
      timestamp: json['timestamp'] != null
          ? DateTime.tryParse(json['timestamp'].toString())
          : null,
    );
  }
}

class UserSessionInfo {
  final String id;
  final String userEmail;
  final String deviceLabel;
  final DateTime? createdAt;
  final DateTime? lastActiveAt;

  const UserSessionInfo({
    required this.id,
    required this.userEmail,
    required this.deviceLabel,
    this.createdAt,
    this.lastActiveAt,
  });

  factory UserSessionInfo.fromJson(Map<String, dynamic> json) {
    return UserSessionInfo(
      id: (json['id'] ?? '').toString(),
      userEmail: (json['userEmail'] ?? '').toString(),
      deviceLabel: (json['deviceLabel'] ?? 'Appareil').toString(),
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
      lastActiveAt: json['lastActiveAt'] != null
          ? DateTime.tryParse(json['lastActiveAt'].toString())
          : null,
    );
  }
}
