package com.unimanager.backend.model;

import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import org.springframework.data.annotation.Id;
import org.springframework.data.mongodb.core.index.Indexed;
import org.springframework.data.mongodb.core.mapping.Document;

import java.time.Instant;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

@Document(collection = "teachers")
public class Teacher {

    @Id
    private String id;

    @Indexed(unique = true)
    private String matricule;

    private List<String> matriculeHistory = new ArrayList<>();

    @NotBlank(message = "Le nom est obligatoire")
    private String nom;

    @NotBlank(message = "Le prénom est obligatoire")
    private String prenom;

    private String genre = "M";

    @NotNull(message = "La date de naissance est obligatoire")
    private LocalDate dateNaissance;

    private LocalDate dateEmbauche = LocalDate.now();

    @NotBlank(message = "L'email est obligatoire")
    @Email(message = "Format d'email invalide")
    private String email;

    @NotBlank(message = "Le téléphone est obligatoire")
    private String telephone;

    @NotBlank(message = "Le département est obligatoire")
    private String departement;

    @NotNull(message = "Le grade est obligatoire")
    private TeacherGrade grade = TeacherGrade.maitre_assistant;

    @NotNull(message = "Le type de contrat est obligatoire")
    private TeacherContractType contractType = TeacherContractType.permanent;

    @NotNull(message = "Le statut est obligatoire")
    private TeacherStatus statut = TeacherStatus.actif;

    private String statusReason;
    private List<String> specialites = new ArrayList<>();
    private String bureau = "Bât. A - Bureau 101";
    private String permanence = "Mar 10:00 - 12:00";
    private double maxWeeklyHours = 16.0;
    private boolean archived = false;
    private String avatarFileId;
    private String avatarUrl;

    private Map<String, AvailabilityState> availabilities = new HashMap<>();
    private List<TeacherCourseAssignment> assignments = new ArrayList<>();
    private List<TeacherDocument> documents = new ArrayList<>();
    private Instant dateCreation = Instant.now();

    public Teacher() {}

    public double computeAssignedWeeklyHours() {
        return assignments.stream().mapToDouble(TeacherCourseAssignment::getWeeklyHours).sum();
    }

    public AvailabilityState getAvailabilityFor(String day, String timeSlot) {
        return availabilities.getOrDefault(day + "_" + timeSlot, AvailabilityState.disponible);
    }

    public String getId() { return id; }
    public void setId(String id) { this.id = id; }

    public String getMatricule() { return matricule; }
    public void setMatricule(String matricule) { this.matricule = matricule; }

    public List<String> getMatriculeHistory() { return matriculeHistory; }
    public void setMatriculeHistory(List<String> matriculeHistory) {
        this.matriculeHistory = matriculeHistory != null ? matriculeHistory : new ArrayList<>();
    }

    public String getNom() { return nom; }
    public void setNom(String nom) { this.nom = nom; }

    public String getPrenom() { return prenom; }
    public void setPrenom(String prenom) { this.prenom = prenom; }

    public String getGenre() { return genre; }
    public void setGenre(String genre) { this.genre = genre; }

    public LocalDate getDateNaissance() { return dateNaissance; }
    public void setDateNaissance(LocalDate dateNaissance) { this.dateNaissance = dateNaissance; }

    public LocalDate getDateEmbauche() { return dateEmbauche; }
    public void setDateEmbauche(LocalDate dateEmbauche) {
        this.dateEmbauche = dateEmbauche != null ? dateEmbauche : LocalDate.now();
    }

    public String getEmail() { return email; }
    public void setEmail(String email) { this.email = email; }

    public String getTelephone() { return telephone; }
    public void setTelephone(String telephone) { this.telephone = telephone; }

    public String getDepartement() { return departement; }
    public void setDepartement(String departement) { this.departement = departement; }

    public TeacherGrade getGrade() { return grade; }
    public void setGrade(TeacherGrade grade) { this.grade = grade; }

    public TeacherContractType getContractType() { return contractType; }
    public void setContractType(TeacherContractType contractType) { this.contractType = contractType; }

    public TeacherStatus getStatut() { return statut; }
    public void setStatut(TeacherStatus statut) { this.statut = statut; }

    public String getStatusReason() { return statusReason; }
    public void setStatusReason(String statusReason) { this.statusReason = statusReason; }

    public List<String> getSpecialites() { return specialites; }
    public void setSpecialites(List<String> specialites) {
        this.specialites = specialites != null ? specialites : new ArrayList<>();
    }

    public String getBureau() { return bureau; }
    public void setBureau(String bureau) { this.bureau = bureau; }

    public String getPermanence() { return permanence; }
    public void setPermanence(String permanence) { this.permanence = permanence; }

    public double getMaxWeeklyHours() { return maxWeeklyHours; }
    public void setMaxWeeklyHours(double maxWeeklyHours) { this.maxWeeklyHours = maxWeeklyHours; }

    public boolean isArchived() { return archived; }
    public void setArchived(boolean archived) { this.archived = archived; }

    public String getAvatarFileId() { return avatarFileId; }
    public void setAvatarFileId(String avatarFileId) { this.avatarFileId = avatarFileId; }

    public String getAvatarUrl() { return avatarUrl; }
    public void setAvatarUrl(String avatarUrl) { this.avatarUrl = avatarUrl; }

    public Map<String, AvailabilityState> getAvailabilities() { return availabilities; }
    public void setAvailabilities(Map<String, AvailabilityState> availabilities) {
        this.availabilities = availabilities != null ? availabilities : new HashMap<>();
    }

    public List<TeacherCourseAssignment> getAssignments() { return assignments; }
    public void setAssignments(List<TeacherCourseAssignment> assignments) {
        this.assignments = assignments != null ? assignments : new ArrayList<>();
    }

    public List<TeacherDocument> getDocuments() { return documents; }
    public void setDocuments(List<TeacherDocument> documents) {
        this.documents = documents != null ? documents : new ArrayList<>();
    }

    public Instant getDateCreation() { return dateCreation; }
    public void setDateCreation(Instant dateCreation) {
        this.dateCreation = dateCreation != null ? dateCreation : Instant.now();
    }
}
