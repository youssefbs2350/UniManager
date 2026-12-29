package com.unimanager.backend.repository;

import com.unimanager.backend.model.ReponseReclamation;
import org.springframework.data.mongodb.repository.MongoRepository;

import java.util.List;

public interface ReponseReclamationMongoRepository extends MongoRepository<ReponseReclamation, String> {
    List<ReponseReclamation> findByReclamationIdOrderByDateCreationAsc(String reclamationId);
}
