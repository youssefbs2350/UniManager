package tn.projet.notes;

import java.util.*;
import org.springframework.web.bind.annotation.*;
import tn.projet.notes.auth.CurrentUser;

@RestController
@RequestMapping("/api/dashboard")
public class DashboardController {
  private final EtudiantRepo etudiants;
  private final NoteRepo notes;
  private final AbsenceRepo absences;
  private final AccessControl access;

  public DashboardController(EtudiantRepo etudiants, NoteRepo notes, AbsenceRepo absences, AccessControl access) {
    this.etudiants = etudiants;
    this.notes = notes;
    this.absences = absences;
    this.access = access;
  }

  public record ClasseMoyenne(String classe, Double moyenne, int nbEtudiants) {}
  public record EtudiantMoyenne(String id, String nom, String classe, double moyenne) {}
  public record EtudiantAbsences(String id, String nom, String classe, long absencesNonJustifiees) {}
  public record DashboardResponse(
      int totalClasses,
      int totalEtudiants,
      List<ClasseMoyenne> moyennesParClasse,
      List<EtudiantMoyenne> etudiantsEnDifficulte,
      List<EtudiantAbsences> etudiantsAbsents
  ) {}

  @GetMapping
  public DashboardResponse get(@RequestAttribute(CurrentUser.ATTR) CurrentUser user) {
    List<Etudiant> mesEtudiants = etudiants.findAll().stream()
        .filter(e -> user.hasClasse(e.classe()))
        .toList();

    Map<String, List<Etudiant>> parClasse = new TreeMap<>();
    for (Etudiant e : mesEtudiants) {
      parClasse.computeIfAbsent(e.classe(), k -> new ArrayList<>()).add(e);
    }

    List<ClasseMoyenne> moyennesParClasse = new ArrayList<>();
    List<EtudiantMoyenne> enDifficulte = new ArrayList<>();
    List<EtudiantAbsences> tresAbsents = new ArrayList<>();

    for (var entry : parClasse.entrySet()) {
      String classe = entry.getKey();
      List<Etudiant> groupe = entry.getValue();
      double sumClasse = 0;
      double coefClasse = 0;

      for (Etudiant e : groupe) {
        List<Note> ns = notes.findByEtudiantId(e.id()).stream()
            .filter(n -> access.canViewItem(user, e.classe(), n.matiere(), n.enseignantId()))
            .toList();
        double sumE = 0;
        double coefE = 0;
        for (Note n : ns) {
          sumE += n.valeur() * n.coefficient();
          coefE += n.coefficient();
        }
        if (coefE > 0) {
          double moyE = round2(sumE / coefE);
          if (moyE < 10.0) {
            enDifficulte.add(new EtudiantMoyenne(e.id(), e.nom(), e.classe(), moyE));
          }
          sumClasse += sumE;
          coefClasse += coefE;
        }

        long nj = absences.findByEtudiantId(e.id()).stream()
            .filter(a -> access.canViewItem(user, e.classe(), a.matiere(), a.enseignantId()))
            .filter(a -> !a.justifiee())
            .count();
        if (nj >= 3) {
          tresAbsents.add(new EtudiantAbsences(e.id(), e.nom(), e.classe(), nj));
        }
      }

      Double moyClasse = coefClasse > 0 ? round2(sumClasse / coefClasse) : null;
      moyennesParClasse.add(new ClasseMoyenne(classe, moyClasse, groupe.size()));
    }

    enDifficulte.sort(Comparator.comparingDouble(EtudiantMoyenne::moyenne));
    tresAbsents.sort(Comparator.comparingLong(EtudiantAbsences::absencesNonJustifiees).reversed());

    return new DashboardResponse(
        parClasse.size(),
        mesEtudiants.size(),
        moyennesParClasse,
        enDifficulte,
        tresAbsents
    );
  }

  private double round2(double value) {
    return Math.round(value * 100.0) / 100.0;
  }
}
