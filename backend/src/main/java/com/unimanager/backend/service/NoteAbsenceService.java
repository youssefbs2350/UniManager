package com.unimanager.backend.service;

import com.unimanager.backend.model.*;
import com.unimanager.backend.repository.AbsenceMongoRepository;
import com.unimanager.backend.repository.NoteMongoRepository;
import com.unimanager.backend.repository.StudentMongoRepository;
import org.springframework.stereotype.Service;

import java.time.LocalDate;
import java.util.*;

@Service
public class NoteAbsenceService {

    private final NoteMongoRepository noteRepo;
    private final AbsenceMongoRepository absenceRepo;
    private final StudentMongoRepository studentRepo;
    private final StudentService studentService;

    public NoteAbsenceService(
            NoteMongoRepository noteRepo,
            AbsenceMongoRepository absenceRepo,
            StudentMongoRepository studentRepo,
            StudentService studentService
    ) {
        this.noteRepo = noteRepo;
        this.absenceRepo = absenceRepo;
        this.studentRepo = studentRepo;
        this.studentService = studentService;
    }

    public List<NoteRecord> getNotes(String studentId, String classe, String matiere) {
        List<NoteRecord> all = (studentId != null && !studentId.isBlank())
                ? noteRepo.findByStudentId(studentId)
                : (classe != null && !classe.isBlank() ? noteRepo.findByClasse(classe) : noteRepo.findAll());

        if (matiere != null && !matiere.isBlank()) {
            String m = matiere.trim();
            all = all.stream().filter(n -> m.equalsIgnoreCase(n.getMatiereNom())).toList();
        }
        return all.stream()
                .sorted(Comparator.comparing(NoteRecord::getDate, Comparator.nullsLast(Comparator.reverseOrder())))
                .toList();
    }

    public NoteRecord createNote(NoteRecord note) {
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
        NoteRecord existing = noteRepo.findById(id)
                .orElseThrow(() -> new IllegalArgumentException("Note introuvable : " + id));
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
        if (!noteRepo.existsById(id)) {
            throw new IllegalArgumentException("Note introuvable : " + id);
        }
        noteRepo.deleteById(id);
    }

    public List<AbsenceRecord> getAbsences(String studentId, String classe, String statut) {
        List<AbsenceRecord> all = (studentId != null && !studentId.isBlank())
                ? absenceRepo.findByStudentId(studentId)
                : (classe != null && !classe.isBlank() ? absenceRepo.findByClasse(classe) : absenceRepo.findAll());

        if (statut != null && !statut.isBlank()) {
            all = all.stream().filter(a -> statut.equalsIgnoreCase(a.getStatut())).toList();
        }
        return all.stream()
                .sorted(Comparator.comparing(AbsenceRecord::getDate, Comparator.nullsLast(Comparator.reverseOrder())))
                .toList();
    }

    public AbsenceRecord createAbsence(AbsenceRecord absence) {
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
        AbsenceRecord existing = absenceRepo.findById(id)
                .orElseThrow(() -> new IllegalArgumentException("Absence introuvable : " + id));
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
        if (!absenceRepo.existsById(id)) {
            throw new IllegalArgumentException("Absence introuvable : " + id);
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
}
