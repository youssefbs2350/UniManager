package com.unimanager.backend.service;

import com.unimanager.backend.model.Filiere;
import com.unimanager.backend.repository.FiliereMongoRepository;
import org.springframework.stereotype.Service;

import java.time.Instant;
import java.util.Comparator;
import java.util.List;

@Service
public class FiliereService {

    private final FiliereMongoRepository repository;
    private final AuditLogService auditLogService;

    public FiliereService(FiliereMongoRepository repository, AuditLogService auditLogService) {
        this.repository = repository;
        this.auditLogService = auditLogService;
    }

    public List<Filiere> getAllFilieres() {
        return repository.findAll().stream()
                .sorted(Comparator.comparing(Filiere::getNom, String.CASE_INSENSITIVE_ORDER))
                .toList();
    }

    public Filiere createFiliere(Filiere filiere, String actorEmail) {
        String cleanCode = filiere.getCode().trim().toUpperCase();
        if (repository.existsByCodeIgnoreCase(cleanCode)) {
            throw new IllegalArgumentException("Une filière avec le code " + cleanCode + " existe déjà.");
        }
        filiere.setCode(cleanCode);
        filiere.setNom(filiere.getNom().trim());
        filiere.setDepartement(filiere.getDepartement().trim());
        if (filiere.getCreatedAt() == null) {
            filiere.setCreatedAt(Instant.now());
        }
        Filiere saved = repository.save(filiere);
        auditLogService.log("FILIERE_CREATED", actorEmail, cleanCode, "Filière créée : " + saved.getNom());
        return saved;
    }

    public Filiere updateFiliere(String id, Filiere updated, String actorEmail) {
        Filiere existing = repository.findById(id)
                .orElseThrow(() -> new IllegalArgumentException("Filière introuvable."));
        String cleanCode = updated.getCode().trim().toUpperCase();
        if (!existing.getCode().equalsIgnoreCase(cleanCode) && repository.existsByCodeIgnoreCase(cleanCode)) {
            throw new IllegalArgumentException("Une filière avec le code " + cleanCode + " existe déjà.");
        }
        existing.setCode(cleanCode);
        existing.setNom(updated.getNom().trim());
        existing.setDepartement(updated.getDepartement().trim());
        existing.setDureeAnnees(updated.getDureeAnnees());
        existing.setResponsable(updated.getResponsable());
        existing.setActive(updated.isActive());
        Filiere saved = repository.save(existing);
        auditLogService.log("FILIERE_UPDATED", actorEmail, cleanCode, "Filière mise à jour : " + saved.getNom());
        return saved;
    }

    public void deleteFiliere(String id, String actorEmail) {
        Filiere existing = repository.findById(id)
                .orElseThrow(() -> new IllegalArgumentException("Filière introuvable."));
        repository.deleteById(id);
        auditLogService.log("FILIERE_DELETED", actorEmail, existing.getCode(), "Filière supprimée : " + existing.getNom());
    }
}
