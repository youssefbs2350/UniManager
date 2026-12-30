import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

enum UserRole {
  admin,
  enseignant,
  scolarite,
  etudiant;

  String get apiValue => name.toUpperCase();

  String get label {
    switch (this) {
      case UserRole.admin:
        return 'Administrateur';
      case UserRole.enseignant:
        return 'Enseignant';
      case UserRole.scolarite:
        return 'Scolarité';
      case UserRole.etudiant:
        return 'Étudiant';
    }
  }

  Color get color {
    switch (this) {
      case UserRole.admin:
        return AppTheme.primaryBlue;
      case UserRole.enseignant:
        return AppTheme.accentIndigo;
      case UserRole.scolarite:
        return AppTheme.secondaryCyan;
      case UserRole.etudiant:
        return AppTheme.statusActive;
    }
  }

  IconData get icon {
    switch (this) {
      case UserRole.admin:
        return Icons.admin_panel_settings_rounded;
      case UserRole.enseignant:
        return Icons.badge_rounded;
      case UserRole.scolarite:
        return Icons.assignment_ind_rounded;
      case UserRole.etudiant:
        return Icons.school_rounded;
    }
  }

  static UserRole fromApi(String? value) {
    if (value == null) return UserRole.etudiant;
    switch (value.trim().toUpperCase()) {
      case 'ADMIN':
      case 'ADMINISTRATEUR':
        return UserRole.admin;
      case 'ENSEIGNANT':
        return UserRole.enseignant;
      case 'SCOLARITE':
      case 'RESPONSABLE_PEDAGOGIQUE':
        return UserRole.scolarite;
      case 'ETUDIANT':
      default:
        return UserRole.etudiant;
    }
  }
}

class AuthUser {
  final String id;
  final String nom;
  final String prenom;
  final String email;
  final UserRole role;
  final String? telephone;
  final String? departement;
  final String? matricule;
  final String? avatarFileId;
  final bool active;
  final bool emailVerified;
  final bool mustChangePassword;
  final bool twoFactorEnabled;
  final bool locked;
  final DateTime? createdAt;
  final DateTime? lastLoginAt;

  const AuthUser({
    required this.id,
    required this.nom,
    required this.prenom,
    required this.email,
    required this.role,
    this.telephone,
    this.departement,
    this.matricule,
    this.avatarFileId,
    this.active = true,
    this.emailVerified = true,
    this.mustChangePassword = false,
    this.twoFactorEnabled = false,
    this.locked = false,
    this.createdAt,
    this.lastLoginAt,
  });

  String get fullName => '$prenom $nom'.trim();

  String get initials {
    final p = prenom.isNotEmpty ? prenom[0].toUpperCase() : '';
    final n = nom.isNotEmpty ? nom[0].toUpperCase() : '';
    return '$p$n'.isEmpty ? 'U' : '$p$n';
  }

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    return AuthUser(
      id: (json['id'] ?? '').toString(),
      nom: (json['nom'] ?? '').toString(),
      prenom: (json['prenom'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      role: UserRole.fromApi(json['role']?.toString()),
      telephone: json['telephone']?.toString(),
      departement: json['departement']?.toString(),
      matricule: json['matricule']?.toString(),
      avatarFileId: json['avatarFileId']?.toString(),
      active: json['active'] is bool ? json['active'] as bool : true,
      emailVerified:
          json['emailVerified'] is bool ? json['emailVerified'] as bool : true,
      mustChangePassword: json['mustChangePassword'] == true,
      twoFactorEnabled: json['twoFactorEnabled'] == true,
      locked: json['locked'] == true,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
      lastLoginAt: json['lastLoginAt'] != null
          ? DateTime.tryParse(json['lastLoginAt'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'nom': nom,
        'prenom': prenom,
        'email': email,
        'role': role.apiValue,
        'telephone': telephone,
        'departement': departement,
        'matricule': matricule,
        'avatarFileId': avatarFileId,
        'active': active,
        'emailVerified': emailVerified,
        'mustChangePassword': mustChangePassword,
        'twoFactorEnabled': twoFactorEnabled,
      };

  AuthUser copyWith({
    String? id,
    String? nom,
    String? prenom,
    String? email,
    UserRole? role,
    String? telephone,
    String? departement,
    String? matricule,
    String? avatarFileId,
    bool? active,
    bool? emailVerified,
    bool? mustChangePassword,
    bool? twoFactorEnabled,
    bool? locked,
    DateTime? createdAt,
    DateTime? lastLoginAt,
  }) {
    return AuthUser(
      id: id ?? this.id,
      nom: nom ?? this.nom,
      prenom: prenom ?? this.prenom,
      email: email ?? this.email,
      role: role ?? this.role,
      telephone: telephone ?? this.telephone,
      departement: departement ?? this.departement,
      matricule: matricule ?? this.matricule,
      avatarFileId: avatarFileId ?? this.avatarFileId,
      active: active ?? this.active,
      emailVerified: emailVerified ?? this.emailVerified,
      mustChangePassword: mustChangePassword ?? this.mustChangePassword,
      twoFactorEnabled: twoFactorEnabled ?? this.twoFactorEnabled,
      locked: locked ?? this.locked,
      createdAt: createdAt ?? this.createdAt,
      lastLoginAt: lastLoginAt ?? this.lastLoginAt,
    );
  }
}
