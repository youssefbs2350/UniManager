package tn.projet.notes;

import java.util.List;
import java.util.Optional;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Component;
import org.springframework.web.server.ResponseStatusException;
import tn.projet.notes.auth.CurrentUser;

@Component
public class AccessControl {
  private final EtudiantRepo etudiants;
  private final MatiereRepo matieres;

  public AccessControl(EtudiantRepo etudiants, MatiereRepo matieres) {
    this.etudiants = etudiants;
    this.matieres = matieres;
  }

  public void requireClasse(CurrentUser user, String classe) {
    if (user == null || !user.hasClasse(classe)) {
      throw new ResponseStatusException(HttpStatus.FORBIDDEN,
          "Accès refusé : la classe " + classe + " ne vous est pas attribuée.");
    }
  }

  public Etudiant requireEtudiant(CurrentUser user, String etudiantId) {
    Etudiant e = etudiants.findById(etudiantId)
        .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Étudiant introuvable."));
    requireClasse(user, e.classe());
    return e;
  }

  /**
   * Autorise la lecture des enregistrements de l'enseignant connecté
   * ainsi que des anciennes données (sans enseignantId et non rattachées à un autre enseignant).
   */
  public boolean canViewItem(CurrentUser user, String classe, String matiere, String itemEnseignantId) {
    if (user == null || !user.hasClasse(classe)) return false;
    if (itemEnseignantId != null && !itemEnseignantId.isBlank()) {
      return itemEnseignantId.equals(user.id());
    }
    List<Matiere> matches = matieres.findByClasseAndNomIgnoreCase(classe, matiere);
    if (matches.isEmpty()) return true; // Ancienne donnée (ex. "MATH", "info")
    return matches.stream().anyMatch(m -> user.id().equals(m.enseignantId()));
  }

  public void requireViewItem(CurrentUser user, String classe, String matiere, String itemEnseignantId) {
    if (!canViewItem(user, classe, matiere, itemEnseignantId)) {
      throw new ResponseStatusException(HttpStatus.FORBIDDEN,
          "Accès refusé : la matière " + matiere + " ne vous est pas attribuée.");
    }
  }

  /**
   * Vérifie que la matière appartient à l'enseignant pour la classe donnée.
   * Retourne la matière correspondante (ou vide si ancienne matière conservée en édition).
   */
  public Optional<Matiere> requireMatiere(CurrentUser user, String classe, String matiereNom, boolean allowLegacy) {
    requireClasse(user, classe);
    List<Matiere> matches = matieres.findByClasseAndNomIgnoreCase(classe, matiereNom);
    Optional<Matiere> owned = matches.stream().filter(m -> user.id().equals(m.enseignantId())).findFirst();
    if (owned.isPresent()) return owned;
    if (!matches.isEmpty()) {
      throw new ResponseStatusException(HttpStatus.FORBIDDEN,
          "Accès refusé : la matière " + matiereNom + " appartient à un autre enseignant.");
    }
    if (allowLegacy) return Optional.empty();
    throw new ResponseStatusException(HttpStatus.FORBIDDEN,
        "Accès refusé : la matière " + matiereNom + " n'est pas attribuée à votre compte pour " + classe + ".");
  }
}
