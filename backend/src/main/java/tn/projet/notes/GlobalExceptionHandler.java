package tn.projet.notes;

import java.util.Map;
import java.util.stream.Collectors;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.MethodArgumentNotValidException;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;
import org.springframework.web.server.ResponseStatusException;

@RestControllerAdvice
public class GlobalExceptionHandler {
  @ExceptionHandler(ResponseStatusException.class)
  public ResponseEntity<Map<String, String>> handleStatus(ResponseStatusException ex) {
    String msg = ex.getReason() != null && !ex.getReason().isBlank()
        ? ex.getReason()
        : switch (ex.getStatusCode().value()) {
          case 401 -> "Session expirée ou non authentifié.";
          case 403 -> "Accès refusé.";
          case 404 -> "Élément introuvable.";
          default -> "Erreur serveur (" + ex.getStatusCode().value() + ").";
        };
    return ResponseEntity.status(ex.getStatusCode()).body(Map.of("message", msg));
  }

  @ExceptionHandler(MethodArgumentNotValidException.class)
  public ResponseEntity<Map<String, String>> handleValidation(MethodArgumentNotValidException ex) {
    String details = ex.getBindingResult().getFieldErrors().stream()
        .map(fe -> fe.getField() + " : " + fe.getDefaultMessage())
        .collect(Collectors.joining(", "));
    return ResponseEntity.status(HttpStatus.BAD_REQUEST)
        .body(Map.of("message", details.isBlank() ? "Données invalides." : details));
  }
}
