package com.unimanager.backend.repository;

import com.unimanager.backend.model.Filiere;
import org.springframework.data.mongodb.repository.MongoRepository;
import org.springframework.stereotype.Repository;

import java.util.Optional;

@Repository
public interface FiliereMongoRepository extends MongoRepository<Filiere, String> {
    Optional<Filiere> findByCodeIgnoreCase(String code);
    boolean existsByCodeIgnoreCase(String code);
}
