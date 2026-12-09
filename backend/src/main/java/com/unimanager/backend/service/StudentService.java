package com.unimanager.backend.service;

import com.unimanager.backend.model.*;
import com.unimanager.backend.repository.StudentMongoRepository;
import org.springframework.data.mongodb.core.query.Criteria;
import org.springframework.data.mongodb.core.query.Query;
import org.springframework.data.mongodb.gridfs.GridFsTemplate;
import org.springframework.stereotype.Service;

import java.time.Instant;
import java.util.Comparator;
import java.util.List;
import java.util.Map;
import java.util.UUID;

@Service
public class StudentService {

    private final StudentMongoRepository repository;
    private final MatriculeGeneratorService matriculeGenerator;
    private final GridFsTemplate gridFsTemplate;

    public StudentService(StudentMongoRepository repository, MatriculeGeneratorService matriculeGenerator, GridFsTemplate gridFsTemplate) {
        this.repository = repository;
        this.matriculeGenerator = matriculeGenerator;
        this.gridFsTemplate = gridFsTemplate;
    }

    public List<Student> getAllStudents(String query, StudentStatus status, StudentType studentType, String filiere, boolean includeArchived, String sortBy) {
        List<Student> students = repository.findAll();

        if (!includeArchived) {
            students = students.stream().filter(s -> !s.isArchived()).toList();
        }

        if (query != null && !query.isBlank()) {
            String q = query.trim().toLowerCase();
            students = students.stream().filter(s ->
                    (s.getNom() != null && s.getNom().toLowerCase().contains(q)) ||
                    (s.getPrenom() != null && s.getPrenom().toLowerCase().contains(q)) ||
                    (s.getMatricule() != null && s.getMatricule().toLowerCase().contains(q)) ||
                    (s.getEmail() != null && s.getEmail().toLowerCase().contains(q)) ||
                    (s.getClasse() != null && s.getClasse().toLowerCase().contains(q))
            ).toList();
        }

        if (status != null) {
            students = students.stream().filter(s -> s.getStatut() == status).toList();
        }

        if (studentType != null) {
            students = students.stream().filter(s -> s.getStudentType() == studentType).toList();
        }

        if (filiere != null && !filiere.isBlank() && !"Toutes".equalsIgnoreCase(filiere)) {
            students = students.stream().filter(s -> filiere.equalsIgnoreCase(s.getFiliere())).toList();
        }

        Comparator<Student> comparator = switch (sortBy != null ? sortBy : "name_asc") {
            case "name_desc" -> Comparator.comparing(Student::getNom, String.CASE_INSENSITIVE_ORDER).reversed();
            case "matricule" -> Comparator.comparing(Student::getMatricule, String.CASE_INSENSITIVE_ORDER);
            case "date" -> Comparator.comparing(Student::getDateCreation, Comparator.nullsLast(Comparator.naturalOrder())).reversed();
            default -> Comparator.comparing(Student::getNom, String.CASE_INSENSITIVE_ORDER);
        };

        return students.stream().sorted(comparator).toList();
    }

    public Student getStudentById(String id) {
        return repository.findById(id)
                .orElseThrow(() -> new IllegalArgumentException("Étudiant introuvable avec l'id : " + id));
    }

    public Student createStudent(Student student) {
        // Règle CDC : Le statut "Diplômé" ne peut pas être saisi manuellement
        if (student.getStatut() == StudentStatus.diplome) {
            throw new IllegalArgumentException("Le statut 'Diplômé' est calculé automatiquement et ne peut pas être saisi manuellement.");
        }
        if (student.getStatut() == null) {
            student.setStatut(StudentStatus.en_cours);
        }

        // Génération automatique du matricule selon le format PARCOURS_SPÉCIALITÉ_GENRE_ID
        if (student.getMatricule() == null || student.getMatricule().isBlank()) {
            student.setMatricule(matriculeGenerator.generateUniqueMatricule(
                    student.getStudentType(), student.getFiliere(), student.getGenre()));
        } else {
            student.setMatricule(student.getMatricule().trim().toUpperCase());
            if (repository.existsByMatriculeIgnoreCase(student.getMatricule())) {
                throw new IllegalArgumentException("Le matricule " + student.getMatricule() + " est déjà attribué à un autre étudiant.");
            }
        }

        student.setEmail(student.getEmail().trim().toLowerCase());

        // Règle CDC : Une adresse email ne peut pas être associée à deux comptes actifs (en_cours)
        if (student.getStatut() == StudentStatus.en_cours &&
            repository.existsByEmailIgnoreCaseAndStatutNot(student.getEmail(), StudentStatus.suspendu)) {
            throw new IllegalArgumentException("L'adresse email " + student.getEmail() + " est déjà associée à un autre compte actif.");
        }

        if (student.getClasse() == null || student.getClasse().isBlank()) {
            throw new IllegalArgumentException("Un étudiant doit obligatoirement être rattaché à une classe.");
        }

        validateAlternanceEligibility(student.getStudentType(), student.getNiveau());
        validateSuspensionReason(student.getStatut(), student.getSuspensionReason());
        if (student.getStatut() != StudentStatus.suspendu) {
            student.setSuspensionReason(null);
        }

        if (student.getDateCreation() == null) {
            student.setDateCreation(Instant.now());
        }

        return repository.save(student);
    }

