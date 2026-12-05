package com.unimanager.backend.controller;

import com.unimanager.backend.model.AcademicRecord;
import com.unimanager.backend.model.AnnualResult;
import com.unimanager.backend.model.Student;
import com.unimanager.backend.model.StudentStatus;
import com.unimanager.backend.model.StudentType;
import com.unimanager.backend.repository.StudentMongoRepository;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.*;

@RestController
@RequestMapping("/api/ai")
@CrossOrigin(origins = "*")
public class AiAnalysisController {

    private final StudentMongoRepository repository;

    public AiAnalysisController(StudentMongoRepository repository) {
        this.repository = repository;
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
    public ResponseEntity<Map<String, String>> chat(@RequestBody Map<String, String> payload) {
        String question = payload.getOrDefault("question", "").toLowerCase();
        List<Student> students = repository.findByArchivedFalse();

        String answer;
        if (question.contains("alternant")) {
            long count = students.stream().filter(s -> s.getStudentType() == StudentType.alternant).count();
            answer = "Il y a actuellement " + count + " étudiant(s) en alternance (préfixe ALTERNANT) sur " + students.size() + " dossiers actifs.";
        } else if (question.contains("major") || question.contains("meilleur") || question.contains("classement")) {
            Student top = students.stream()
                    .filter(s -> !s.getHistorique().isEmpty())
                    .max(Comparator.comparingDouble(s -> s.getHistorique().get(s.getHistorique().size() - 1).getAverage()))
                    .orElse(null);
            if (top != null) {
                AcademicRecord rec = top.getHistorique().get(top.getHistorique().size() - 1);
                answer = "Le meilleur profil actuel est " + top.getPrenom() + " " + top.getNom()
                        + " (" + top.getMatricule() + ") avec une moyenne de " + rec.getAverage() + "/20"
                        + (rec.getRank() != null ? " (Rang " + rec.getRank() + "/" + rec.getTotalStudents() + ")" : "") + ".";
            } else {
                answer = "Aucun relevé de notes n'est encore enregistré.";
            }
        } else if (question.contains("risque") || question.contains("difficulté") || question.contains("suspendu")) {
            List<Student> risky = students.stream()
                    .filter(s -> s.getStatut() == StudentStatus.suspendu ||
                            s.getHistorique().stream().anyMatch(h -> h.getAverage() < 11.0 || h.getAnnualResult() == AnnualResult.redoublant))
                    .toList();
            answer = risky.isEmpty()
                    ? "Aucun étudiant n'est actuellement détecté en risque élevé de décrochage."
                    : risky.size() + " étudiant(s) nécessitent un suivi attentif : "
                    + String.join(", ", risky.stream().map(s -> s.getPrenom() + " " + s.getNom() + " (" + s.getMatricule() + ")").toList()) + ".";
        } else {
            long enCours = students.stream().filter(s -> s.getStatut() == StudentStatus.en_cours).count();
            long diplomes = students.stream().filter(s -> s.getStatut() == StudentStatus.diplome).count();
            answer = "Analyse UniManager IA : " + students.size() + " étudiants actifs suivis ("
                    + enCours + " en cours, " + diplomes + " diplômés). "
                    + "Vous pouvez me demander le classement/major, les étudiants à risque ou les statistiques d'alternance.";
        }

        return ResponseEntity.ok(Map.of("answer", answer));
    }
}
