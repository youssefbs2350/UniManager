package com.unimanager.backend.model;

import org.springframework.data.annotation.Id;
import org.springframework.data.mongodb.core.mapping.Document;

import java.time.Instant;

@Document(collection = "user_sessions")
public class UserSession {

    @Id
    private String id;
    private String userEmail;
    private String deviceLabel;
    private Instant createdAt = Instant.now();
    private Instant lastActiveAt = Instant.now();
    private boolean revoked = false;

    public UserSession() {}

    public UserSession(String id, String userEmail, String deviceLabel) {
        this.id = id;
        this.userEmail = userEmail;
        this.deviceLabel = deviceLabel;
        this.createdAt = Instant.now();
        this.lastActiveAt = Instant.now();
        this.revoked = false;
    }

    public String getId() { return id; }
    public void setId(String id) { this.id = id; }

    public String getUserEmail() { return userEmail; }
    public void setUserEmail(String userEmail) { this.userEmail = userEmail; }

    public String getDeviceLabel() { return deviceLabel; }
    public void setDeviceLabel(String deviceLabel) { this.deviceLabel = deviceLabel; }

    public Instant getCreatedAt() { return createdAt; }
    public void setCreatedAt(Instant createdAt) { this.createdAt = createdAt; }

    public Instant getLastActiveAt() { return lastActiveAt; }
    public void setLastActiveAt(Instant lastActiveAt) { this.lastActiveAt = lastActiveAt; }

    public boolean isRevoked() { return revoked; }
    public void setRevoked(boolean revoked) { this.revoked = revoked; }
}
