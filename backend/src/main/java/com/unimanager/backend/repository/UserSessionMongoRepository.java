package com.unimanager.backend.repository;

import com.unimanager.backend.model.UserSession;
import org.springframework.data.mongodb.repository.MongoRepository;
import org.springframework.stereotype.Repository;

import java.util.List;

@Repository
public interface UserSessionMongoRepository extends MongoRepository<UserSession, String> {
    List<UserSession> findByUserEmailIgnoreCaseAndRevokedFalseOrderByLastActiveAtDesc(String userEmail);
}
