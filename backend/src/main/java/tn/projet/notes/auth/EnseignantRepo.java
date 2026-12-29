package tn.projet.notes.auth;

import java.util.Optional;
import org.springframework.data.mongodb.repository.MongoRepository;

public interface EnseignantRepo extends MongoRepository<Enseignant, String> {
  Optional<Enseignant> findByEmailIgnoreCase(String email);
}
