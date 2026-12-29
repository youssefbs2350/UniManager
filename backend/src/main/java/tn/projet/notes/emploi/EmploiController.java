package tn.projet.notes.emploi;

import java.time.DayOfWeek;
import java.time.LocalDate;
import java.util.List;
import java.util.Map;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;
import tn.projet.notes.Absence;
import tn.projet.notes.AbsenceRepo;
import tn.projet.notes.AccessControl;
import tn.projet.notes.Etudiant;
import tn.projet.notes.auth.CurrentUser;

@RestController
@RequestMapping("/api/emploi")
public class EmploiController {
  private final SeanceRepo seances;
  private final AbsenceRepo absences;
  private final AccessControl access;

  public EmploiController(SeanceRepo seances, AbsenceRepo absences, AccessControl access) {
    this.seances = seances;
    this.absences = absences;
    this.access = access;
  }

  public record AppelRequest(String seanceId, String date, List<String> absents, boolean justifiee) {}

  @GetMapping("/aujourdhui")
  public List<Seance> aujourdhui(@RequestAttribute(CurrentUser.ATTR) CurrentUser user) {
    String jour = toJourFr(LocalDate.now().getDayOfWeek());
    return seances.findByEnseignantIdAndJourOrderByHeureAsc(user.id(), jour).stream()
        .filter(s -> user.hasClasse(s.classe()))
        .toList();
  }

  @GetMapping
  public List<Seance> semaine(@RequestAttribute(CurrentUser.ATTR) CurrentUser user) {
    return seances.findByEnseignantIdOrderByJourAscHeureAsc(user.id()).stream()
        .filter(s -> user.hasClasse(s.classe()))
        .toList();
  }

  @PostMapping("/appel")
  public Map<String, Integer> appel(
      @RequestBody AppelRequest req,
      @RequestAttribute(CurrentUser.ATTR) CurrentUser user) {
    if (req.seanceId() == null || req.seanceId().isBlank()) {
      throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Séance obligatoire.");
    }
    Seance s = seances.findById(req.seanceId())
        .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Séance introuvable."));
    if (!user.id().equals(s.enseignantId())) {
      throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Accès refusé : cette séance appartient à un autre enseignant.");
    }
    access.requireClasse(user, s.classe());

    String date = (req.date() == null || req.date().isBlank()) ? LocalDate.now().toString() : req.date().trim();
    List<String> ids = req.absents() == null ? List.of() : req.absents();
    int saved = 0;
    int skipped = 0;

    for (String etudiantId : ids) {
      Etudiant etud = access.requireEtudiant(user, etudiantId);
      if (!s.classe().equals(etud.classe())) {
        throw new ResponseStatusException(HttpStatus.FORBIDDEN,
            "Accès refusé : l'étudiant " + etud.nom() + " n'appartient pas à " + s.classe() + ".");
      }
      boolean exists = absences.findByEtudiantId(etudiantId).stream()
          .anyMatch(a -> date.equals(a.date()) && s.matiere().equalsIgnoreCase(a.matiere()));
      if (exists) {
        skipped++;
      } else {
        absences.save(new Absence(null, etudiantId, s.matiere(), date, req.justifiee(), user.id()));
        saved++;
      }
    }
    return Map.of("enregistrees", saved, "dejaExistantes", skipped, "total", ids.size());
  }

  public static String toJourFr(DayOfWeek day) {
    return switch (day) {
      case MONDAY -> "LUNDI";
      case TUESDAY -> "MARDI";
      case WEDNESDAY -> "MERCREDI";
      case THURSDAY -> "JEUDI";
      case FRIDAY -> "VENDREDI";
      case SATURDAY -> "SAMEDI";
      case SUNDAY -> "DIMANCHE";
    };
  }
}
