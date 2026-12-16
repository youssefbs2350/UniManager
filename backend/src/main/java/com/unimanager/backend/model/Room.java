package com.unimanager.backend.model;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Positive;
import org.springframework.data.annotation.Id;
import org.springframework.data.mongodb.core.index.Indexed;
import org.springframework.data.mongodb.core.mapping.Document;

import java.time.Instant;
import java.util.ArrayList;
import java.util.List;

@Document(collection = "rooms")
public class Room {

    @Id
    private String id;

    @Indexed(unique = true)
    @NotBlank(message = "Le code de la salle est obligatoire")
    private String code;

    @NotBlank(message = "Le nom de la salle est obligatoire")
    private String nom;

    @NotBlank(message = "Le bâtiment est obligatoire")
    private String batiment;

    private RoomType type = RoomType.salle_cours;

    @Positive(message = "La capacité doit être supérieure à 0")
    private int capacite = 30;

    private List<String> equipements = new ArrayList<>();
    private boolean disponible = true;
    private boolean archived = false;
    private Instant dateCreation = Instant.now();

    public Room() {}

    public String getId() { return id; }
    public void setId(String id) { this.id = id; }

    public String getCode() { return code; }
    public void setCode(String code) { this.code = code; }

    public String getNom() { return nom; }
    public void setNom(String nom) { this.nom = nom; }

    public String getBatiment() { return batiment; }
    public void setBatiment(String batiment) { this.batiment = batiment; }

    public RoomType getType() { return type; }
    public void setType(RoomType type) { this.type = type; }

    public int getCapacite() { return capacite; }
    public void setCapacite(int capacite) { this.capacite = capacite; }

    public List<String> getEquipements() { return equipements; }
    public void setEquipements(List<String> equipements) {
        this.equipements = equipements != null ? equipements : new ArrayList<>();
    }

    public boolean isDisponible() { return disponible; }
    public void setDisponible(boolean disponible) { this.disponible = disponible; }

    public boolean isArchived() { return archived; }
    public void setArchived(boolean archived) { this.archived = archived; }

    public Instant getDateCreation() { return dateCreation; }
    public void setDateCreation(Instant dateCreation) { this.dateCreation = dateCreation; }
}
