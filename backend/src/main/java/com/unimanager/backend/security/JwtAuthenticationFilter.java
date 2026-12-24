package com.unimanager.backend.security;

import com.unimanager.backend.model.User;
import com.unimanager.backend.model.UserSession;
import com.unimanager.backend.repository.UserMongoRepository;
import com.unimanager.backend.repository.UserSessionMongoRepository;
import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.security.web.authentication.WebAuthenticationDetailsSource;
import org.springframework.stereotype.Component;
import org.springframework.web.filter.OncePerRequestFilter;

import java.io.IOException;
import java.time.Instant;
import java.util.List;
import java.util.Optional;

@Component
public class JwtAuthenticationFilter extends OncePerRequestFilter {

    private final JwtService jwtService;
    private final UserMongoRepository userRepository;
    private final UserSessionMongoRepository sessionRepository;

    public JwtAuthenticationFilter(
            JwtService jwtService,
            UserMongoRepository userRepository,
            UserSessionMongoRepository sessionRepository
    ) {
        this.jwtService = jwtService;
        this.userRepository = userRepository;
        this.sessionRepository = sessionRepository;
    }

    @Override
    protected void doFilterInternal(
            HttpServletRequest request,
            HttpServletResponse response,
            FilterChain filterChain
    ) throws ServletException, IOException {
        String authHeader = request.getHeader("Authorization");

        if (authHeader != null && authHeader.startsWith("Bearer ")) {
            String token = authHeader.substring(7);
            if (jwtService.isTokenValid(token)
                    && !"REFRESH".equals(jwtService.extractTokenType(token))
                    && SecurityContextHolder.getContext().getAuthentication() == null) {

                String email = jwtService.extractEmail(token);
                String role = jwtService.extractRole(token);
                Integer tokenVersion = jwtService.extractTokenVersion(token);
                String sessionId = jwtService.extractSessionId(token);

                Optional<User> userOpt = userRepository.findByEmailIgnoreCase(email);
                boolean userValid = userOpt.isPresent()
                        && userOpt.get().isActive()
                        && (tokenVersion == null || tokenVersion.equals(userOpt.get().getTokenVersion()));

                boolean sessionValid = true;
                if (sessionId != null && !sessionId.isBlank()) {
                    Optional<UserSession> sessOpt = sessionRepository.findById(sessionId);
                    sessionValid = sessOpt.isPresent() && !sessOpt.get().isRevoked();
                    if (sessionValid) {
                        UserSession sess = sessOpt.get();
                        sess.setLastActiveAt(Instant.now());
                        sessionRepository.save(sess);
                    }
                }

                if (userValid && sessionValid) {
                    UsernamePasswordAuthenticationToken authentication = new UsernamePasswordAuthenticationToken(
                            email,
                            null,
                            List.of(new SimpleGrantedAuthority("ROLE_" + role))
                    );
                    authentication.setDetails(new WebAuthenticationDetailsSource().buildDetails(request));
                    SecurityContextHolder.getContext().setAuthentication(authentication);
                }
            }
        }

        filterChain.doFilter(request, response);
    }
}