    public Student updateStudent(String id, Student updated) {
        Student existing = getStudentById(id);

        // Règle CDC : Le statut "Diplômé" ne peut pas être saisi manuellement
        if (updated.getStatut() == StudentStatus.diplome && existing.getStatut() != StudentStatus.diplome) {
            throw new IllegalArgumentException("Le statut 'Diplômé' est calculé automatiquement à partir des résultats annuels.");
        }

        String cleanEmail = updated.getEmail().trim().toLowerCase();
        if (updated.getStatut() == StudentStatus.en_cours &&
            repository.existsByEmailIgnoreCaseAndStatutNotAndIdNot(cleanEmail, StudentStatus.suspendu, id)) {
            throw new IllegalArgumentException("Cette adresse email est déjà utilisée par un compte actif.");
        }

        validateAlternanceEligibility(updated.getStudentType(), updated.getNiveau());
        validateSuspensionReason(updated.getStatut(), updated.getSuspensionReason());

        // Règle CDC : Si le type, la spécialité ou le genre change, un nouveau matricule est généré et l'ancien conservé
        boolean typeChanged = updated.getStudentType() != null && updated.getStudentType() != existing.getStudentType();
        boolean filiereChanged = updated.getFiliere() != null && !updated.getFiliere().equalsIgnoreCase(existing.getFiliere());
        boolean genreChanged = updated.getGenre() != null && !updated.getGenre().equalsIgnoreCase(existing.getGenre());

        if (typeChanged || filiereChanged || genreChanged) {
            if (existing.getMatricule() != null && !existing.getMatricule().isBlank()) {
                existing.getMatriculeHistory().add(existing.getMatricule());
            }
            if (updated.getStudentType() != null) {
                existing.setStudentType(updated.getStudentType());
            }
            existing.setMatricule(matriculeGenerator.generateUniqueMatricule(
                    existing.getStudentType(), updated.getFiliere(), updated.getGenre()));
        } else if (updated.getMatricule() != null && !updated.getMatricule().isBlank()) {
            String cleanMatricule = updated.getMatricule().trim().toUpperCase();
            if (repository.existsByMatriculeIgnoreCaseAndIdNot(cleanMatricule, id)) {
                throw new IllegalArgumentException("Le matricule " + cleanMatricule + " existe déjà.");
            }
            existing.setMatricule(cleanMatricule);
        }

        existing.setNom(updated.getNom().trim());
        existing.setPrenom(updated.getPrenom().trim());
        existing.setDateNaissance(updated.getDateNaissance());
        existing.setEmail(cleanEmail);
        existing.setTelephone(updated.getTelephone().trim());
        existing.setFiliere(updated.getFiliere());
        existing.setNiveau(updated.getNiveau());
        existing.setClasse(updated.getClasse());
        existing.setProgramDurationYears(updated.getProgramDurationYears() > 0 ? updated.getProgramDurationYears() : existing.getProgramDurationYears());
        existing.setCurrentYear(updated.getCurrentYear() > 0 ? updated.getCurrentYear() : existing.getCurrentYear());
        existing.setStatut(updated.getStatut());
        existing.setSuspensionReason(updated.getStatut() == StudentStatus.suspendu
                ? updated.getSuspensionReason().trim()
                : null);
        existing.setGenre(updated.getGenre());
        existing.setAdresse(updated.getAdresse());
        existing.setArchived(updated.isArchived());
        if (updated.getAvatarFileId() != null) {
            existing.setAvatarFileId(updated.getAvatarFileId());
        }
        if (updated.getDocuments() != null) {
            existing.setDocuments(updated.getDocuments());
        }
        if (updated.getHistorique() != null) {
            existing.setHistorique(updated.getHistorique());
        }

        return repository.save(existing);
    }

    /**
     * Saisie manuelle du statut par l'administrateur : uniquement En cours ou Suspendu.
     * Le statut Diplômé est interdit en saisie manuelle.
     */
    public Student updateStatus(String id, StudentStatus newStatus, String suspensionReason) {
        if (newStatus == StudentStatus.diplome) {
            throw new IllegalArgumentException("Le statut 'Diplômé' ne peut pas être saisi manuellement.");
        }
        validateSuspensionReason(newStatus, suspensionReason);

        Student existing = getStudentById(id);
        if (newStatus == StudentStatus.en_cours &&
            repository.existsByEmailIgnoreCaseAndStatutNotAndIdNot(existing.getEmail(), StudentStatus.suspendu, id)) {
            throw new IllegalArgumentException("Impossible de réactiver : email déjà lié à un autre compte actif.");
        }

        existing.setStatut(newStatus);
        if (newStatus == StudentStatus.suspendu) {
            existing.setSuspensionReason(suspensionReason.trim());
        } else {
            existing.setSuspensionReason(null);
            recalculateAcademicProgression(existing);
        }
        return repository.save(existing);
    }

