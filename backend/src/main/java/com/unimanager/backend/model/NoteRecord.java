package com.unimanager.backend.model;

import jakarta.validation.constraints.DecimalMax;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Positive;
import org.springframework.data.annotation.Id;
import org.springframework.data.mongodb.core.mapping.Document;

import java.time.Instant;
import java.time.LocalDate;

@Document(collection = "notes")
public class NoteRecord {

    @Id
    private String id;

    @NotBlank(message = "L'étudiant est obligatoire")
    private String studentId;

    private String studentNom;

    @NotBlank(message = "La matière est obligatoire")
    private String matiereNom;

    private String matiereCode;
    private String classe;

    @NotNull(message = "La note est obligatoire")
    @DecimalMin(value = "0.0", message = "La note doit être >= 0")
    @DecimalMax(value = "20.0", message = "La note doit être <= 20")
    private Double valeur;

    @Positive(message = "Le coefficient doit être > 0")
    private double coefficient = 1.0;

    private String type = "DS"; // DS, TP, Examen
    private String semestre = "S1"; // S1, S2
    private String academicYear = "2025-2026";
    private int yearNumber = 1;
    private LocalDate date = LocalDate.now();
    private String enseignantNom;
    private Instant dateCreation = Instant.now();

    public NoteRecord() {}

    public NoteRecord(
            String id, String studentId, String studentNom, String matiereCode, String matiereNom,
            String classe, Double valeur, double coefficient, String type, String semestre,
            String academicYear, int yearNumber, LocalDate date, String enseignantNom) {
        this.id = id;
        this.studentId = studentId;
        this.studentNom = studentNom;
        this.matiereCode = matiereCode;
        this.matiereNom = matiereNom;
        this.classe = classe;
        this.valeur = valeur;
        this.coefficient = coefficient > 0 ? coefficient : 1.0;
        this.type = type != null ? type : "DS";
        this.semestre = semestre != null ? semestre : "S1";
        this.academicYear = academicYear != null ? academicYear : "2025-2026";
        this.yearNumber = yearNumber > 0 ? yearNumber : 1;
        this.date = date != null ? date : LocalDate.now();
        this.enseignantNom = enseignantNom;
    }

    public String getId() { return id; }
    public void setId(String id) { this.id = id; }
    public String getStudentId() { return studentId; }
    public void setStudentId(String studentId) { this.studentId = studentId; }
    public String getStudentNom() { return studentNom; }
    public void setStudentNom(String studentNom) { this.studentNom = studentNom; }
    public String getMatiereNom() { return matiereNom; }
    public void setMatiereNom(String matiereNom) { this.matiereNom = matiereNom; }
    public String getMatiereCode() { return matiereCode; }
    public void setMatiereCode(String matiereCode) { this.matiereCode = matiereCode; }
    public String getClasse() { return classe; }
    public void setClasse(String classe) { this.classe = classe; }
    public Double getValeur() { return valeur; }
    public void setValeur(Double valeur) { this.valeur = valeur; }
    public double getCoefficient() { return coefficient; }
    public void setCoefficient(double coefficient) { this.coefficient = coefficient; }
    public String getType() { return type; }
    public void setType(String type) { this.type = type; }
    public String getSemestre() { return semestre; }
    public void setSemestre(String semestre) { this.semestre = semestre; }
    public String getAcademicYear() { return academicYear; }
    public void setAcademicYear(String academicYear) { this.academicYear = academicYear; }
    public int getYearNumber() { return yearNumber; }
    public void setYearNumber(int yearNumber) { this.yearNumber = yearNumber; }
    public LocalDate getDate() { return date; }
    public void setDate(LocalDate date) { this.date = date; }
    public String getEnseignantNom() { return enseignantNom; }
    public void setEnseignantNom(String enseignantNom) { this.enseignantNom = enseignantNom; }
    public Instant getDateCreation() { return dateCreation; }
    public void setDateCreation(Instant dateCreation) { this.dateCreation = dateCreation; }
}
