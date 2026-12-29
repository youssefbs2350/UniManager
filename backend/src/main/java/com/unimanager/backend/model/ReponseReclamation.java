package com.unimanager.backend.model;

import org.springframework.data.annotation.Id;
import org.springframework.data.mongodb.core.index.CompoundIndex;
import org.springframework.data.mongodb.core.mapping.Document;

import java.time.Instant;

@Document(collection = "reponses")
@CompoundIndex(name = "response_reclamation_date", def = "{'reclamationId': 1, 'dateCreation': -1}")
public class ReponseReclamation {
    @Id
    private String id;
    private String reclamationId;
    private String authorId;
    private String authorName;
    private String message;
    private boolean additionalInfoRequest;
    private ReclamationAttachment attachment;
    private Instant dateCreation = Instant.now();

    public String getId() { return id; }
    public void setId(String id) { this.id = id; }
    public String getReclamationId() { return reclamationId; }
    public void setReclamationId(String reclamationId) { this.reclamationId = reclamationId; }
    public String getAuthorId() { return authorId; }
    public void setAuthorId(String authorId) { this.authorId = authorId; }
    public String getAuthorName() { return authorName; }
    public void setAuthorName(String authorName) { this.authorName = authorName; }
    public String getMessage() { return message; }
    public void setMessage(String message) { this.message = message; }
    public boolean isAdditionalInfoRequest() { return additionalInfoRequest; }
    public void setAdditionalInfoRequest(boolean additionalInfoRequest) { this.additionalInfoRequest = additionalInfoRequest; }
    public ReclamationAttachment getAttachment() { return attachment; }
    public void setAttachment(ReclamationAttachment attachment) { this.attachment = attachment; }
    public Instant getDateCreation() { return dateCreation; }
    public void setDateCreation(Instant dateCreation) { this.dateCreation = dateCreation; }
}
