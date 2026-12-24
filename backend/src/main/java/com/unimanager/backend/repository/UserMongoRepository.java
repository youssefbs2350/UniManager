package com.unimanager.backend.repository;

import com.unimanager.backend.model.User;
import com.unimanager.backend.model.UserRole;
import org.springframework.data.mongodb.repository.MongoRepository;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;

@Repository
public interface UserMongoRepository extends MongoRepository<User, String> {
    Optional<User> findByEmailIgnoreCase(String email);
    boolean existsByEmailIgnoreCase(String email);
    List<User> findByRole(UserRole role);
    long countByRole(UserRole role);
    long countByActiveTrue();
}
