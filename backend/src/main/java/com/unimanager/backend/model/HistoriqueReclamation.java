package com.unimanager.backend.model;

import org.springframework.data.annotation.Id;
import org.springframework.data.mongodb.core.index.CompoundIndex;
import org.springframework.data.mongodb.core.mapping.Document;

import java.time.Instant;

@Document(collection = "historique_reclamations")
@CompoundIndex(name = "history_reclamation_date", def = "{'reclamationId': 1, 'dateAction': -1}")
public class HistoriqueReclamation {
    @Id
    private String id;
    private String reclamationId;
    private String action;
    private String details;
    private String actorId;
    private String actorName;
    private Instant dateAction = Instant.now();

    public HistoriqueReclamation() {}

    public HistoriqueReclamation(String reclamationId, String action, String details, String actorId, String actorName) {
        this.reclamationId = reclamationId;
        this.action = action;
        this.details = details;
        this.actorId = actorId;
        this.actorName = actorName;
    }

    public String getId() { return id; }
    public void setId(String id) { this.id = id; }
    public String getReclamationId() { return reclamationId; }
    public void setReclamationId(String reclamationId) { this.reclamationId = reclamationId; }
    public String getAction() { return action; }
    public void setAction(String action) { this.action = action; }
    public String getDetails() { return details; }
    public void setDetails(String details) { this.details = details; }
    public String getActorId() { return actorId; }
    public void setActorId(String actorId) { this.actorId = actorId; }
    public String getActorName() { return actorName; }
    public void setActorName(String actorName) { this.actorName = actorName; }
    public Instant getDateAction() { return dateAction; }
    public void setDateAction(Instant dateAction) { this.dateAction = dateAction; }
}
