package com.unimanager.backend.repository;

import com.unimanager.backend.model.Reclamation;
import org.springframework.data.mongodb.repository.MongoRepository;

import java.util.Optional;

public interface ReclamationMongoRepository extends MongoRepository<Reclamation, String> {
    boolean existsByReferenceIgnoreCase(String reference);
    Optional<Reclamation> findByReferenceIgnoreCase(String reference);
}
