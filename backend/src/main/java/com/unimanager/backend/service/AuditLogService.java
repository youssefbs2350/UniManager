package com.unimanager.backend.service;

import com.unimanager.backend.model.AuditLog;
import com.unimanager.backend.repository.AuditLogMongoRepository;
import org.springframework.stereotype.Service;

import java.util.List;

@Service
public class AuditLogService {

    private final AuditLogMongoRepository repository;

    public AuditLogService(AuditLogMongoRepository repository) {
        this.repository = repository;
    }

    public void log(String action, String actorEmail, String targetEmail, String details) {
        repository.save(new AuditLog(action, actorEmail, targetEmail, details));
    }

    public List<AuditLog> getRecentLogs(String actionFilter, String query) {
        List<AuditLog> logs = repository.findTop100ByOrderByTimestampDesc();

        if (actionFilter != null && !actionFilter.isBlank() && !"ALL".equalsIgnoreCase(actionFilter)) {
            logs = logs.stream()
                    .filter(l -> actionFilter.equalsIgnoreCase(l.getAction()))
                    .toList();
        }

        if (query != null && !query.isBlank()) {
            String q = query.trim().toLowerCase();
            logs = logs.stream().filter(l ->
                    (l.getActorEmail() != null && l.getActorEmail().toLowerCase().contains(q)) ||
                    (l.getTargetEmail() != null && l.getTargetEmail().toLowerCase().contains(q)) ||
                    (l.getDetails() != null && l.getDetails().toLowerCase().contains(q)) ||
                    (l.getAction() != null && l.getAction().toLowerCase().contains(q))
            ).toList();
        }

        return logs;
    }
}
