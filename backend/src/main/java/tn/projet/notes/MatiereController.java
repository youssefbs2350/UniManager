package tn.projet.notes;

import java.util.List;
import org.springframework.web.bind.annotation.*;
import tn.projet.notes.auth.CurrentUser;

@RestController
@RequestMapping("/api/matieres")
public class MatiereController {
  private final MatiereRepo repo;
  private final AccessControl access;

  public MatiereController(MatiereRepo repo, AccessControl access) {
    this.repo = repo;
    this.access = access;
  }

  @GetMapping
  List<Matiere> byClasse(
      @RequestParam String classe,
      @RequestAttribute(CurrentUser.ATTR) CurrentUser user) {
    access.requireClasse(user, classe);
    return repo.findByEnseignantIdAndClasseOrderByNomAsc(user.id(), classe);
  }

  @GetMapping("/mes")
  List<Matiere> mine(@RequestAttribute(CurrentUser.ATTR) CurrentUser user) {
    return repo.findByEnseignantIdOrderByClasseAscNomAsc(user.id());
  }
}
