package tn.projet.notes.auth;

import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import java.io.IOException;
import java.util.Optional;
import org.springframework.stereotype.Component;
import org.springframework.web.servlet.HandlerInterceptor;

@Component
public class AuthInterceptor implements HandlerInterceptor {
  private final AuthService auth;

  public AuthInterceptor(AuthService auth) {
    this.auth = auth;
  }

  @Override
  public boolean preHandle(HttpServletRequest req, HttpServletResponse res, Object handler) throws IOException {
    if ("OPTIONS".equalsIgnoreCase(req.getMethod())) {
      return true;
    }
    String header = req.getHeader("Authorization");
    if (header != null && header.startsWith("Bearer ")) {
      String token = header.substring(7).trim();
      Optional<CurrentUser> user = auth.resolveUser(token);
      if (user.isPresent()) {
        req.setAttribute(CurrentUser.ATTR, user.get());
        return true;
      }
    }
    res.setStatus(HttpServletResponse.SC_UNAUTHORIZED);
    res.setContentType("application/json;charset=UTF-8");
    res.getWriter().write("{\"message\":\"Session expirée ou non authentifié.\"}");
    return false;
  }
}
