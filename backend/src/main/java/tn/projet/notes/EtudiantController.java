package tn.projet.notes;

import java.util.List;
import org.springframework.web.bind.annotation.*;
import tn.projet.notes.auth.CurrentUser;

@RestController
@RequestMapping("/api")
public class EtudiantController {
  private final EtudiantRepo repo;
  private final AccessControl access;

  EtudiantController(EtudiantRepo repo, AccessControl access) {
    this.repo = repo;
    this.access = access;
  }

  @GetMapping("/classes")
  List<String> classes(@RequestAttribute(CurrentUser.ATTR) CurrentUser user) {
    return repo.findAll().stream()
        .map(Etudiant::classe)
        .filter(user::hasClasse)
        .distinct()
        .sorted()
        .toList();
  }

  @GetMapping("/etudiants")
  List<Etudiant> list(
      @RequestParam(required = false) String classe,
      @RequestParam(required = false) String q,
      @RequestAttribute(CurrentUser.ATTR) CurrentUser user) {
    List<Etudiant> base;
    if (classe != null && !classe.isBlank()) {
      access.requireClasse(user, classe);
      base = repo.findByClasse(classe);
    } else {
      base = repo.findAll().stream()
          .filter(e -> user.hasClasse(e.classe()))
          .toList();
    }
    if (q == null || q.isBlank()) {
      return base;
    }
    String needle = q.trim().toLowerCase();
    return base.stream()
        .filter(e -> (e.nom() != null && e.nom().toLowerCase().contains(needle))
            || (e.classe() != null && e.classe().toLowerCase().contains(needle)))
        .toList();
  }
}
