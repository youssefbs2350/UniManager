package com.unimanager.backend.service;

import com.unimanager.backend.config.ForbiddenActionException;
import com.unimanager.backend.model.*;
import com.unimanager.backend.repository.*;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;

import java.time.LocalDate;
import java.util.*;

@Service
public class NoteAbsenceService {

    private final NoteMongoRepository noteRepo;
    private final AbsenceMongoRepository absenceRepo;
    private final StudentMongoRepository studentRepo;
    private final StudentService studentService;
    private final CourseMongoRepository courseRepo;
    private final ScheduleSessionMongoRepository sessionRepo;

    public NoteAbsenceService(
            NoteMongoRepository noteRepo,
            AbsenceMongoRepository absenceRepo,
            StudentMongoRepository studentRepo,
            StudentService studentService
    ) {
        this(noteRepo, absenceRepo, studentRepo, studentService, null, null);
    }

    @Autowired
    public NoteAbsenceService(
            NoteMongoRepository noteRepo,
            AbsenceMongoRepository absenceRepo,
            StudentMongoRepository studentRepo,
            StudentService studentService,
            CourseMongoRepository courseRepo,
            ScheduleSessionMongoRepository sessionRepo
    ) {
        this.noteRepo = noteRepo;
        this.absenceRepo = absenceRepo;
        this.studentRepo = studentRepo;
        this.studentService = studentService;
        this.courseRepo = courseRepo;
        this.sessionRepo = sessionRepo;
    }

    public List<NoteRecord> getNotes(String studentId, String classe, String matiere) {
        return getNotes(studentId, classe, matiere, null, null);
    }

    public List<NoteRecord> getNotes(String studentId, String classe, String matiere, UserRole role, String userIdentity) {
        String effectiveStudentId = (role == UserRole.ETUDIANT && userIdentity != null && !userIdentity.isBlank())
                ? userIdentity.trim()
                : studentId;
        List<NoteRecord> all = (effectiveStudentId != null && !effectiveStudentId.isBlank())
                ? noteRepo.findByStudentId(effectiveStudentId)
                : (classe != null && !classe.isBlank() ? noteRepo.findByClasse(classe) : noteRepo.findAll());

        if (matiere != null && !matiere.isBlank()) {
            String m = matiere.trim();
            all = all.stream().filter(n -> m.equalsIgnoreCase(n.getMatiereNom())).toList();
        }
        if (role == UserRole.ENSEIGNANT && userIdentity != null && !userIdentity.isBlank()) {
            TeacherScope scope = resolveTeacherScope(userIdentity);
            all = all.stream().filter(n -> isNoteAllowedForTeacher(n, scope)).toList();
        }
        return all.stream()
                .sorted(Comparator.comparing(NoteRecord::getDate, Comparator.nullsLast(Comparator.reverseOrder())))
                .toList();
    }

    public NoteRecord createNote(NoteRecord note) {
        return createNote(note, null, null);
    }

    public NoteRecord createNote(NoteRecord note, UserRole role, String userIdentity) {
        if (role == UserRole.ENSEIGNANT && userIdentity != null && !userIdentity.isBlank()) {
            TeacherScope scope = resolveTeacherScope(userIdentity);
            if (!isSubjectAllowedForTeacher(note.getMatiereCode(), note.getMatiereNom(), note.getEnseignantNom(), scope)) {
                throw new ForbiddenActionException("Accès refusé (ENSEIGNANT) : vous ne pouvez saisir des notes ou examens que pour vos propres matières.");
            }
            if (note.getEnseignantNom() == null || note.getEnseignantNom().isBlank()) {
                note.setEnseignantNom(userIdentity.trim());
            }
        }
        Student student = studentRepo.findById(note.getStudentId())
                .orElseThrow(() -> new IllegalArgumentException("Étudiant introuvable : " + note.getStudentId()));
        if (note.getValeur() == null || note.getValeur() < 0 || note.getValeur() > 20) {
            throw new IllegalArgumentException("La note doit être comprise entre 0 et 20.");
        }
        if (note.getId() == null || note.getId().isBlank()) {
            note.setId("not_" + UUID.randomUUID().toString().substring(0, 8));
        }
        note.setStudentNom(student.getPrenom() + " " + student.getNom());
        if (note.getClasse() == null || note.getClasse().isBlank()) {
            note.setClasse(student.getClasse());
        }
        if (note.getYearNumber() <= 0) {
            note.setYearNumber(student.getCurrentYear());
        }
        if (note.getDate() == null) {
            note.setDate(LocalDate.now());
        }
        return noteRepo.save(note);
    }

