package com.unimanager.backend.model;

public enum UserRole {
    ADMINISTRATEUR,
    RESPONSABLE_PEDAGOGIQUE,
    ENSEIGNANT,
    ETUDIANT;

    public static UserRole fromHeader(String rawRole) {
        if (rawRole == null || rawRole.isBlank()) {
            return ADMINISTRATEUR;
        }
        String normalized = rawRole.trim()
                .toUpperCase()
                .replace("É", "E")
                .replace("È", "E")
                .replace(" ", "_");
        return switch (normalized) {
            case "ADMINISTRATEUR", "ADMIN" -> ADMINISTRATEUR;
            case "RESPONSABLE_PEDAGOGIQUE", "RESPONSABLE" -> RESPONSABLE_PEDAGOGIQUE;
            case "ENSEIGNANT", "PROFESSEUR" -> ENSEIGNANT;
            case "ETUDIANT" -> ETUDIANT;
            default -> throw new IllegalArgumentException("Rôle utilisateur inconnu : " + rawRole);
        };
    }
}
