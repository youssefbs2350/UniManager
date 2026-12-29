package tn.projet.notes;

import org.springframework.data.annotation.Id;
import org.springframework.data.mongodb.core.mapping.Document;

@Document("matieres")
public record Matiere(
    @Id String id,
    String nom,
    double coefficient,
    String classe,
    String enseignantId
) {}
