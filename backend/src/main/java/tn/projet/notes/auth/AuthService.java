package tn.projet.notes.auth;

import java.util.List;
import java.util.Optional;
import org.springframework.http.HttpStatus;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.web.server.ResponseStatusException;

@Service
public class AuthService {
  private final EnseignantRepo repo;
  private final JwtService jwt;
  private final PasswordEncoder encoder = new BCryptPasswordEncoder();

  public AuthService(EnseignantRepo repo, JwtService jwt) {
    this.repo = repo;
    this.jwt = jwt;
  }

  public String hash(String rawPassword) {
    return encoder.encode(rawPassword);
  }

  public LoginResponse login(String email, String motDePasse) {
    String cleanEmail = email == null ? "" : email.trim();
    String rawPass = motDePasse == null ? "" : motDePasse;
    Enseignant e = repo.findByEmailIgnoreCase(cleanEmail)
        .orElseThrow(() -> new ResponseStatusException(HttpStatus.UNAUTHORIZED, "Email ou mot de passe incorrect."));
    if (!encoder.matches(rawPass, e.motDePasseHash())) {
      throw new ResponseStatusException(HttpStatus.UNAUTHORIZED, "Email ou mot de passe incorrect.");
    }
    return new LoginResponse(jwt.generate(e), toCurrentUser(e));
  }

  public Optional<CurrentUser> resolveUser(String token) {
    if (token == null || token.isBlank()) return Optional.empty();
    String id = jwt.parseEnseignantId(token);
    if (id == null || id.isBlank()) return Optional.empty();
    return repo.findById(id).map(this::toCurrentUser);
  }

  public CurrentUser toCurrentUser(Enseignant e) {
    return new CurrentUser(e.id(), e.nom(), e.email(), e.classes() == null ? List.of() : e.classes());
  }

  public record LoginRequest(String email, String motDePasse) {}
  public record LoginResponse(String token, CurrentUser enseignant) {}
}
