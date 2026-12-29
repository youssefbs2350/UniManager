package tn.projet.notes;

import java.util.*;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.client.RestClient;
import tn.projet.notes.auth.CurrentUser;

@RestController
@RequestMapping("/api/ia")
public class AiController {
  private final NoteRepo notes;
  private final AbsenceRepo absences;
  private final AccessControl access;
  @Value("${anthropic.key}") private String key;

  AiController(NoteRepo n, AbsenceRepo a, AccessControl access) {
    this.notes = n;
    this.absences = a;
    this.access = access;
  }

  @GetMapping("/analyse/{etudiantId}")
  Map<String, String> analyse(
      @PathVariable String etudiantId,
      @RequestAttribute(CurrentUser.ATTR) CurrentUser user) {
    Etudiant etud = access.requireEtudiant(user, etudiantId);
    var ns = notes.findByEtudiantId(etudiantId).stream()
        .filter(n -> access.canViewItem(user, etud.classe(), n.matiere(), n.enseignantId()))
        .toList();
    var abs = absences.findByEtudiantId(etudiantId).stream()
        .filter(a -> access.canViewItem(user, etud.classe(), a.matiere(), a.enseignantId()))
        .toList();
    if (ns.isEmpty()) return Map.of("texte", "Ajoutez au moins une note pour lancer l'analyse.", "source", "local");
    double coefs = ns.stream().mapToDouble(Note::coefficient).sum();
    double moy = ns.stream().mapToDouble(n -> n.valeur() * n.coefficient()).sum() / coefs;
    long nj = abs.stream().filter(a -> !a.justifiee()).count();
    // Aucun nom n'est envoyé à l'IA : seulement des chiffres et des matières
    String data = "Moyenne %.2f/20. Notes : %s. Absences non justifiées : %d.".formatted(moy,
        ns.stream().map(n -> n.matiere() + (n.type() == null || n.type().isBlank() ? "" : " (" + n.type() + ")") + "=" + n.valeur()).toList(), nj);
    if (!key.isBlank()) {
      try {
        Map<?, ?> r = RestClient.create().post().uri("https://api.anthropic.com/v1/messages")
            .header("x-api-key", key).header("anthropic-version", "2023-06-01")
            .header("content-type", "application/json")
            .body(Map.of("model", "claude-haiku-5-5", "max_tokens", 1000, "messages", List.of(Map.of("role", "user",
                "content", "Tu aides un enseignant. En français, sans markdown, en 4 phrases : points forts, difficultés, conseil. " + data))))
            .retrieve().body(Map.class);
        for (Object o : (List<?>) r.get("content")) {
          Map<?, ?> bloc = (Map<?, ?>) o;
          if ("text".equals(bloc.get("type"))) return Map.of("texte", (String) bloc.get("text"), "source", "Claude");
        }
      } catch (Exception e) { System.err.println("IA indisponible : " + e.getMessage()); }
    }
    String niveau = moy >= 14 ? "Très bon niveau." : moy >= 10 ? "Niveau acceptable, à consolider." : "Élève en difficulté : prévoir un soutien.";
    String alerte = nj >= 3 ? " Attention : absentéisme élevé." : "";
    return Map.of("texte", niveau + alerte + " " + data, "source", "règles locales");
  }
}
