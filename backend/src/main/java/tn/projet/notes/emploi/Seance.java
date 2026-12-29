package tn.projet.notes.emploi;

import org.springframework.data.annotation.Id;
import org.springframework.data.mongodb.core.mapping.Document;

/**
 * Séance d'emploi du temps.
 * Isolée dans le package emploi pour être remplacée facilement par un module externe.
 */
@Document("seances")
public record Seance(
    @Id String id,
    String jour,
    String heure,
    String salle,
    String classe,
    String matiere,
    String enseignantId
) {}