    public NoteRecord updateNote(String id, NoteRecord updated) {
        return updateNote(id, updated, null, null);
    }

    public NoteRecord updateNote(String id, NoteRecord updated, UserRole role, String userIdentity) {
        NoteRecord existing = noteRepo.findById(id)
                .orElseThrow(() -> new IllegalArgumentException("Note introuvable : " + id));
        if (role == UserRole.ENSEIGNANT && userIdentity != null && !userIdentity.isBlank()) {
            TeacherScope scope = resolveTeacherScope(userIdentity);
            if (!isNoteAllowedForTeacher(existing, scope)
                    || !isSubjectAllowedForTeacher(updated.getMatiereCode(), updated.getMatiereNom(), updated.getEnseignantNom(), scope)) {
                throw new ForbiddenActionException("Accès refusé (ENSEIGNANT) : vous ne pouvez modifier que les notes et examens de vos propres matières.");
            }
        }
        if (updated.getValeur() == null || updated.getValeur() < 0 || updated.getValeur() > 20) {
            throw new IllegalArgumentException("La note doit être comprise entre 0 et 20.");
        }
        existing.setMatiereNom(updated.getMatiereNom());
        existing.setMatiereCode(updated.getMatiereCode());
        existing.setValeur(updated.getValeur());
        existing.setCoefficient(updated.getCoefficient() > 0 ? updated.getCoefficient() : 1.0);
        existing.setType(updated.getType());
        existing.setSemestre(updated.getSemestre());
        if (updated.getDate() != null) {
            existing.setDate(updated.getDate());
        }
        return noteRepo.save(existing);
    }

    public void deleteNote(String id) {
        deleteNote(id, null, null);
    }

    public void deleteNote(String id, UserRole role, String userIdentity) {
        NoteRecord existing = noteRepo.findById(id)
                .orElseThrow(() -> new IllegalArgumentException("Note introuvable : " + id));
        if (role == UserRole.ENSEIGNANT && userIdentity != null && !userIdentity.isBlank()) {
            TeacherScope scope = resolveTeacherScope(userIdentity);
            if (!isNoteAllowedForTeacher(existing, scope)) {
                throw new ForbiddenActionException("Accès refusé (ENSEIGNANT) : vous ne pouvez supprimer que les notes et examens de vos propres matières.");
            }
        }
        noteRepo.deleteById(id);
    }

    public List<AbsenceRecord> getAbsences(String studentId, String classe, String statut) {
        return getAbsences(studentId, classe, statut, null, null);
    }

    public List<AbsenceRecord> getAbsences(String studentId, String classe, String statut, UserRole role, String userIdentity) {
        String effectiveStudentId = (role == UserRole.ETUDIANT && userIdentity != null && !userIdentity.isBlank())
                ? userIdentity.trim()
                : studentId;
        List<AbsenceRecord> all = (effectiveStudentId != null && !effectiveStudentId.isBlank())
                ? absenceRepo.findByStudentId(effectiveStudentId)
                : (classe != null && !classe.isBlank() ? absenceRepo.findByClasse(classe) : absenceRepo.findAll());

        if (statut != null && !statut.isBlank()) {
            all = all.stream().filter(a -> statut.equalsIgnoreCase(a.getStatut())).toList();
        }
        if (role == UserRole.ENSEIGNANT && userIdentity != null && !userIdentity.isBlank()) {
            TeacherScope scope = resolveTeacherScope(userIdentity);
            all = all.stream().filter(a -> isAbsenceAllowedForTeacher(a, scope)).toList();
        }
        return all.stream()
                .sorted(Comparator.comparing(AbsenceRecord::getDate, Comparator.nullsLast(Comparator.reverseOrder())))
                .toList();
    }

    public AbsenceRecord createAbsence(AbsenceRecord absence) {
        return createAbsence(absence, null, null);
    }

