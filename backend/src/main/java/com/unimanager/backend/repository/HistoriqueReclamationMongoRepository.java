package com.unimanager.backend.repository;

import com.unimanager.backend.model.HistoriqueReclamation;
import org.springframework.data.mongodb.repository.MongoRepository;

import java.util.List;

public interface HistoriqueReclamationMongoRepository extends MongoRepository<HistoriqueReclamation, String> {
    List<HistoriqueReclamation> findByReclamationIdOrderByDateActionAsc(String reclamationId);
}
