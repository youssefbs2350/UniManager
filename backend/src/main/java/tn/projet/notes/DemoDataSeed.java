package tn.projet.notes;

import java.util.List;
import java.util.Optional;
import org.springframework.boot.CommandLineRunner;
import org.springframework.core.annotation.Order;
import org.springframework.stereotype.Component;
import tn.projet.notes.auth.Enseignant;
import tn.projet.notes.auth.EnseignantRepo;

/**
 * Ajoute des notes et absences de démonstration réalistes sans jamais
 * supprimer ni écraser les données existantes (ex. note "info", absence "MATH").
 */
@Component
@Order(4)
public class DemoDataSeed implements CommandLineRunner {
  private final EnseignantRepo enseignants;
  private final EtudiantRepo etudiants;
  private final NoteRepo notes;
  private final AbsenceRepo absences;

  public DemoDataSeed(EnseignantRepo enseignants, EtudiantRepo etudiants, NoteRepo notes, AbsenceRepo absences) {
    this.enseignants = enseignants;
    this.etudiants = etudiants;
    this.notes = notes;
    this.absences = absences;
  }

  @Override
  public void run(String... args) {
    Optional<Enseignant> karim = enseignants.findByEmailIgnoreCase("prof@ecole.tn");
    if (karim.isPresent()) {
      String id = karim.get().id();
      if (!hasNotesByTeacher(id)) {
        seedKarim(id);
      }
    }

    Optional<Enseignant> nadia = enseignants.findByEmailIgnoreCase("nadia@ecole.tn");
    if (nadia.isPresent()) {
      String id = nadia.get().id();
      if (!hasNotesByTeacher(id)) {
        seedNadia(id);
      }
    }
  }

  private boolean hasNotesByTeacher(String enseignantId) {
    return notes.findAll().stream().anyMatch(n -> enseignantId.equals(n.enseignantId()));
  }

  private void seedKarim(String profId) {
    find("Amine Ben Ali", "DSI 3.1").ifPresent(e -> {
      note(e.id(), "Développement Mobile", 13.5, 2.0, profId, "DS", "2026-11-12", "S1");
      note(e.id(), "Développement Mobile", 15.0, 2.0, profId, "TP", "2026-11-26", "S1");
      note(e.id(), "Développement Web", 11.5, 2.0, profId, "DS", "2026-12-03", "S1");
      note(e.id(), "Bases de Données", 14.0, 1.5, profId, "Examen", "2026-12-18", "S1");
      // Complète l'absence existante "MATH" pour déclencher l'alerte >= 3 absences NJ
      abs(e.id(), "Développement Web", "2026-12-08", false, profId);
      abs(e.id(), "Développement Mobile", "2026-12-22", false, profId);
    });

    find("Sarra Trabelsi", "DSI 3.1").ifPresent(e -> {
      note(e.id(), "Développement Mobile", 16.5, 2.0, profId, "DS", "2026-11-12", "S1");
      note(e.id(), "Développement Web", 15.0, 2.0, profId, "TP", "2026-11-28", "S1");
      note(e.id(), "Bases de Données", 17.0, 1.5, profId, "Examen", "2026-12-18", "S1");
      note(e.id(), "Algorithmique", 14.5, 2.0, profId, "DS", "2026-12-10", "S1");
      abs(e.id(), "Bases de Données", "2026-12-02", true, profId);
    });

    find("Youssef Gharbi", "DSI 3.1").ifPresent(e -> {
      note(e.id(), "Développement Mobile", 7.5, 2.0, profId, "DS", "2026-11-12", "S1");
      note(e.id(), "Développement Web", 8.5, 2.0, profId, "TP", "2026-11-28", "S1");
      note(e.id(), "Algorithmique", 6.5, 2.0, profId, "Examen", "2026-12-19", "S1");
      abs(e.id(), "Algorithmique", "2026-11-19", false, profId);
      abs(e.id(), "Développement Mobile", "2026-12-05", false, profId);
    });

    find("Mariem Jaziri", "DSI 3.2").ifPresent(e -> {
      note(e.id(), "Développement Mobile", 14.0, 2.0, profId, "DS", "2026-11-14", "S1");
      note(e.id(), "Architecture Logicielle", 12.5, 1.5, profId, "TP", "2026-11-30", "S1");
      note(e.id(), "Bases de Données", 14.5, 1.5, profId, "Examen", "2026-12-20", "S1");
    });

    find("Omar Khelifi", "DSI 3.2").ifPresent(e -> {
      note(e.id(), "Développement Mobile", 8.0, 2.0, profId, "DS", "2026-11-14", "S1");
      note(e.id(), "Architecture Logicielle", 9.0, 1.5, profId, "DS", "2026-12-04", "S1");
      note(e.id(), "Bases de Données", 7.5, 1.5, profId, "Examen", "2026-12-20", "S1");
      abs(e.id(), "Développement Mobile", "2026-11-10", false, profId);
      abs(e.id(), "Architecture Logicielle", "2026-11-25", false, profId);
      abs(e.id(), "Bases de Données", "2026-12-14", false, profId);
    });
  }

  private void seedNadia(String profId) {
    find("Ines Bouaziz", "DSI 3.3").ifPresent(e -> {
      note(e.id(), "Réseaux Informatiques", 16.0, 2.0, profId, "DS", "2026-11-18", "S1");
      note(e.id(), "Sécurité Web", 15.5, 2.0, profId, "TP", "2026-12-06", "S1");
    });

    find("Mehdi Trifi", "DSI 3.3").ifPresent(e -> {
      note(e.id(), "Réseaux Informatiques", 7.5, 2.0, profId, "DS", "2026-11-18", "S1");
      note(e.id(), "Systèmes d'Exploitation", 8.5, 1.5, profId, "Examen", "2026-12-15", "S1");
      abs(e.id(), "Réseaux Informatiques", "2026-11-09", false, profId);
      abs(e.id(), "Sécurité Web", "2026-11-24", false, profId);
      abs(e.id(), "Systèmes d'Exploitation", "2026-12-11", false, profId);
    });

    find("Salma Haddad", "DSI 3.3").ifPresent(e -> {
      note(e.id(), "Sécurité Web", 12.0, 2.0, profId, "DS", "2026-12-01", "S1");
      note(e.id(), "Systèmes d'Exploitation", 13.0, 1.5, profId, "TP", "2026-12-12", "S1");
    });
  }

  private Optional<Etudiant> find(String nom, String classe) {
    List<Etudiant> list = etudiants.findByClasse(classe);
    return list.stream().filter(e -> nom.equalsIgnoreCase(e.nom())).findFirst();
  }

  private void note(String etudiantId, String matiere, double val, double coef,
      String profId, String type, String date, String semestre) {
    notes.save(new Note(null, etudiantId, matiere, val, coef, profId, type, date, semestre));
  }

  private void abs(String etudiantId, String matiere, String date, boolean justifiee, String profId) {
    absences.save(new Absence(null, etudiantId, matiere, date, justifiee, profId));
  }
}
