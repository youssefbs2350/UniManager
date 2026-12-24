package com.unimanager.backend.model;

import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import org.springframework.data.annotation.Id;
import org.springframework.data.mongodb.core.index.Indexed;
import org.springframework.data.mongodb.core.mapping.Document;

import java.time.Instant;

@Document(collection = "filieres")
public class Filiere {

    @Id
    private String id;

    @NotBlank(message = "Le code de la filière est obligatoire")
    @Indexed(unique = true)
    private String code;

    @NotBlank(message = "Le nom de la filière est obligatoire")
    private String nom;

    @NotBlank(message = "Le département est obligatoire")
    private String departement;

    @Min(value = 1, message = "La durée doit être d'au moins 1 an")
    @Max(value = 6, message = "La durée ne peut pas dépasser 6 ans")
    private int dureeAnnees = 3;

    private String responsable;
    private boolean active = true;
    private Instant createdAt = Instant.now();

    public Filiere() {}

    public Filiere(String id, String code, String nom, String departement, int dureeAnnees, String responsable) {
        this.id = id;
        this.code = code;
        this.nom = nom;
        this.departement = departement;
        this.dureeAnnees = dureeAnnees;
        this.responsable = responsable;
        this.active = true;
        this.createdAt = Instant.now();
    }

    public String getId() { return id; }
    public void setId(String id) { this.id = id; }

    public String getCode() { return code; }
    public void setCode(String code) { this.code = code; }

    public String getNom() { return nom; }
    public void setNom(String nom) { this.nom = nom; }

    public String getDepartement() { return departement; }
    public void setDepartement(String departement) { this.departement = departement; }

    public int getDureeAnnees() { return dureeAnnees; }
    public void setDureeAnnees(int dureeAnnees) { this.dureeAnnees = dureeAnnees; }

    public String getResponsable() { return responsable; }
    public void setResponsable(String responsable) { this.responsable = responsable; }

    public boolean isActive() { return active; }
    public void setActive(boolean active) { this.active = active; }

    public Instant getCreatedAt() { return createdAt; }
    public void setCreatedAt(Instant createdAt) { this.createdAt = createdAt; }
}
