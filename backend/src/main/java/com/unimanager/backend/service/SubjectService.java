package com.unimanager.backend.service;

import com.unimanager.backend.model.Course;
import com.unimanager.backend.model.ScheduleSession;
import com.unimanager.backend.model.Subject;
import com.unimanager.backend.repository.CourseMongoRepository;
import com.unimanager.backend.repository.ScheduleSessionMongoRepository;
import com.unimanager.backend.repository.SubjectMongoRepository;
import org.springframework.stereotype.Service;

import java.time.Instant;
import java.util.Comparator;
import java.util.HashSet;
import java.util.List;
import java.util.Locale;
import java.util.Set;
import java.util.UUID;

@Service
public class SubjectService {

    private final SubjectMongoRepository repository;
    private final CourseMongoRepository courseRepository;
    private final ScheduleSessionMongoRepository sessionRepository;

    public SubjectService(
            SubjectMongoRepository repository,
            CourseMongoRepository courseRepository,
            ScheduleSessionMongoRepository sessionRepository
    ) {
        this.repository = repository;
        this.courseRepository = courseRepository;
        this.sessionRepository = sessionRepository;
    }

    public List<Subject> getAllSubjects(String query, String filiere, String semestre, boolean includeArchived, String sortBy) {
        List<Subject> subjects = repository.findAll();

        if (!includeArchived) {
            subjects = subjects.stream().filter(s -> !s.isArchived()).toList();
        }

        if (query != null && !query.isBlank()) {
            String q = query.trim().toLowerCase();
            subjects = subjects.stream().filter(s ->
                    (s.getCode() != null && s.getCode().toLowerCase().contains(q)) ||
                    (s.getLibelle() != null && s.getLibelle().toLowerCase().contains(q)) ||
                    (s.getFiliere() != null && s.getFiliere().toLowerCase().contains(q))
            ).toList();
        }

        if (filiere != null && !filiere.isBlank() && !"Toutes".equalsIgnoreCase(filiere)) {
            subjects = subjects.stream().filter(s -> filiere.equalsIgnoreCase(s.getFiliere())).toList();
        }

        if (semestre != null && !semestre.isBlank() && !"Tous".equalsIgnoreCase(semestre)) {
            subjects = subjects.stream().filter(s -> semestre.equalsIgnoreCase(s.getSemestre())).toList();
        }

        Comparator<Subject> comparator = switch (sortBy != null ? sortBy : "code_asc") {
            case "libelle_asc" -> Comparator.comparing(Subject::getLibelle, String.CASE_INSENSITIVE_ORDER);
            case "volume_desc" -> Comparator.comparingDouble(Subject::getVolumeHoraire).reversed();
            case "coeff_desc" -> Comparator.comparingDouble(Subject::getCoefficient).reversed();
            default -> Comparator.comparing(Subject::getCode, String.CASE_INSENSITIVE_ORDER);
        };

        return subjects.stream().sorted(comparator).toList();
    }

    public List<Subject> filterSubjectsForTeacher(List<Subject> subjects, String teacherIdentity) {
        String normTarget = normalizePersonName(teacherIdentity);
        if (normTarget.isEmpty()) return List.of();
        Set<String> allowedIds = new HashSet<>();
        Set<String> allowedCodes = new HashSet<>();
        for (Course c : courseRepository.findAll()) {
            if (!c.isArchived() && c.getEnseignantNom() != null
                    && normalizePersonName(c.getEnseignantNom()).equals(normTarget)) {
                if (c.getMatiereId() != null) allowedIds.add(c.getMatiereId());
                if (c.getMatiereCode() != null) allowedCodes.add(c.getMatiereCode().toUpperCase(Locale.ROOT));
            }
        }
        for (ScheduleSession s : sessionRepository.findAll()) {
            if (s.getEnseignantNom() != null
                    && normalizePersonName(s.getEnseignantNom()).equals(normTarget)) {
                if (s.getMatiereId() != null) allowedIds.add(s.getMatiereId());
                if (s.getMatiereCode() != null) allowedCodes.add(s.getMatiereCode().toUpperCase(Locale.ROOT));
            }
        }
        return subjects.stream()
                .filter(sub -> allowedIds.contains(sub.getId())
                        || (sub.getCode() != null && allowedCodes.contains(sub.getCode().toUpperCase(Locale.ROOT))))
                .toList();
    }

