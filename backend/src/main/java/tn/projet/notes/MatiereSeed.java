package tn.projet.notes;

import java.util.List;
import java.util.Optional;
import org.springframework.boot.CommandLineRunner;
import org.springframework.core.annotation.Order;
import org.springframework.stereotype.Component;
import tn.projet.notes.auth.Enseignant;
import tn.projet.notes.auth.EnseignantRepo;

/**
 * Peuple les matières (et la classe DSI 3.3 pour le second enseignant)
 * sans supprimer aucune donnée MongoDB existante.
 */
@Component
@Order(2)
public class MatiereSeed implements CommandLineRunner {
  private final EnseignantRepo enseignants;
  private final EtudiantRepo etudiants;
  private final MatiereRepo matieres;

  public MatiereSeed(EnseignantRepo enseignants, EtudiantRepo etudiants, MatiereRepo matieres) {
    this.enseignants = enseignants;
    this.etudiants = etudiants;
    this.matieres = matieres;
  }

  @Override
  public void run(String... args) {
    if (etudiants.findByClasse("DSI 3.3").isEmpty()) {
      for (String nom : List.of("Ines Bouaziz", "Mehdi Trifi", "Salma Haddad")) {
        etudiants.save(new Etudiant(null, nom, "DSI 3.3"));
      }
    }

    Optional<Enseignant> karim = enseignants.findByEmailIgnoreCase("prof@ecole.tn");
    if (karim.isPresent()) {
      String id = karim.get().id();
      ensure("Développement Mobile", 2.0, "DSI 3.1", id);
      ensure("Développement Web", 2.0, "DSI 3.1", id);
      ensure("Bases de Données", 1.5, "DSI 3.1", id);
      ensure("Algorithmique", 2.0, "DSI 3.1", id);

      ensure("Développement Mobile", 2.0, "DSI 3.2", id);
      ensure("Architecture Logicielle", 1.5, "DSI 3.2", id);
      ensure("Bases de Données", 1.5, "DSI 3.2", id);
    }

    Optional<Enseignant> nadia = enseignants.findByEmailIgnoreCase("nadia@ecole.tn");
    if (nadia.isPresent()) {
      String id = nadia.get().id();
      ensure("Réseaux Informatiques", 2.0, "DSI 3.3", id);
      ensure("Systèmes d'Exploitation", 1.5, "DSI 3.3", id);
      ensure("Sécurité Web", 2.0, "DSI 3.3", id);
    }
  }

  private void ensure(String nom, double coef, String classe, String enseignantId) {
    boolean exists = matieres.findByClasseAndNomIgnoreCase(classe, nom).stream()
        .anyMatch(m -> enseignantId.equals(m.enseignantId()));
    if (!exists) {
      matieres.save(new Matiere(null, nom, coef, classe, enseignantId));
    }
  }
}
