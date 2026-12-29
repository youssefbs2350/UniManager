package tn.projet.notes.auth;

import java.util.List;
import org.springframework.data.annotation.Id;
import org.springframework.data.mongodb.core.index.Indexed;
import org.springframework.data.mongodb.core.mapping.Document;

@Document("enseignants")
public record Enseignant(
    @Id String id,
    String nom,
    @Indexed(unique = true) String email,
    String motDePasseHash,
    List<String> classes
) {}
