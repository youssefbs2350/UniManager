package com.unimanager.backend.model;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Positive;
import org.springframework.data.annotation.Id;
import org.springframework.data.mongodb.core.index.Indexed;
import org.springframework.data.mongodb.core.mapping.Document;

import java.time.Instant;

@Document(collection = "subjects")
public class Subject {

    @Id
    private String id;

    @Indexed(unique = true)
    @NotBlank(message = "Le code de la matière est obligatoire")
    private String code;

    @NotBlank(message = "Le libellé de la matière est obligatoire")
    private String libelle;

    @Positive(message = "Le volume horaire doit être supérieur à 0")
    private double volumeHoraire = 30.0;

    @Positive(message = "Le coefficient doit être supérieur à 0")
    private double coefficient = 1.0;

    @NotBlank(message = "La filière est obligatoire")
    private String filiere;

    private String niveau = "Licence 3 (L3)";
    private String semestre = "S1";
    private String description = "";
    private boolean archived = false;
    private Instant dateCreation = Instant.now();

    public Subject() {}

    public String getId() { return id; }
    public void setId(String id) { this.id = id; }

    public String getCode() { return code; }
    public void setCode(String code) { this.code = code; }

    public String getLibelle() { return libelle; }
    public void setLibelle(String libelle) { this.libelle = libelle; }

    public double getVolumeHoraire() { return volumeHoraire; }
    public void setVolumeHoraire(double volumeHoraire) { this.volumeHoraire = volumeHoraire; }

    public double getCoefficient() { return coefficient; }
    public void setCoefficient(double coefficient) { this.coefficient = coefficient; }

    public String getFiliere() { return filiere; }
    public void setFiliere(String filiere) { this.filiere = filiere; }

    public String getNiveau() { return niveau; }
    public void setNiveau(String niveau) { this.niveau = niveau; }

    public String getSemestre() { return semestre; }
    public void setSemestre(String semestre) { this.semestre = semestre; }

    public String getDescription() { return description; }
    public void setDescription(String description) { this.description = description; }

    public boolean isArchived() { return archived; }
    public void setArchived(boolean archived) { this.archived = archived; }

    public Instant getDateCreation() { return dateCreation; }
    public void setDateCreation(Instant dateCreation) { this.dateCreation = dateCreation; }
}
