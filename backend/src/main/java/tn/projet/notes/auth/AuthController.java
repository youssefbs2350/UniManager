package tn.projet.notes.auth;

import jakarta.validation.constraints.NotBlank;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.*;
import tn.projet.notes.auth.AuthService.LoginResponse;

@RestController
@RequestMapping("/api/auth")
public class AuthController {
  private final AuthService auth;

  public AuthController(AuthService auth) {
    this.auth = auth;
  }

  public record LoginPayload(@NotBlank String email, @NotBlank String motDePasse) {}

  @PostMapping("/login")
  public LoginResponse login(@RequestBody LoginPayload payload) {
    return auth.login(payload.email(), payload.motDePasse());
  }

  @GetMapping("/me")
  public CurrentUser me(@RequestAttribute(CurrentUser.ATTR) CurrentUser user) {
    return user;
  }

  @PostMapping("/logout")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void logout() {
    // JWT sans état : le client supprime son jeton localement.
  }
}
