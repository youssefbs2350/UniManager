package com.unimanager.backend.repository;

import com.unimanager.backend.model.AuditLog;
import org.springframework.data.mongodb.repository.MongoRepository;
import org.springframework.stereotype.Repository;

import java.util.List;

@Repository
public interface AuditLogMongoRepository extends MongoRepository<AuditLog, String> {
    List<AuditLog> findTop100ByOrderByTimestampDesc();
}
