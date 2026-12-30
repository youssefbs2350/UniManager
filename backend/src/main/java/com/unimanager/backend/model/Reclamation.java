package com.unimanager.backend.model;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import org.springframework.data.annotation.Id;
import org.springframework.data.mongodb.core.index.CompoundIndex;
import org.springframework.data.mongodb.core.index.CompoundIndexes;
import org.springframework.data.mongodb.core.index.Indexed;
import org.springframework.data.mongodb.core.mapping.Document;

import java.time.Instant;

@Document(collection = "reclamations")
@CompoundIndexes({
    @CompoundIndex(name = "reclamation_requester_status", def = "{'requesterId': 1, 'status': 1}"),
    @CompoundIndex(name = "reclamation_category_priority", def = "{'category': 1, 'priority': 1}")
})
public class Reclamation {
    @Id
    private String id;

    @Indexed(unique = true)
    private String reference;

    @NotBlank(message = "L'objet est obligatoire")
    private String objet;

    @NotNull(message = "La catégorie est obligatoire")
    private ReclamationCategory category;

    @NotBlank(message = "La description est obligatoire")
    private String description;

    private ReclamationAttachment attachment;
    private String requesterId;
    private String requesterName;
    private String classe;
    private String matiereNom;
    private String noteId;
    private String noteSummary;
    private String sessionId;
    private String sessionSummary;
    private String assignedResponsibleId;
    private String assignedResponsibleName;

    private ReclamationPriority priority = ReclamationPriority.NORMALE;
    private ReclamationStatus status = ReclamationStatus.EN_ATTENTE;
    private Instant dateCreation = Instant.now();
    private Instant dateModification;
    private Instant dateCloture;
    private String justification;
    private Instant dateDerniereActivite = Instant.now();

    public String getId() { return id; }
    public void setId(String id) { this.id = id; }
    public String getReference() { return reference; }
    public void setReference(String reference) { this.reference = reference; }
    public String getObjet() { return objet; }
    public void setObjet(String objet) { this.objet = objet; }
    public ReclamationCategory getCategory() { return category; }
    public void setCategory(ReclamationCategory category) { this.category = category; }
    public String getDescription() { return description; }
    public void setDescription(String description) { this.description = description; }
    public ReclamationAttachment getAttachment() { return attachment; }
    public void setAttachment(ReclamationAttachment attachment) { this.attachment = attachment; }
    public String getRequesterId() { return requesterId; }
    public void setRequesterId(String requesterId) { this.requesterId = requesterId; }
    public String getRequesterName() { return requesterName; }
    public void setRequesterName(String requesterName) { this.requesterName = requesterName; }
    public String getClasse() { return classe; }
    public void setClasse(String classe) { this.classe = classe; }
    public String getMatiereNom() { return matiereNom; }
    public void setMatiereNom(String matiereNom) { this.matiereNom = matiereNom; }
    public String getNoteId() { return noteId; }
    public void setNoteId(String noteId) { this.noteId = noteId; }
    public String getNoteSummary() { return noteSummary; }
    public void setNoteSummary(String noteSummary) { this.noteSummary = noteSummary; }
    public String getSessionId() { return sessionId; }
    public void setSessionId(String sessionId) { this.sessionId = sessionId; }
    public String getSessionSummary() { return sessionSummary; }
    public void setSessionSummary(String sessionSummary) { this.sessionSummary = sessionSummary; }
    public String getAssignedResponsibleId() { return assignedResponsibleId; }
    public void setAssignedResponsibleId(String assignedResponsibleId) { this.assignedResponsibleId = assignedResponsibleId; }
    public String getAssignedResponsibleName() { return assignedResponsibleName; }
    public void setAssignedResponsibleName(String assignedResponsibleName) { this.assignedResponsibleName = assignedResponsibleName; }
    public ReclamationPriority getPriority() { return priority; }
    public void setPriority(ReclamationPriority priority) { this.priority = priority; }
    public ReclamationStatus getStatus() { return status; }
    public void setStatus(ReclamationStatus status) { this.status = status; }
    public Instant getDateCreation() { return dateCreation; }
    public void setDateCreation(Instant dateCreation) { this.dateCreation = dateCreation; }
    public Instant getDateModification() { return dateModification; }
    public void setDateModification(Instant dateModification) { this.dateModification = dateModification; }
    public Instant getDateCloture() { return dateCloture; }
    public void setDateCloture(Instant dateCloture) { this.dateCloture = dateCloture; }
    public String getJustification() { return justification; }
    public void setJustification(String justification) { this.justification = justification; }
    public Instant getDateDerniereActivite() { return dateDerniereActivite; }
    public void setDateDerniereActivite(Instant dateDerniereActivite) { this.dateDerniereActivite = dateDerniereActivite; }
}
