package com.unimanager.backend.service;

import com.unimanager.backend.model.StudentType;
import com.unimanager.backend.repository.StudentMongoRepository;
import org.springframework.stereotype.Service;

@Service
public class MatriculeGeneratorService {

    private final StudentMongoRepository repository;

    public MatriculeGeneratorService(StudentMongoRepository repository) {
        this.repository = repository;
    }

    /**
     * Génère un matricule structuré au format PARCOURS_SPÉCIALITÉ_GENRE_ID
     * Exemples : ALT_GL_F_0001, INIT_IAD_M_0002
     */
    public String generateUniqueMatricule(StudentType type, String filiere, String genre) {
        String parcoursCode = (type == StudentType.alternant) ? "ALT" : "INIT";
        String specCode = resolveFiliereCode(filiere);
        String genreCode = (genre != null && genre.trim().equalsIgnoreCase("F")) ? "F" : "M";

        long sequence = repository.count() + 1;
        String candidate;
        do {
            candidate = String.format("%s_%s_%s_%04d", parcoursCode, specCode, genreCode, sequence);
            sequence++;
        } while (repository.existsByMatriculeIgnoreCase(candidate));

        return candidate;
    }

    public String resolveFiliereCode(String filiere) {
        if (filiere == null || filiere.isBlank()) return "GEN";
        String lower = filiere.toLowerCase();
        if (lower.contains("génie logiciel") || lower.contains("genie logiciel")) return "GL";
        if (lower.contains("intelligence artificielle") || lower.contains("data")) return "IAD";
        if (lower.contains("systèmes") || lower.contains("réseaux") || lower.contains("reseaux")) return "SRI";
        if (lower.contains("cybersécurité") || lower.contains("cybersecurite")) return "CYBER";
        if (lower.contains("management")) return "MSI";

        String cleaned = filiere.replaceAll("[^A-Za-z0-9]", "").toUpperCase();
        return cleaned.length() >= 3 ? cleaned.substring(0, 3) : cleaned;
    }
}