    public AbsenceRecord createAbsence(AbsenceRecord absence, UserRole role, String userIdentity) {
        if (role == UserRole.ENSEIGNANT && userIdentity != null && !userIdentity.isBlank()) {
            TeacherScope scope = resolveTeacherScope(userIdentity);
            if (!isSubjectAllowedForTeacher(null, absence.getMatiereNom(), absence.getEnseignantNom(), scope)) {
                throw new ForbiddenActionException("Accès refusé (ENSEIGNANT) : vous ne pouvez faire l'appel que pour vos propres séances/matières.");
            }
            if (absence.getEnseignantNom() == null || absence.getEnseignantNom().isBlank()) {
                absence.setEnseignantNom(userIdentity.trim());
            }
        }
        Student student = studentRepo.findById(absence.getStudentId())
                .orElseThrow(() -> new IllegalArgumentException("Étudiant introuvable : " + absence.getStudentId()));
        LocalDate date = absence.getDate() != null ? absence.getDate() : LocalDate.now();
        if (absenceRepo.existsByStudentIdAndMatiereNomIgnoreCaseAndDate(student.getId(), absence.getMatiereNom(), date)) {
            throw new IllegalArgumentException("Une absence est déjà enregistrée pour " + student.getPrenom() + " " + student.getNom() + " en " + absence.getMatiereNom() + " le " + date + ".");
        }
        if (absence.getId() == null || absence.getId().isBlank()) {
            absence.setId("abs_" + UUID.randomUUID().toString().substring(0, 8));
        }
        absence.setStudentNom(student.getPrenom() + " " + student.getNom());
        if (absence.getClasse() == null || absence.getClasse().isBlank()) {
            absence.setClasse(student.getClasse());
        }
        absence.setDate(date);
        if (absence.getStatut() == null || absence.getStatut().isBlank()) {
            absence.setStatut("non_justifiee");
        }
        return absenceRepo.save(absence);
    }

    public AbsenceRecord justifyAbsence(String id, String newStatut, String motif) {
        return justifyAbsence(id, newStatut, motif, null, null);
    }

    public AbsenceRecord justifyAbsence(String id, String newStatut, String motif, UserRole role, String userIdentity) {
        AbsenceRecord existing = absenceRepo.findById(id)
                .orElseThrow(() -> new IllegalArgumentException("Absence introuvable : " + id));
        if (role == UserRole.ENSEIGNANT && userIdentity != null && !userIdentity.isBlank()) {
            TeacherScope scope = resolveTeacherScope(userIdentity);
            if (!isAbsenceAllowedForTeacher(existing, scope)) {
                throw new ForbiddenActionException("Accès refusé (ENSEIGNANT) : vous ne pouvez gérer que les absences de vos propres matières.");
            }
        }
        if (role == UserRole.ETUDIANT && userIdentity != null && !userIdentity.isBlank()
                && !userIdentity.trim().equals(existing.getStudentId())) {
            throw new ForbiddenActionException("Accès refusé (ETUDIANT) : vous ne pouvez justifier que vos propres absences.");
        }
        if (!Set.of("justifiee", "non_justifiee", "en_attente").contains(newStatut)) {
            throw new IllegalArgumentException("Statut d'absence invalide : " + newStatut);
        }
        existing.setStatut(newStatut);
        if (motif != null) {
            existing.setMotifJustification(motif.trim());
        }
        return absenceRepo.save(existing);
    }

    public void deleteAbsence(String id) {
        deleteAbsence(id, null, null);
    }

    public void deleteAbsence(String id, UserRole role, String userIdentity) {
        AbsenceRecord existing = absenceRepo.findById(id)
                .orElseThrow(() -> new IllegalArgumentException("Absence introuvable : " + id));
        if (role == UserRole.ENSEIGNANT && userIdentity != null && !userIdentity.isBlank()) {
            TeacherScope scope = resolveTeacherScope(userIdentity);
            if (!isAbsenceAllowedForTeacher(existing, scope)) {
                throw new ForbiddenActionException("Accès refusé (ENSEIGNANT) : vous ne pouvez supprimer que les absences de vos propres matières.");
            }
        }
        absenceRepo.deleteById(id);
    }

