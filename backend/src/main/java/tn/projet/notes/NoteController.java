package tn.projet.notes;

import jakarta.validation.Valid;
import java.time.LocalDate;
import java.util.List;
import java.util.Optional;
import java.util.Set;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;
import tn.projet.notes.auth.CurrentUser;

@RestController
@RequestMapping("/api/notes")
public class NoteController {
  private static final Set<String> TYPES = Set.of("DS", "TP", "Examen");
  private static final Set<String> SEMESTRES = Set.of("S1", "S2");

  private final NoteRepo repo;
  private final AccessControl access;

  NoteController(NoteRepo repo, AccessControl access) {
    this.repo = repo;
    this.access = access;
  }

  @GetMapping
  List<Note> list(
      @RequestParam String etudiantId,
      @RequestParam(required = false) String matiere,
      @RequestAttribute(CurrentUser.ATTR) CurrentUser user) {
    Etudiant e = access.requireEtudiant(user, etudiantId);
    return repo.findByEtudiantId(etudiantId).stream()
        .filter(n -> access.canViewItem(user, e.classe(), n.matiere(), n.enseignantId()))
        .filter(n -> matiere == null || matiere.isBlank() || n.matiere().equalsIgnoreCase(matiere.trim()))
        .toList();
  }

  @PostMapping
  Note create(
      @Valid @RequestBody Note x,
      @RequestAttribute(CurrentUser.ATTR) CurrentUser user) {
    Etudiant e = access.requireEtudiant(user, x.etudiantId());
    Optional<Matiere> mat = access.requireMatiere(user, e.classe(), x.matiere().trim(), false);
    double coef = mat.map(Matiere::coefficient).orElse(x.coefficient());
    String nom = mat.map(Matiere::nom).orElse(x.matiere().trim());
    return repo.save(new Note(null, x.etudiantId(), nom, x.valeur(), coef, user.id(),
        normalizeType(x.type()), normalizeDate(x.date()), normalizeSemestre(x.semestre())));
  }

  @PutMapping("/{id}")
  Note update(
      @PathVariable String id,
      @Valid @RequestBody Note x,
      @RequestAttribute(CurrentUser.ATTR) CurrentUser user) {
    Note existing = repo.findById(id)
        .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Note introuvable."));
    Etudiant oldEtud = access.requireEtudiant(user, existing.etudiantId());
    access.requireViewItem(user, oldEtud.classe(), existing.matiere(), existing.enseignantId());
    Etudiant targetEtud = access.requireEtudiant(user, x.etudiantId());
    boolean isSameLegacy = existing.enseignantId() == null && existing.matiere().equalsIgnoreCase(x.matiere().trim());
    Optional<Matiere> mat = access.requireMatiere(user, targetEtud.classe(), x.matiere().trim(), isSameLegacy);
    double coef = mat.map(Matiere::coefficient).orElse(x.coefficient());
    String nom = mat.map(Matiere::nom).orElse(x.matiere().trim());
    String owner = mat.isPresent() ? user.id() : existing.enseignantId();
    return repo.save(new Note(id, x.etudiantId(), nom, x.valeur(), coef, owner,
        normalizeType(x.type()), normalizeDate(x.date()), normalizeSemestre(x.semestre())));
  }

  @DeleteMapping("/{id}")
  void delete(
      @PathVariable String id,
      @RequestAttribute(CurrentUser.ATTR) CurrentUser user) {
    Note existing = repo.findById(id)
        .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Note introuvable."));
    Etudiant e = access.requireEtudiant(user, existing.etudiantId());
    access.requireViewItem(user, e.classe(), existing.matiere(), existing.enseignantId());
    repo.deleteById(id);
  }

  private String normalizeType(String type) {
    if (type == null || type.isBlank()) return "DS";
    String t = type.trim();
    if (!TYPES.contains(t)) {
      throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Type invalide (attendu : DS, TP ou Examen).");
    }
    return t;
  }

  private String normalizeDate(String date) {
    if (date == null || date.isBlank()) return LocalDate.now().toString();
    return date.trim();
  }

  private String normalizeSemestre(String semestre) {
    if (semestre == null || semestre.isBlank()) return "S1";
    String s = semestre.trim().toUpperCase();
    if (!SEMESTRES.contains(s)) {
      throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Semestre invalide (attendu : S1 ou S2).");
    }
    return s;
  }
}
