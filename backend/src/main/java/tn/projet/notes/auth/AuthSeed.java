package tn.projet.notes.auth;

import java.util.List;
import org.springframework.boot.CommandLineRunner;
import org.springframework.core.annotation.Order;
import org.springframework.stereotype.Component;

/**
 * Crée les deux comptes enseignants de test s'ils n'existent pas encore.
 * Ne supprime jamais de données existantes.
 */
@Component
@Order(1)
public class AuthSeed implements CommandLineRunner {
  private final EnseignantRepo repo;
  private final AuthService auth;

  public AuthSeed(EnseignantRepo repo, AuthService auth) {
    this.repo = repo;
    this.auth = auth;
  }

  @Override
  public void run(String... args) {
    ensure("Karim Ben Salem", "prof@ecole.tn", "prof1234", List.of("DSI 3.1", "DSI 3.2"));
    ensure("Nadia Mansouri", "nadia@ecole.tn", "nadia1234", List.of("DSI 3.3"));
  }

  private void ensure(String nom, String email, String motDePasse, List<String> classes) {
    if (repo.findByEmailIgnoreCase(email).isEmpty()) {
      repo.save(new Enseignant(null, nom, email, auth.hash(motDePasse), classes));
    }
  }
}
