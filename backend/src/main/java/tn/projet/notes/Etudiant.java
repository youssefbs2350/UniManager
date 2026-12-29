package tn.projet.notes;
import org.springframework.data.annotation.Id;
import org.springframework.data.mongodb.core.mapping.Document;

@Document("etudiants")
public record Etudiant(@Id String id, String nom, String classe) {}
