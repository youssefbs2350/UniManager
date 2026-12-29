package tn.projet.notes;

import jakarta.validation.Valid;
import java.util.List;
import java.util.Optional;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;
import tn.projet.notes.auth.CurrentUser;

@RestController
@RequestMapping("/api/absences")
public class AbsenceController {
  private final AbsenceRepo repo;
  private final AccessControl access;

  AbsenceController(AbsenceRepo repo, AccessControl access) {
    this.repo = repo;
    this.access = access;
  }

  @GetMapping
  List<Absence> list(
      @RequestParam String etudiantId,
      @RequestAttribute(CurrentUser.ATTR) CurrentUser user) {
    Etudiant e = access.requireEtudiant(user, etudiantId);
    return repo.findByEtudiantId(etudiantId).stream()
        .filter(a -> access.canViewItem(user, e.classe(), a.matiere(), a.enseignantId()))
        .toList();
  }

  @PostMapping
  Absence create(
      @Valid @RequestBody Absence x,
      @RequestAttribute(CurrentUser.ATTR) CurrentUser user) {
    Etudiant e = access.requireEtudiant(user, x.etudiantId());
    Optional<Matiere> mat = access.requireMatiere(user, e.classe(), x.matiere().trim(), false);
    String nom = mat.map(Matiere::nom).orElse(x.matiere().trim());
    return repo.save(new Absence(null, x.etudiantId(), nom, x.date(), x.justifiee(), user.id()));
  }

  @PutMapping("/{id}")
  Absence update(
      @PathVariable String id,
      @Valid @RequestBody Absence x,
      @RequestAttribute(CurrentUser.ATTR) CurrentUser user) {
    Absence existing = repo.findById(id)
        .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Absence introuvable."));
    Etudiant oldEtud = access.requireEtudiant(user, existing.etudiantId());
    access.requireViewItem(user, oldEtud.classe(), existing.matiere(), existing.enseignantId());
    Etudiant targetEtud = access.requireEtudiant(user, x.etudiantId());
    boolean isSameLegacy = existing.enseignantId() == null && existing.matiere().equalsIgnoreCase(x.matiere().trim());
    Optional<Matiere> mat = access.requireMatiere(user, targetEtud.classe(), x.matiere().trim(), isSameLegacy);
    String nom = mat.map(Matiere::nom).orElse(x.matiere().trim());
    String owner = mat.isPresent() ? user.id() : existing.enseignantId();
    return repo.save(new Absence(id, x.etudiantId(), nom, x.date(), x.justifiee(), owner));
  }

  @DeleteMapping("/{id}")
  void delete(
      @PathVariable String id,
      @RequestAttribute(CurrentUser.ATTR) CurrentUser user) {
    Absence existing = repo.findById(id)
        .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Absence introuvable."));
    Etudiant e = access.requireEtudiant(user, existing.etudiantId());
    access.requireViewItem(user, e.classe(), existing.matiere(), existing.enseignantId());
    repo.deleteById(id);
  }
}