    /**
     * Synchronisation Module 4 -> Module 1 :
     * Calcule la moyenne pondérée, les notes par matière et le classement dans la classe,
     * puis publie le résultat annuel dans Student.historique via StudentService.applyAnnualResult.
     */
    public Student publishAnnualResultForStudent(String studentId, String academicYear) {
        Student student = studentService.getStudentById(studentId);
        List<NoteRecord> studentNotes = noteRepo.findByStudentId(studentId);
        if (studentNotes.isEmpty()) {
            throw new IllegalArgumentException("Aucune note enregistrée pour calculer le relevé annuel de " + student.getPrenom() + " " + student.getNom() + ".");
        }

        // Grouper par matière pour calculer les moyennes par matière
        Map<String, List<NoteRecord>> bySubject = new LinkedHashMap<>();
        for (NoteRecord n : studentNotes) {
            bySubject.computeIfAbsent(n.getMatiereNom(), k -> new ArrayList<>()).add(n);
        }

        List<SubjectGrade> subjectGrades = new ArrayList<>();
        double totalWeighted = 0;
        double totalCoefs = 0;

        for (var entry : bySubject.entrySet()) {
            double sSum = 0;
            double sCoef = 0;
            String code = entry.getKey().substring(0, Math.min(4, entry.getKey().length())).toUpperCase();
            for (NoteRecord n : entry.getValue()) {
                sSum += n.getValeur() * n.getCoefficient();
                sCoef += n.getCoefficient();
                if (n.getMatiereCode() != null && !n.getMatiereCode().isBlank()) {
                    code = n.getMatiereCode();
                }
            }
            double subjAvg = round2(sSum / Math.max(1.0, sCoef));
            subjectGrades.add(new SubjectGrade(code, entry.getKey(), sCoef, subjAvg));
            totalWeighted += subjAvg * sCoef;
            totalCoefs += sCoef;
        }

        double overallAvg = round2(totalWeighted / Math.max(1.0, totalCoefs));

        // Calcul du classement dans la classe
        List<Student> classmates = studentRepo.findByClasse(student.getClasse());
        List<Double> averages = new ArrayList<>();
        for (Student mate : classmates) {
            List<NoteRecord> mateNotes = noteRepo.findByStudentId(mate.getId());
            if (!mateNotes.isEmpty()) {
                double mSum = mateNotes.stream().mapToDouble(n -> n.getValeur() * n.getCoefficient()).sum();
                double mCoef = mateNotes.stream().mapToDouble(NoteRecord::getCoefficient).sum();
                averages.add(round2(mSum / Math.max(1.0, mCoef)));
            } else if (mate.getHistorique() != null && !mate.getHistorique().isEmpty()) {
                averages.add(mate.getHistorique().get(mate.getHistorique().size() - 1).getAverage());
            } else {
                averages.add(10.0);
            }
        }
        averages.sort(Comparator.reverseOrder());
        int rank = 1;
        for (Double a : averages) {
            if (a > overallAvg) rank++;
        }

        AnnualResult annualResult = overallAvg >= 10.0 ? AnnualResult.admis : AnnualResult.redoublant;
        String mention = overallAvg >= 16 ? "Très Bien"
                : (overallAvg >= 14 ? "Bien"
                : (overallAvg >= 12 ? "Assez Bien"
                : (overallAvg >= 10 ? "Passable" : "Insuffisant")));
        String decision = annualResult == AnnualResult.admis
                ? (student.getCurrentYear() >= student.getProgramDurationYears() ? "Diplômé" : "Admis année suivante")
                : "Redoublant";

        AcademicRecord record = new AcademicRecord(
                (academicYear != null && !academicYear.isBlank()) ? academicYear : "2025-2026",
                student.getCurrentYear(),
                student.getNiveau(),
                student.getClasse(),
                overallAvg,
                rank,
                Math.max(1, classmates.size()),
                annualResult,
                mention,
                decision,
                subjectGrades
        );

        return studentService.applyAnnualResult(studentId, record);
    }

    public Map<String, Object> getDashboardStats() {
        return getDashboardStats(null, null);
    }

