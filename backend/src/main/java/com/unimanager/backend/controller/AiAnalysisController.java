package com.unimanager.backend.controller;

import com.unimanager.backend.model.AnnualResult;
import com.unimanager.backend.model.Student;
import com.unimanager.backend.model.StudentStatus;
import com.unimanager.backend.model.StudentType;
import com.unimanager.backend.repository.StudentMongoRepository;
import com.unimanager.backend.service.RealAiService;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.*;

@RestController
@RequestMapping("/api/ai")
@CrossOrigin(origins = "*")
public class AiAnalysisController {

    private final StudentMongoRepository repository;
    private final RealAiService realAiService;

    public AiAnalysisController(StudentMongoRepository repository, RealAiService realAiService) {
        this.repository = repository;
        this.realAiService = realAiService;
    }

    @GetMapping("/status")
    public ResponseEntity<Map<String, Object>> getAiStatus(
            @RequestHeader(value = "X-Gemini-Key", required = false) String overrideKey) {
        return ResponseEntity.ok(Map.of(
                "configured", realAiService.isConfigured(overrideKey),
                "provider", realAiService.isConfigured(overrideKey) ? "Google Gemini LLM" : "Non configurée"
        ));
    }

    @GetMapping("/insights")
    public ResponseEntity<Map<String, Object>> getGlobalInsights() {
        List<Student> students = repository.findByArchivedFalse();
        List<Map<String, Object>> predictions = new ArrayList<>();

        double totalAvg = 0;
        int avgCount = 0;
        int atRiskCount = 0;

        for (Student s : students) {
            double latestAvg = s.getHistorique().isEmpty()
                    ? 12.5
                    : s.getHistorique().get(s.getHistorique().size() - 1).getAverage();
            totalAvg += latestAvg;
            avgCount++;

            String riskLevel;
            String recommendation;
            double successProbability;

            if (s.getStatut() == StudentStatus.suspendu) {
                riskLevel = "Élevé";
                successProbability = 35.0;
                recommendation = "Entretien pédagogique urgent et plan de réintégration requis.";
                atRiskCount++;
            } else if (latestAvg < 10.5 || s.getHistorique().stream().anyMatch(h -> h.getAnnualResult() == AnnualResult.redoublant)) {
                riskLevel = "Modéré";
                successProbability = 62.0;
                recommendation = "Tutorat ciblé recommandé dans les matières principales.";
                atRiskCount++;
            } else if (latestAvg >= 15.0) {
                riskLevel = "Faible";
                successProbability = 96.0;
                recommendation = "Profil d'excellence : éligible aux bourses de mérite et mentorat.";
            } else {
                riskLevel = "Faible";
                successProbability = 84.0;
                recommendation = "Progression régulière. Maintenir le rythme actuel.";
            }

            predictions.add(Map.of(
                    "studentId", s.getId(),
                    "matricule", s.getMatricule(),
                    "nomComplet", s.getPrenom() + " " + s.getNom(),
                    "riskLevel", riskLevel,
                    "successProbability", successProbability,
                    "latestAverage", latestAvg,
                    "recommendation", recommendation
            ));
        }

        double globalAvg = avgCount > 0 ? Math.round((totalAvg / avgCount) * 100.0) / 100.0 : 0.0;
        long alternants = students.stream().filter(s -> s.getStudentType() == StudentType.alternant).count();

        return ResponseEntity.ok(Map.of(
                "totalAnalyzed", students.size(),
                "globalAverage", globalAvg,
                "atRiskCount", atRiskCount,
                "alternantCount", alternants,
                "predictions", predictions
        ));
    }

    @PostMapping("/chat")
    public ResponseEntity<Map<String, Object>> chat(
            @RequestHeader(value = "X-Gemini-Key", required = false) String overrideKey,
            @RequestBody Map<String, String> payload) {
        String question = payload.getOrDefault("question", "");
        List<Student> students = repository.findByArchivedFalse();
        return ResponseEntity.ok(realAiService.askGemini(question, students, overrideKey));
    }

    @PostMapping("/analyze-student/{id}")
    public ResponseEntity<Map<String, Object>> analyzeStudent(
            @PathVariable String id,
            @RequestHeader(value = "X-Gemini-Key", required = false) String overrideKey) {
        Student student = repository.findById(id)
                .orElseThrow(() -> new IllegalArgumentException("Étudiant introuvable : " + id));
        String prompt = "Fais un bilan pédagogique personnalisé complet (points forts, points d'attention, recommandations et prédiction de fin de parcours) pour l'étudiant "
                + student.getPrenom() + " " + student.getNom() + " (" + student.getMatricule() + ").";
        return ResponseEntity.ok(realAiService.askGemini(prompt, List.of(student), overrideKey));
    }
}
