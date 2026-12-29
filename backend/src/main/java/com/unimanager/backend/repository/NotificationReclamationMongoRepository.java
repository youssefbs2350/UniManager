package com.unimanager.backend.repository;

import com.unimanager.backend.model.NotificationReclamation;
import org.springframework.data.mongodb.repository.MongoRepository;

import java.util.List;

public interface NotificationReclamationMongoRepository extends MongoRepository<NotificationReclamation, String> {
    List<NotificationReclamation> findByRecipientIdOrderByDateCreationDesc(String recipientId);
}
