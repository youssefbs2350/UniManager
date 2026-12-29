package tn.projet.notes;

import jakarta.validation.constraints.NotBlank;
import org.springframework.data.annotation.Id;
import org.springframework.data.mongodb.core.mapping.Document;

@Document("absences")
public record Absence(
    @Id String id,
    @NotBlank String etudiantId,
    @NotBlank String matiere,
    @NotBlank String date,
    boolean justifiee,
    String enseignantId
) {}
