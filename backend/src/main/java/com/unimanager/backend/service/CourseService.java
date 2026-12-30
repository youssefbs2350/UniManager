package com.unimanager.backend.service;

import com.unimanager.backend.model.Course;
import com.unimanager.backend.model.CourseStatus;
import com.unimanager.backend.model.Subject;
import com.unimanager.backend.repository.CourseMongoRepository;
import com.unimanager.backend.repository.SubjectMongoRepository;
import org.springframework.stereotype.Service;

import java.time.Instant;
import java.util.Comparator;
import java.util.List;
import java.util.Locale;
import java.util.UUID;

@Service
public class CourseService {

    private final CourseMongoRepository repository;
    private final SubjectMongoRepository subjectRepository;

    public CourseService(CourseMongoRepository repository, SubjectMongoRepository subjectRepository) {
        this.repository = repository;
        this.subjectRepository = subjectRepository;
    }

    public List<Course> getAllCourses(String query, String classe, String enseignant, String filiere, boolean includeArchived) {
        List<Course> courses = repository.findAll();

        if (!includeArchived) {
            courses = courses.stream().filter(c -> !c.isArchived()).toList();
        }

        if (query != null && !query.isBlank()) {
            String q = query.trim().toLowerCase();
            courses = courses.stream().filter(c ->
                    (c.getMatiereCode() != null && c.getMatiereCode().toLowerCase().contains(q)) ||
                    (c.getMatiereLibelle() != null && c.getMatiereLibelle().toLowerCase().contains(q)) ||
                    (c.getClasse() != null && c.getClasse().toLowerCase().contains(q)) ||
                    (c.getGroupe() != null && c.getGroupe().toLowerCase().contains(q)) ||
                    (c.getEnseignantNom() != null && c.getEnseignantNom().toLowerCase().contains(q))
            ).toList();
        }

        if (classe != null && !classe.isBlank() && !"Toutes".equalsIgnoreCase(classe)) {
            courses = courses.stream().filter(c -> classe.equalsIgnoreCase(c.getClasse())).toList();
        }

        if (enseignant != null && !enseignant.isBlank() && !"Tous".equalsIgnoreCase(enseignant)) {
            String targetTeacher = normalizePersonName(enseignant);
            courses = courses.stream()
                    .filter(c -> c.getEnseignantNom() != null
                            && normalizePersonName(c.getEnseignantNom()).equals(targetTeacher))
                    .toList();
        }

        if (filiere != null && !filiere.isBlank() && !"Toutes".equalsIgnoreCase(filiere)) {
            courses = courses.stream().filter(c -> filiere.equalsIgnoreCase(c.getFiliere())).toList();
        }

        return courses.stream()
                .sorted(Comparator.comparing(Course::getClasse, String.CASE_INSENSITIVE_ORDER)
                        .thenComparing(c -> c.getMatiereLibelle() != null ? c.getMatiereLibelle() : "", String.CASE_INSENSITIVE_ORDER))
                .toList();
    }

    public Course getById(String id) {
        return repository.findById(id)
                .orElseThrow(() -> new IllegalArgumentException("Cours introuvable avec l'id : " + id));
    }

    public Course createCourse(Course course) {
        Subject subject = subjectRepository.findById(course.getMatiereId())
                .orElseThrow(() -> new IllegalArgumentException("Matière introuvable : " + course.getMatiereId()));

        if (course.getVolumeHorairePrevu() <= 0) {
            course.setVolumeHorairePrevu(subject.getVolumeHoraire());
        }

        boolean duplicateExists = repository.findByMatiereId(subject.getId()).stream()
                .anyMatch(c -> !c.isArchived()
                        && c.getClasse().equalsIgnoreCase(course.getClasse().trim())
                        && c.getGroupe().equalsIgnoreCase(course.getGroupe().trim())
                        && c.getSemestre().equalsIgnoreCase(course.getSemestre()));
        if (duplicateExists) {
            throw new IllegalArgumentException(
                    "Ce cours (" + subject.getCode() + " - " + course.getClasse() + " / " + course.getGroupe() + ") existe déjà pour ce semestre.");
        }

        if (course.getId() == null || course.getId().isBlank()) {
            course.setId("crs_" + UUID.randomUUID().toString().substring(0, 8));
        }
        course.setMatiereCode(subject.getCode());
        course.setMatiereLibelle(subject.getLibelle());
        if (course.getFiliere() == null || course.getFiliere().isBlank()) {
            course.setFiliere(subject.getFiliere());
        }
        course.setClasse(course.getClasse().trim());
        course.setGroupe(course.getGroupe().trim());
        course.setEnseignantNom(course.getEnseignantNom().trim());
        if (course.getStatut() == null) {
            course.setStatut(CourseStatus.en_cours);
        }
        if (course.getDateCreation() == null) {
            course.setDateCreation(Instant.now());
        }
        return repository.save(course);
    }

    public Course updateCourse(String id, Course updated) {
        Course existing = getById(id);
        Subject subject = subjectRepository.findById(updated.getMatiereId())
                .orElseThrow(() -> new IllegalArgumentException("Matière introuvable : " + updated.getMatiereId()));

        boolean duplicateExists = repository.findByMatiereId(subject.getId()).stream()
                .anyMatch(c -> !c.getId().equals(id)
                        && !c.isArchived()
                        && c.getClasse().equalsIgnoreCase(updated.getClasse().trim())
                        && c.getGroupe().equalsIgnoreCase(updated.getGroupe().trim())
                        && c.getSemestre().equalsIgnoreCase(updated.getSemestre()));
        if (duplicateExists) {
            throw new IllegalArgumentException(
                    "Un autre cours identique (" + subject.getCode() + " - " + updated.getClasse() + " / " + updated.getGroupe() + ") existe déjà.");
        }

        existing.setMatiereId(subject.getId());
        existing.setMatiereCode(subject.getCode());
        existing.setMatiereLibelle(subject.getLibelle());
        existing.setClasse(updated.getClasse().trim());
        existing.setGroupe(updated.getGroupe().trim());
        existing.setEnseignantId(updated.getEnseignantId());
        existing.setEnseignantNom(updated.getEnseignantNom().trim());
        existing.setFiliere(updated.getFiliere() != null && !updated.getFiliere().isBlank() ? updated.getFiliere() : subject.getFiliere());
        existing.setAnneeUniversitaire(updated.getAnneeUniversitaire());
        existing.setSemestre(updated.getSemestre());
        existing.setVolumeHorairePrevu(updated.getVolumeHorairePrevu() > 0 ? updated.getVolumeHorairePrevu() : subject.getVolumeHoraire());
        existing.setStatut(updated.getStatut() != null ? updated.getStatut() : CourseStatus.en_cours);
        existing.setArchived(updated.isArchived());

        return repository.save(existing);
    }

    public void deleteCourse(String id) {
        if (!repository.existsById(id)) {
            throw new IllegalArgumentException("Cours introuvable avec l'id : " + id);
        }
        repository.deleteById(id);
    }

    private String normalizePersonName(String raw) {
        if (raw == null) return "";
        return raw.toLowerCase(Locale.ROOT)
                .replaceAll("\\b(dr|pr|m|mme|mlle|mcf|ma|asst|exp)\\b\\.?", " ")
                .replaceAll("\\s+", " ")
                .trim();
    }
}