    public Map<String, Object> getStudentRankingSummary(String studentId) {
        Student student = studentService.getStudentById(studentId);
        List<Student> allActive = studentRepo.findByArchivedFalse();
        if (allActive.isEmpty()) {
            allActive = List.of(student);
        }

        double myAvg = computeOverallAverageForStudent(student);
        List<Student> classmates = allActive.stream()
                .filter(s -> student.getClasse() != null && student.getClasse().equalsIgnoreCase(s.getClasse()))
                .toList();
        if (classmates.isEmpty()) {
            classmates = List.of(student);
        }

        List<Double> classAvgs = classmates.stream().map(this::computeOverallAverageForStudent).toList();
        int classRank = 1;
        for (double a : classAvgs) {
            if (a > myAvg) classRank++;
        }
        double classAvgMean = round2(classAvgs.stream().mapToDouble(Double::doubleValue).average().orElse(myAvg));

        List<Double> facAvgs = allActive.stream().map(this::computeOverallAverageForStudent).toList();
        int facultyRank = 1;
        for (double a : facAvgs) {
            if (a > myAvg) facultyRank++;
        }
        double facultyAvgMean = round2(facAvgs.stream().mapToDouble(Double::doubleValue).average().orElse(myAvg));

        Map<String, Object> summary = new LinkedHashMap<>();
        summary.put("studentId", student.getId());
        summary.put("classe", student.getClasse());
        summary.put("average", myAvg);
        summary.put("classRank", classRank);
        summary.put("classTotal", classmates.size());
        summary.put("classAverage", classAvgMean);
        summary.put("facultyRank", facultyRank);
        summary.put("facultyTotal", allActive.size());
        summary.put("facultyAverage", facultyAvgMean);
        return summary;
    }

    private double computeOverallAverageForStudent(Student s) {
        List<NoteRecord> sNotes = noteRepo.findByStudentId(s.getId());
        if (!sNotes.isEmpty()) {
            double sum = sNotes.stream().mapToDouble(n -> n.getValeur() * n.getCoefficient()).sum();
            double coef = sNotes.stream().mapToDouble(NoteRecord::getCoefficient).sum();
            return round2(sum / Math.max(1.0, coef));
        }
        if (s.getHistorique() != null && !s.getHistorique().isEmpty()) {
            return round2(s.getHistorique().get(s.getHistorique().size() - 1).getAverage());
        }
        return 0.0;
    }

    public Map<String, Object> getDashboardStats(UserRole role, String userIdentity) {
        if (role == UserRole.ETUDIANT && userIdentity != null && !userIdentity.isBlank()) {
            String sid = userIdentity.trim();
            List<NoteRecord> myNotes = noteRepo.findByStudentId(sid);
            List<AbsenceRecord> myAbsences = absenceRepo.findByStudentId(sid);
            long pending = myAbsences.stream().filter(a -> "en_attente".equalsIgnoreCase(a.getStatut())).count();
            long unjustified = myAbsences.stream().filter(a -> "non_justifiee".equalsIgnoreCase(a.getStatut())).count();
            Map<String, Object> ranking = getStudentRankingSummary(sid);

            Map<String, Object> out = new LinkedHashMap<>();
            out.put("totalNotes", myNotes.size());
            out.put("totalAbsences", myAbsences.size());
            out.put("pendingJustifications", pending);
            out.put("unjustifiedAbsences", unjustified);
            out.put("ranking", ranking);
            out.put("classAverages", List.of());
            out.put("lowAverageAlerts", List.of());
            out.put("highAbsenceAlerts", List.of());
            out.put("missingGradeAlerts", List.of());
            return out;
        }
        List<Student> students = studentRepo.findByArchivedFalse();
        Map<String, List<Student>> byClass = new TreeMap<>();
        for (Student s : students) {
            byClass.computeIfAbsent(s.getClasse(), k -> new ArrayList<>()).add(s);
        }

        List<Map<String, Object>> classAverages = new ArrayList<>();
        List<Map<String, Object>> lowAverageAlerts = new ArrayList<>();
        List<Map<String, Object>> highAbsenceAlerts = new ArrayList<>();
        List<Map<String, Object>> missingGradeAlerts = new ArrayList<>();

        for (var entry : byClass.entrySet()) {
            double cSum = 0;
            double cCoef = 0;
            for (Student s : entry.getValue()) {
                List<NoteRecord> sNotes = noteRepo.findByStudentId(s.getId());
                if (sNotes.isEmpty()) {
                    missingGradeAlerts.add(Map.of(
                            "studentId", s.getId(),
                            "nomComplet", s.getPrenom() + " " + s.getNom(),
                            "classe", s.getClasse()
                    ));
                } else {
                    double sSum = sNotes.stream().mapToDouble(n -> n.getValeur() * n.getCoefficient()).sum();
                    double sCoef = sNotes.stream().mapToDouble(NoteRecord::getCoefficient).sum();
                    double avg = round2(sSum / Math.max(1.0, sCoef));
                    cSum += sSum;
                    cCoef += sCoef;
                    if (avg < 10.0) {
                        lowAverageAlerts.add(Map.of(
                                "studentId", s.getId(),
                                "nomComplet", s.getPrenom() + " " + s.getNom(),
                                "classe", s.getClasse(),
                                "moyenne", avg
                        ));
                    }
                }

                long unjustified = absenceRepo.findByStudentId(s.getId()).stream()
                        .filter(a -> "non_justifiee".equalsIgnoreCase(a.getStatut()))
                        .count();
                if (unjustified >= 2) {
                    highAbsenceAlerts.add(Map.of(
                            "studentId", s.getId(),
                            "nomComplet", s.getPrenom() + " " + s.getNom(),
                            "classe", s.getClasse(),
                            "absencesNonJustifiees", unjustified
                    ));
                }
            }
            Map<String, Object> cMap = new LinkedHashMap<>();
            cMap.put("classe", entry.getKey());
            cMap.put("nbEtudiants", entry.getValue().size());
            cMap.put("moyenne", cCoef > 0 ? round2(cSum / cCoef) : null);
            classAverages.add(cMap);
        }

        long totalNotes = noteRepo.count();
        long totalAbsences = absenceRepo.count();
        long pendingJustifications = absenceRepo.findAll().stream()
                .filter(a -> "en_attente".equalsIgnoreCase(a.getStatut()))
                .count();

        return Map.of(
                "totalNotes", totalNotes,
                "totalAbsences", totalAbsences,
                "pendingJustifications", pendingJustifications,
                "classAverages", classAverages,
                "lowAverageAlerts", lowAverageAlerts,
                "highAbsenceAlerts", highAbsenceAlerts,
                "missingGradeAlerts", missingGradeAlerts
        );
    }

