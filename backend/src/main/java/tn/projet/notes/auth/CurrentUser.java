package tn.projet.notes.auth;

import java.util.List;

/**
 * Représente l'enseignant authentifié attaché à la requête HTTP.
 * Isolé dans le package auth pour faciliter son remplacement par un module externe.
 */
public record CurrentUser(String id, String nom, String email, List<String> classes) {
  public static final String ATTR = "currentUser";

  public boolean hasClasse(String classe) {
    return classes != null && classe != null && classes.contains(classe);
  }
}
