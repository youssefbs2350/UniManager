package com.unimanager.backend.model;

import jakarta.validation.constraints.NotBlank;
import org.springframework.data.annotation.Id;
import org.springframework.data.mongodb.core.mapping.Document;

import java.time.Instant;
import java.time.LocalDate;

@Document(collection = "absences")
public class AbsenceRecord {

    @Id
    private String id;

    @NotBlank(message = "L'étudiant est obligatoire")
    private String studentId;

    private String studentNom;
    private String sessionId;

    @NotBlank(message = "La matière est obligatoire")
    private String matiereNom;

    private String classe;
    private LocalDate date = LocalDate.now();
    private String heure = "08:30 - 10:30";
    private String statut = "non_justifiee"; // en_attente, justifiee, non_justifiee
    private String motifJustification;
    private String enseignantNom;
    private Instant dateCreation = Instant.now();

    public AbsenceRecord() {}

    public AbsenceRecord(
            String id, String studentId, String studentNom, String sessionId,
            String matiereNom, String classe, LocalDate date, String heure,
            String statut, String motifJustification, String enseignantNom) {
        this.id = id;
        this.studentId = studentId;
        this.studentNom = studentNom;
        this.sessionId = sessionId;
        this.matiereNom = matiereNom;
        this.classe = classe;
        this.date = date != null ? date : LocalDate.now();
        this.heure = heure != null ? heure : "08:30 - 10:30";
        this.statut = statut != null ? statut : "non_justifiee";
        this.motifJustification = motifJustification;
        this.enseignantNom = enseignantNom;
    }

    public String getId() { return id; }
    public void setId(String id) { this.id = id; }
    public String getStudentId() { return studentId; }
    public void setStudentId(String studentId) { this.studentId = studentId; }
    public String getStudentNom() { return studentNom; }
    public void setStudentNom(String studentNom) { this.studentNom = studentNom; }
    public String getSessionId() { return sessionId; }
    public void setSessionId(String sessionId) { this.sessionId = sessionId; }
    public String getMatiereNom() { return matiereNom; }
    public void setMatiereNom(String matiereNom) { this.matiereNom = matiereNom; }
    public String getClasse() { return classe; }
    public void setClasse(String classe) { this.classe = classe; }
    public LocalDate getDate() { return date; }
    public void setDate(LocalDate date) { this.date = date; }
    public String getHeure() { return heure; }
    public void setHeure(String heure) { this.heure = heure; }
    public String getStatut() { return statut; }
    public void setStatut(String statut) { this.statut = statut; }
    public String getMotifJustification() { return motifJustification; }
    public void setMotifJustification(String motifJustification) { this.motifJustification = motifJustification; }
    public String getEnseignantNom() { return enseignantNom; }
    public void setEnseignantNom(String enseignantNom) { this.enseignantNom = enseignantNom; }
    public Instant getDateCreation() { return dateCreation; }
    public void setDateCreation(Instant dateCreation) { this.dateCreation = dateCreation; }
}