    private double round2(double v) {
        return Math.round(v * 100.0) / 100.0;
    }

    private record TeacherScope(String normName, Set<String> subjectCodes, Set<String> subjectNames) {}

    private TeacherScope resolveTeacherScope(String teacherIdentity) {
        String norm = normalizePersonName(teacherIdentity);
        Set<String> codes = new HashSet<>();
        Set<String> names = new HashSet<>();
        if (courseRepo != null) {
            for (Course c : courseRepo.findAll()) {
                if (!c.isArchived() && normalizePersonName(c.getEnseignantNom()).equals(norm)) {
                    if (c.getMatiereCode() != null) codes.add(c.getMatiereCode().trim().toUpperCase(Locale.ROOT));
                    if (c.getMatiereLibelle() != null) names.add(c.getMatiereLibelle().trim().toLowerCase(Locale.ROOT));
                }
            }
        }
        if (sessionRepo != null) {
            for (ScheduleSession s : sessionRepo.findAll()) {
                if (normalizePersonName(s.getEnseignantNom()).equals(norm)) {
                    if (s.getMatiereCode() != null) codes.add(s.getMatiereCode().trim().toUpperCase(Locale.ROOT));
                    if (s.getMatiereLibelle() != null) names.add(s.getMatiereLibelle().trim().toLowerCase(Locale.ROOT));
                }
            }
        }
        return new TeacherScope(norm, codes, names);
    }

    private boolean isNoteAllowedForTeacher(NoteRecord n, TeacherScope scope) {
        return isSubjectAllowedForTeacher(n.getMatiereCode(), n.getMatiereNom(), n.getEnseignantNom(), scope);
    }

    private boolean isAbsenceAllowedForTeacher(AbsenceRecord a, TeacherScope scope) {
        return isSubjectAllowedForTeacher(null, a.getMatiereNom(), a.getEnseignantNom(), scope);
    }

    private boolean isSubjectAllowedForTeacher(String code, String name, String creatorTeacher, TeacherScope scope) {
        if (creatorTeacher != null && !creatorTeacher.isBlank()
                && normalizePersonName(creatorTeacher).equals(scope.normName())) {
            return true;
        }
        if (code != null && !code.isBlank() && scope.subjectCodes().contains(code.trim().toUpperCase(Locale.ROOT))) {
            return true;
        }
        if (name != null && !name.isBlank() && scope.subjectNames().contains(name.trim().toLowerCase(Locale.ROOT))) {
            return true;
        }
        return false;
    }

    private String normalizePersonName(String raw) {
        if (raw == null) return "";
        return raw.toLowerCase(Locale.ROOT)
                .replaceAll("\\b(dr|pr|m|mme|mlle|mcf|ma|asst|exp)\\b\\.?", " ")
                .replaceAll("\\s+", " ")
                .trim();
    }
}
