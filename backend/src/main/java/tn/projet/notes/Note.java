package tn.projet.notes;

import jakarta.validation.constraints.*;
import org.springframework.data.annotation.Id;
import org.springframework.data.mongodb.core.mapping.Document;

@Document("notes")
public record Note(
    @Id String id,
    @NotBlank String etudiantId,
    @NotBlank String matiere,
    @NotNull @DecimalMin("0") @DecimalMax("20") Double valeur,
    @Positive double coefficient,
    String enseignantId,
    String type,
    String date,
    String semestre
) {}