    private void validateSuspensionReason(StudentStatus status, String reason) {
        if (status == StudentStatus.suspendu && (reason == null || reason.isBlank())) {
            throw new IllegalArgumentException("La cause de suspension est obligatoire pour un étudiant suspendu.");
        }
    }

    /**
     * Calcul automatique de l'année et du statut à partir du résultat annuel (Module 4)
     * et de la durée du parcours.
     */
    private void validateAlternanceEligibility(StudentType type, String niveau) {
        if (type == StudentType.alternant && niveau != null && niveau.toLowerCase().contains("licence")) {
            throw new IllegalArgumentException("L'alternance n'est pas disponible en Licence (uniquement en Mastère ou Cycle Ingénieur).");
        }
    }

    public Student applyAnnualResult(String id, AcademicRecord record) {
        Student student = getStudentById(id);

        // Ajout ou mise à jour du relevé pour l'année concernée
        List<AcademicRecord> history = student.getHistorique();
        history.removeIf(r -> r.getAcademicYear().equalsIgnoreCase(record.getAcademicYear()));
        history.add(record);
        history.sort(Comparator.comparing(AcademicRecord::getAcademicYear));

        recalculateAcademicProgression(student);
        return repository.save(student);
    }

    private void recalculateAcademicProgression(Student student) {
        // Règle CDC : Le statut "Suspendu" reste prioritaire
        boolean isSuspended = student.getStatut() == StudentStatus.suspendu;
        int duration = Math.max(1, student.getProgramDurationYears());

        int year = 1;
        boolean allYearsCompleteAndPassed = true;

        for (int y = 1; y <= duration; y++) {
            final int targetYear = y;
            AcademicRecord rec = student.getHistorique().stream()
                    .filter(r -> r.getYearNumber() == targetYear)
                    .findFirst()
                    .orElse(null);

            if (rec == null
                    || rec.getAnnualResult() != AnnualResult.admis
                    || rec.getAverage() < 10.0
                    || rec.getRank() == null
                    || rec.getTotalStudents() == null
                    || rec.getGrades() == null
                    || rec.getGrades().isEmpty()) {
                allYearsCompleteAndPassed = false;
                year = y;
                break;
            }
            year = Math.min(duration, y + 1);
        }

        StudentStatus computedStatus = allYearsCompleteAndPassed
                ? StudentStatus.diplome
                : StudentStatus.en_cours;

        student.setCurrentYear(allYearsCompleteAndPassed ? duration : year);
        if (!isSuspended) {
            student.setStatut(computedStatus);
        }
    }

    public Student toggleArchive(String id, boolean archived) {
        Student student = getStudentById(id);
        student.setArchived(archived);
        return repository.save(student);
    }

    public Student addDocument(String id, StudentDocument doc) {
        Student existing = getStudentById(id);
        if (doc.getId() == null || doc.getId().isBlank()) {
            doc.setId("doc_" + UUID.randomUUID().toString().substring(0, 8));
        }
        if (doc.getUploadDate() == null) {
            doc.setUploadDate(Instant.now());
        }
        existing.getDocuments().add(doc);
        return repository.save(existing);
    }

    public Student deleteDocument(String studentId, String docId) {
        Student existing = getStudentById(studentId);
        StudentDocument target = existing.getDocuments().stream()
                .filter(d -> docId.equals(d.getId()))
                .findFirst()
                .orElseThrow(() -> new IllegalArgumentException("Document introuvable : " + docId));

        if (target.getFileId() != null && !target.getFileId().isBlank()) {
            gridFsTemplate.delete(new Query(Criteria.where("_id").is(target.getFileId())));
        }

        existing.getDocuments().removeIf(d -> docId.equals(d.getId()));
        return repository.save(existing);
    }

    public void deleteStudent(String id) {
        if (!repository.existsById(id)) {
            throw new IllegalArgumentException("Étudiant introuvable.");
        }
        repository.deleteById(id);
    }

    public Map<String, Long> getStats() {
        return Map.of(
                "total", repository.countByArchivedFalse(),
                "en_cours", repository.countByStatutAndArchivedFalse(StudentStatus.en_cours),
                "suspendu", repository.countByStatutAndArchivedFalse(StudentStatus.suspendu),
                "diplome", repository.countByStatutAndArchivedFalse(StudentStatus.diplome)
        );
    }
}