    private String normalizePersonName(String raw) {
        if (raw == null) return "";
        return raw.toLowerCase(Locale.ROOT)
                .replaceAll("\\b(dr|pr|m|mme|mlle|mcf|ma|asst|exp)\\b\\.?", " ")
                .replaceAll("\\s+", " ")
                .trim();
    }

    public Subject getById(String id) {
        return repository.findById(id)
                .orElseThrow(() -> new IllegalArgumentException("Matière introuvable avec l'id : " + id));
    }

    public Subject createSubject(Subject subject) {
        String cleanCode = subject.getCode().trim().toUpperCase();
        if (repository.existsByCodeIgnoreCase(cleanCode)) {
            throw new IllegalArgumentException("Le code matière " + cleanCode + " existe déjà.");
        }
        validateNumericFields(subject);

        if (subject.getId() == null || subject.getId().isBlank()) {
            subject.setId("sub_" + UUID.randomUUID().toString().substring(0, 8));
        }
        subject.setCode(cleanCode);
        subject.setLibelle(subject.getLibelle().trim());
        if (subject.getDateCreation() == null) {
            subject.setDateCreation(Instant.now());
        }
        return repository.save(subject);
    }

    public Subject updateSubject(String id, Subject updated) {
        Subject existing = getById(id);
        String cleanCode = updated.getCode().trim().toUpperCase();

        if (repository.existsByCodeIgnoreCaseAndIdNot(cleanCode, id)) {
            throw new IllegalArgumentException("Le code matière " + cleanCode + " est déjà attribué à une autre matière.");
        }
        validateNumericFields(updated);

        existing.setCode(cleanCode);
        existing.setLibelle(updated.getLibelle().trim());
        existing.setVolumeHoraire(updated.getVolumeHoraire());
        existing.setCoefficient(updated.getCoefficient());
        existing.setFiliere(updated.getFiliere());
        existing.setNiveau(updated.getNiveau());
        existing.setSemestre(updated.getSemestre());
        existing.setDescription(updated.getDescription() != null ? updated.getDescription() : "");
        existing.setArchived(updated.isArchived());

        Subject saved = repository.save(existing);

        // Synchroniser les libellés dénormalisés sur les cours et séances liés
        List<Course> linkedCourses = courseRepository.findByMatiereId(id);
        if (!linkedCourses.isEmpty()) {
            linkedCourses.forEach(c -> {
                c.setMatiereCode(saved.getCode());
                c.setMatiereLibelle(saved.getLibelle());
            });
            courseRepository.saveAll(linkedCourses);
        }
        List<ScheduleSession> linkedSessions = sessionRepository.findByMatiereId(id);
        if (!linkedSessions.isEmpty()) {
            linkedSessions.forEach(s -> {
                s.setMatiereCode(saved.getCode());
                s.setMatiereLibelle(saved.getLibelle());
            });
            sessionRepository.saveAll(linkedSessions);
        }

        return saved;
    }

    public void deleteSubject(String id) {
        if (!repository.existsById(id)) {
            throw new IllegalArgumentException("Matière introuvable avec l'id : " + id);
        }
        if (!sessionRepository.findByMatiereId(id).isEmpty()) {
            throw new IllegalArgumentException("Impossible de supprimer cette matière : des séances de planning y sont rattachées.");
        }
        if (!courseRepository.findByMatiereId(id).isEmpty()) {
            throw new IllegalArgumentException("Impossible de supprimer cette matière : des cours y sont associés.");
        }
        repository.deleteById(id);
    }

    private void validateNumericFields(Subject subject) {
        if (subject.getVolumeHoraire() <= 0) {
            throw new IllegalArgumentException("Le volume horaire doit être strictement positif.");
        }
        if (subject.getCoefficient() <= 0) {
            throw new IllegalArgumentException("Le coefficient doit être strictement positif.");
        }
    }
}
