package tn.projet.notes.emploi;

import java.util.Optional;
import org.springframework.boot.CommandLineRunner;
import org.springframework.core.annotation.Order;
import org.springframework.stereotype.Component;
import tn.projet.notes.auth.Enseignant;
import tn.projet.notes.auth.EnseignantRepo;

/**
 * Peuple des séances réalistes sur toute la semaine afin que
 * l'écran "Aujourd'hui" soit toujours rempli lors des tests.
 */
@Component
@Order(3)
public class EmploiSeed implements CommandLineRunner {
  private final EnseignantRepo enseignants;
  private final SeanceRepo seances;

  public EmploiSeed(EnseignantRepo enseignants, SeanceRepo seances) {
    this.enseignants = enseignants;
    this.seances = seances;
  }

  @Override
  public void run(String... args) {
    Optional<Enseignant> karim = enseignants.findByEmailIgnoreCase("prof@ecole.tn");
    if (karim.isPresent() && seances.countByEnseignantId(karim.get().id()) == 0) {
      String id = karim.get().id();
      save("LUNDI", "08:30 - 10:00", "Salle B12", "DSI 3.1", "Développement Mobile", id);
      save("LUNDI", "10:15 - 11:45", "Labo Info 2", "DSI 3.2", "Bases de Données", id);
      save("MARDI", "08:30 - 10:00", "Labo Info 1", "DSI 3.1", "Développement Web", id);
      save("MARDI", "13:30 - 15:00", "Salle B14", "DSI 3.2", "Développement Mobile", id);
      save("MERCREDI", "08:30 - 10:00", "Salle A05", "DSI 3.1", "Bases de Données", id);
      save("MERCREDI", "10:15 - 11:45", "Salle B10", "DSI 3.2", "Architecture Logicielle", id);
      save("JEUDI", "09:00 - 10:30", "Labo Mobile", "DSI 3.1", "Développement Mobile", id);
      save("JEUDI", "14:00 - 15:30", "Labo Info 2", "DSI 3.1", "Algorithmique", id);
      save("VENDREDI", "08:30 - 10:00", "Salle B12", "DSI 3.2", "Architecture Logicielle", id);
      save("VENDREDI", "10:15 - 11:45", "Labo Info 1", "DSI 3.1", "Développement Web", id);
      save("SAMEDI", "08:30 - 10:00", "Labo Info 3", "DSI 3.1", "Algorithmique", id);
      save("DIMANCHE", "09:00 - 10:30", "Salle B12", "DSI 3.1", "Développement Mobile", id);
    }

    Optional<Enseignant> nadia = enseignants.findByEmailIgnoreCase("nadia@ecole.tn");
    if (nadia.isPresent() && seances.countByEnseignantId(nadia.get().id()) == 0) {
      String id = nadia.get().id();
      save("LUNDI", "10:15 - 11:45", "Salle R01", "DSI 3.3", "Réseaux Informatiques", id);
      save("MARDI", "08:30 - 10:00", "Labo Réseau", "DSI 3.3", "Sécurité Web", id);
      save("MERCREDI", "13:30 - 15:00", "Salle R02", "DSI 3.3", "Systèmes d'Exploitation", id);
      save("JEUDI", "10:15 - 11:45", "Labo Réseau", "DSI 3.3", "Réseaux Informatiques", id);
      save("VENDREDI", "08:30 - 10:00", "Salle R01", "DSI 3.3", "Sécurité Web", id);
    }
  }

  private void save(String jour, String heure, String salle, String classe, String matiere, String enseignantId) {
    seances.save(new Seance(null, jour, heure, salle, classe, matiere, enseignantId));
  }
}
