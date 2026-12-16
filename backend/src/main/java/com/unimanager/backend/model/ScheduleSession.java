package com.unimanager.backend.model;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import org.springframework.data.annotation.Id;
import org.springframework.data.mongodb.core.mapping.Document;

import java.time.Instant;
import java.time.LocalDate;

@Document(collection = "sessions")
public class ScheduleSession {

    @Id
    private String id;

    private String coursId;

    @NotBlank(message = "La matière est obligatoire")
    private String matiereId;

    private String matiereCode;
    private String matiereLibelle;

    @NotBlank(message = "La classe est obligatoire")
    private String classe;

    private String groupe = "Classe entière";
    private String enseignantId;

    @NotBlank(message = "L'enseignant est obligatoire")
    private String enseignantNom;

    @NotBlank(message = "La salle est obligatoire")
    private String salleId;

    private String salleNom;

    @NotNull(message = "La date de la séance est obligatoire")
    private LocalDate date;

    @NotBlank(message = "L'heure de début est obligatoire")
    private String heureDebut; // Format HH:mm

    @NotBlank(message = "L'heure de fin est obligatoire")
    private String heureFin; // Format HH:mm

    private SessionType typeSeance = SessionType.CM;
    private SessionStatus statut = SessionStatus.planifiee;
    private String notes = "";
    private Instant dateCreation = Instant.now();

    public ScheduleSession() {}

    public String getId() { return id; }
    public void setId(String id) { this.id = id; }

    public String getCoursId() { return coursId; }
    public void setCoursId(String coursId) { this.coursId = coursId; }

    public String getMatiereId() { return matiereId; }
    public void setMatiereId(String matiereId) { this.matiereId = matiereId; }

    public String getMatiereCode() { return matiereCode; }
    public void setMatiereCode(String matiereCode) { this.matiereCode = matiereCode; }

    public String getMatiereLibelle() { return matiereLibelle; }
    public void setMatiereLibelle(String matiereLibelle) { this.matiereLibelle = matiereLibelle; }

    public String getClasse() { return classe; }
    public void setClasse(String classe) { this.classe = classe; }

    public String getGroupe() { return groupe; }
    public void setGroupe(String groupe) { this.groupe = groupe; }

    public String getEnseignantId() { return enseignantId; }
    public void setEnseignantId(String enseignantId) { this.enseignantId = enseignantId; }

    public String getEnseignantNom() { return enseignantNom; }
    public void setEnseignantNom(String enseignantNom) { this.enseignantNom = enseignantNom; }

    public String getSalleId() { return salleId; }
    public void setSalleId(String salleId) { this.salleId = salleId; }

    public String getSalleNom() { return salleNom; }
    public void setSalleNom(String salleNom) { this.salleNom = salleNom; }

    public LocalDate getDate() { return date; }
    public void setDate(LocalDate date) { this.date = date; }

    public String getHeureDebut() { return heureDebut; }
    public void setHeureDebut(String heureDebut) { this.heureDebut = heureDebut; }

    public String getHeureFin() { return heureFin; }
    public void setHeureFin(String heureFin) { this.heureFin = heureFin; }

    public SessionType getTypeSeance() { return typeSeance; }
    public void setTypeSeance(SessionType typeSeance) { this.typeSeance = typeSeance; }

    public SessionStatus getStatut() { return statut; }
    public void setStatut(SessionStatus statut) { this.statut = statut; }

    public String getNotes() { return notes; }
    public void setNotes(String notes) { this.notes = notes; }

    public Instant getDateCreation() { return dateCreation; }
    public void setDateCreation(Instant dateCreation) { this.dateCreation = dateCreation; }
}
