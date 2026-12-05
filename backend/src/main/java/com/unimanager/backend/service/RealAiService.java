package com.unimanager.backend.service;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.unimanager.backend.model.AcademicRecord;
import com.unimanager.backend.model.Student;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.time.Duration;
import java.util.List;
import java.util.Map;

@Service
public class RealAiService {

    @Value("${ai.gemini.api-key:}")
    private String configuredApiKey;

    @Value("${ai.gemini.model:gemini-3.5-flash-lite}")
    private String model;

    private final ObjectMapper objectMapper = new ObjectMapper();
    private final HttpClient httpClient = HttpClient.newBuilder()
            .connectTimeout(Duration.ofSeconds(10))
            .build();

    public boolean isConfigured(String overrideKey) {
        return resolveKey(overrideKey) != null;
    }

    private String resolveKey(String overrideKey) {
        if (overrideKey != null && !overrideKey.isBlank()) {
            return overrideKey.trim();
        }
        if (configuredApiKey != null && !configuredApiKey.isBlank()) {
            return configuredApiKey.trim();
        }
        return null;
    }

    /**
     * Appelle l'API Google Gemini avec le contexte réel des étudiants MongoDB.
     */
    public Map<String, Object> askGemini(String userPrompt, List<Student> students, String overrideApiKey) {
        String apiKey = resolveKey(overrideApiKey);
        if (apiKey == null) {
            return Map.of(
                    "configured", false,
                    "provider", "fallback",
                    "answer", "Clé API Gemini non configurée. Ajoutez votre clé gratuite (aistudio.google.com) dans les paramètres IA de l'application ou dans application.properties (ai.gemini.api-key) pour activer la vraie IA générative."
            );
        }

        try {
            String context = buildStudentsContext(students);
            String fullPrompt = """
                    Tu es l'assistant IA officiel d'UniManager, une application universitaire.
                    Réponds en français de manière précise, concise et professionnelle en te basant UNIQUEMENT sur les données réelles des étudiants ci-dessous.
                    
                    === DONNÉES ÉTUDIANTS (MongoDB) ===
                    %s
                    
                    === QUESTION / DEMANDE DE L'UTILISATEUR ===
                    %s
                    """.formatted(context, userPrompt);

            Map<String, Object> requestBody = Map.of(
                    "contents", List.of(
                            Map.of("parts", List.of(Map.of("text", fullPrompt)))
                    )
            );

            String jsonBody = objectMapper.writeValueAsString(requestBody);
            String url = "https://generativelanguage.googleapis.com/v1beta/models/"
                    + model + ":generateContent?key=" + apiKey;

            HttpRequest request = HttpRequest.newBuilder()
                    .uri(URI.create(url))
                    .header("Content-Type", "application/json")
                    .timeout(Duration.ofSeconds(25))
                    .POST(HttpRequest.BodyPublishers.ofString(jsonBody))
                    .build();

            HttpResponse<String> response = httpClient.send(request, HttpResponse.BodyHandlers.ofString());

            if (response.statusCode() >= 200 && response.statusCode() < 300) {
                JsonNode root = objectMapper.readTree(response.body());
                String answer = root.path("candidates").path(0)
                        .path("content").path("parts").path(0)
                        .path("text").asText("Aucune réponse générée.");
                return Map.of(
                        "configured", true,
                        "provider", "gemini (" + model + ")",
                        "answer", answer.trim()
                );
            } else {
                return Map.of(
                        "configured", true,
                        "provider", "error",
                        "answer", "Erreur API Gemini (" + response.statusCode() + ") : Vérifiez votre clé API."
                );
            }
        } catch (Exception e) {
            return Map.of(
                    "configured", true,
                    "provider", "error",
                    "answer", "Erreur de connexion à Gemini : " + e.getMessage()
            );
        }
    }

    private String buildStudentsContext(List<Student> students) {
        StringBuilder sb = new StringBuilder();
        for (Student s : students) {
            sb.append("- ").append(s.getPrenom()).append(" ").append(s.getNom())
              .append(" | Matricule: ").append(s.getMatricule())
              .append(" | Type: ").append(s.getStudentType())
              .append(" | Filière: ").append(s.getFiliere())
              .append(" | Niveau: ").append(s.getNiveau())
              .append(" | Classe: ").append(s.getClasse())
              .append(" | Année: ").append(s.getCurrentYear()).append("/").append(s.getProgramDurationYears())
              .append(" | Statut: ").append(s.getStatut());

            if (!s.getHistorique().isEmpty()) {
                AcademicRecord last = s.getHistorique().get(s.getHistorique().size() - 1);
                sb.append(" | Dernière moyenne: ").append(last.getAverage()).append("/20")
                  .append(" | Rang: ").append(last.getRank()).append("/").append(last.getTotalStudents())
                  .append(" | Mention: ").append(last.getMention())
                  .append(" | Résultat: ").append(last.getAnnualResult());
            }
            sb.append("\n");
        }
        return sb.toString();
    }
}
