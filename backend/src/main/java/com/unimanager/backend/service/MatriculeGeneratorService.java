package com.unimanager.backend.service;

import com.unimanager.backend.model.StudentType;
import com.unimanager.backend.repository.StudentMongoRepository;
import org.springframework.stereotype.Service;

import java.time.Year;

@Service
public class MatriculeGeneratorService {

    private final StudentMongoRepository repository;

    public MatriculeGeneratorService(StudentMongoRepository repository) {
        this.repository = repository;
    }

    /**
     * Génère un matricule structuré au format TYPE-ANNÉE-NUMÉRO
     * Exemples : ALTERNANT-2026-0001, INITIAL-2026-0002
     */
    public String generateUniqueMatricule(StudentType type) {
        String prefix = (type != null ? type : StudentType.initial).getMatriculePrefix();
        int year = Year.now().getValue();
        long sequence = repository.count() + 1;

        String candidate;
        do {
            candidate = String.format("%s-%d-%04d", prefix, year, sequence);
            sequence++;
        } while (repository.existsByMatriculeIgnoreCase(candidate));

        return candidate;
    }
}
