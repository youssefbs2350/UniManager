package com.unimanager.backend.model;

import org.springframework.data.annotation.Id;
import org.springframework.data.mongodb.core.index.CompoundIndex;
import org.springframework.data.mongodb.core.mapping.Document;
import java.time.Instant;

@Document(collection = "notifications_reclamations")
@CompoundIndex(name = "notification_recipient_date", def = "{'recipientId': 1, 'dateCreation': -1}")
public class NotificationReclamation {
    @Id
    private String id;
    private String recipientId;
    private String reclamationId;
    private String title;
    private String message;
    private boolean read;
    private Instant dateCreation = Instant.now();

    public String getId() { return id; }
    public void setId(String id) { this.id = id; }
    public String getRecipientId() { return recipientId; }
    public void setRecipientId(String recipientId) { this.recipientId = recipientId; }
    public String getReclamationId() { return reclamationId; }
    public void setReclamationId(String reclamationId) { this.reclamationId = reclamationId; }
    public String getTitle() { return title; }
    public void setTitle(String title) { this.title = title; }
    public String getMessage() { return message; }
    public void setMessage(String message) { this.message = message; }
    public boolean isRead() { return read; }
    public void setRead(boolean read) { this.read = read; }
    public Instant getDateCreation() { return dateCreation; }
    public void setDateCreation(Instant dateCreation) { this.dateCreation = dateCreation; }
}
