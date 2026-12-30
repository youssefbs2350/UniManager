package com.unimanager.backend.model;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Positive;
import org.springframework.data.annotation.Id;
import org.springframework.data.mongodb.core.mapping.Document;

import java.time.Instant;

@Document(collection = "courses")
public class Course {

    @Id
    private String id;

    @NotBlank(message = "La matière est obligatoire")
    private String matiereId;

    private String matiereCode;
    private String matiereLibelle;

    @NotBlank(message = "La classe est obligatoire")
    private String classe;

    @NotBlank(message = "Le groupe est obligatoire")
    private String groupe = "Classe entière";

    private String enseignantId;

    @NotBlank(message = "L'enseignant est obligatoire")
    private String enseignantNom;

    private String filiere;
    private String anneeUniversitaire = "2026-2027";
    private String semestre = "S1";

    @Positive(message = "Le volume horaire prévu doit être supérieur à 0")
    private double volumeHorairePrevu = 30.0;

    private CourseStatus statut = CourseStatus.en_cours;
    private boolean archived = false;
    private Instant dateCreation = Instant.now();

    public Course() {}

    public String getId() { return id; }
    public void setId(String id) { this.id = id; }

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

    public String getFiliere() { return filiere; }
    public void setFiliere(String filiere) { this.filiere = filiere; }

    public String getAnneeUniversitaire() { return anneeUniversitaire; }
    public void setAnneeUniversitaire(String anneeUniversitaire) { this.anneeUniversitaire = anneeUniversitaire; }

    public String getSemestre() { return semestre; }
    public void setSemestre(String semestre) { this.semestre = semestre; }

    public double getVolumeHorairePrevu() { return volumeHorairePrevu; }
    public void setVolumeHorairePrevu(double volumeHorairePrevu) { this.volumeHorairePrevu = volumeHorairePrevu; }

    public CourseStatus getStatut() { return statut; }
    public void setStatut(CourseStatus statut) { this.statut = statut; }

    public boolean isArchived() { return archived; }
    public void setArchived(boolean archived) { this.archived = archived; }

    public Instant getDateCreation() { return dateCreation; }
    public void setDateCreation(Instant dateCreation) { this.dateCreation = dateCreation; }
}
