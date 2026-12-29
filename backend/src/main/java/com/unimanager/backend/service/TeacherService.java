package com.unimanager.backend.service;

import com.unimanager.backend.model.*;
import com.unimanager.backend.repository.TeacherMongoRepository;
import org.springframework.stereotype.Service;

import java.time.Instant;
import java.util.*;
import java.util.stream.Collectors;

@Service
public class TeacherService {

    private final TeacherMongoRepository repository;

    public TeacherService(TeacherMongoRepository repository) {
        this.repository = repository;
    }

    // --- Lecture & Filtrage ---

    public List<Teacher> getAllTeachers(
            String query,
            TeacherStatus status,
            TeacherContractType contractType,
            String departement,
            boolean includeArchived,
            String sortBy
    ) {
        List<Teacher> list = repository.findAll().stream()
                .filter(t -> includeArchived || !t.isArchived())
                .collect(Collectors.toList());

        if (query != null && !query.trim().isEmpty()) {
            String q = query.trim().toLowerCase();
            list = list.stream().filter(t -> {
                boolean matchSpec = t.getSpecialites().stream().anyMatch(s -> s.toLowerCase().contains(q));
                boolean matchCourse = t.getAssignments().stream().anyMatch(a ->
                        safeLower(a.getSubjectName()).contains(q)
                                || safeLower(a.getSubjectCode()).contains(q)
                                || safeLower(a.getClassName()).contains(q));
                return safeLower(t.getNom()).contains(q)
                        || safeLower(t.getPrenom()).contains(q)
                        || safeLower(t.getMatricule()).contains(q)
                        || safeLower(t.getEmail()).contains(q)
                        || safeLower(t.getDepartement()).contains(q)
                        || matchSpec
                        || matchCourse;
            }).collect(Collectors.toList());
        }

        if (status != null) {
            list = list.stream().filter(t -> t.getStatut() == status).collect(Collectors.toList());
        }
        if (contractType != null) {
            list = list.stream().filter(t -> t.getContractType() == contractType).collect(Collectors.toList());
        }
        if (departement != null && !departement.isBlank() && !"Tous".equalsIgnoreCase(departement)) {
            list = list.stream().filter(t -> departement.equalsIgnoreCase(t.getDepartement())).collect(Collectors.toList());
        }

        switch (sortBy != null ? sortBy : "name_asc") {
            case "name_desc" -> list.sort(Comparator.comparing(Teacher::getNom, String.CASE_INSENSITIVE_ORDER).reversed());
            case "workload_desc" -> list.sort(Comparator.comparingDouble(this::workloadRatio).reversed());
            case "workload_asc" -> list.sort(Comparator.comparingDouble(this::workloadRatio));
            case "matricule" -> list.sort(Comparator.comparing(Teacher::getMatricule, String.CASE_INSENSITIVE_ORDER));
            default -> list.sort(Comparator.comparing(Teacher::getNom, String.CASE_INSENSITIVE_ORDER));
        }

        return list;
    }

    public Teacher getTeacherById(String id) {
        return repository.findById(id)
                .orElseThrow(() -> new IllegalArgumentException("Enseignant introuvable avec l'ID : " + id));
    }

    // --- Création & Mise à jour ---

    public Teacher createTeacher(Teacher teacher) {
        validateBusinessRules(teacher, null);

        String matricule = (teacher.getMatricule() == null || teacher.getMatricule().isBlank())
                ? generateNextMatricule(teacher.getDepartement(), teacher.getContractType())
                : teacher.getMatricule().trim().toUpperCase();

        if (repository.existsByMatriculeIgnoreCase(matricule)) {
            throw new IllegalArgumentException("Le matricule " + matricule + " est déjà attribué.");
        }

        if (teacher.getId() == null || teacher.getId().isBlank()) {
            teacher.setId("tch_" + System.currentTimeMillis());
        }
        teacher.setMatricule(matricule);
        if (teacher.getMaxWeeklyHours() <= 0 && teacher.getGrade() != null) {
            teacher.setMaxWeeklyHours(teacher.getGrade().getDefaultMaxWeeklyHours());
        }
        if (teacher.getDateCreation() == null) {
            teacher.setDateCreation(Instant.now());
        }
        return repository.save(teacher);
    }

    public Teacher updateTeacher(String id, Teacher updated) {
        Teacher existing = getTeacherById(id);
        validateBusinessRules(updated, id);

        updated.setId(existing.getId());
        updated.setDateCreation(existing.getDateCreation());

        List<String> history = new ArrayList<>(
                updated.getMatriculeHistory() != null && !updated.getMatriculeHistory().isEmpty()
                        ? updated.getMatriculeHistory()
                        : existing.getMatriculeHistory()
        );

        boolean identityChanged = !Objects.equals(existing.getDepartement(), updated.getDepartement())
                || existing.getContractType() != updated.getContractType();

        if (identityChanged) {
            if (!history.contains(existing.getMatricule())) {
                history.add(existing.getMatricule());
            }
            String newMatricule = (updated.getMatricule() != null
                    && !updated.getMatricule().isBlank()
                    && !updated.getMatricule().equalsIgnoreCase(existing.getMatricule())
                    && !repository.existsByMatriculeIgnoreCaseAndIdNot(updated.getMatricule(), id))
                    ? updated.getMatricule().trim().toUpperCase()
                    : generateNextMatricule(updated.getDepartement(), updated.getContractType());
            updated.setMatricule(newMatricule);
        } else {
            updated.setMatricule(existing.getMatricule());
        }
        updated.setMatriculeHistory(history);

        if (updated.getStatut() == TeacherStatus.actif) {
            updated.setStatusReason(null);
        }
        return repository.save(updated);
    }

    public Teacher updateStatus(String id, TeacherStatus newStatus, String reason) {
        Teacher teacher = getTeacherById(id);
        if (newStatus != TeacherStatus.actif && (reason == null || reason.isBlank())) {
            throw new IllegalArgumentException(
                    "Un motif est obligatoire pour passer au statut \"" + newStatus.name() + "\".");
        }
        if (newStatus == TeacherStatus.actif
                && repository.existsByEmailIgnoreCaseAndStatutNotAndIdNot(
                teacher.getEmail(), TeacherStatus.inactif, id)) {
            throw new IllegalArgumentException(
                    "Impossible de réactiver : cet email est déjà utilisé par un compte actif.");
        }
        teacher.setStatut(newStatus);
        teacher.setStatusReason(newStatus == TeacherStatus.actif ? null : reason.trim());
        return repository.save(teacher);
    }

    public Teacher toggleArchive(String id, boolean archived) {
        Teacher teacher = getTeacherById(id);
        teacher.setArchived(archived);
        return repository.save(teacher);
    }

    public void deleteTeacher(String id) {
        if (!repository.existsById(id)) {
            throw new IllegalArgumentException("Enseignant introuvable avec l'ID : " + id);
        }
        repository.deleteById(id);
    }

    // --- Affectations de cours ---

    public Teacher addAssignment(String teacherId, TeacherCourseAssignment assignment) {
        Teacher teacher = getTeacherById(teacherId);
        if (assignment.getId() == null || assignment.getId().isBlank()) {
            assignment.setId("asg_" + System.currentTimeMillis());
        }
        List<TeacherCourseAssignment> list = new ArrayList<>(teacher.getAssignments());
        list.add(assignment);
        teacher.setAssignments(list);
        return repository.save(teacher);
    }

    public Teacher removeAssignment(String teacherId, String assignmentId) {
        Teacher teacher = getTeacherById(teacherId);
        List<TeacherCourseAssignment> list = teacher.getAssignments().stream()
                .filter(a -> !Objects.equals(a.getId(), assignmentId))
                .collect(Collectors.toList());
        teacher.setAssignments(list);
        return repository.save(teacher);
    }

    // --- Disponibilités ---

    public Teacher setAvailability(String teacherId, String day, String timeSlot, AvailabilityState state) {
        Teacher teacher = getTeacherById(teacherId);
        Map<String, AvailabilityState> map = new HashMap<>(teacher.getAvailabilities());
        map.put(day + "_" + timeSlot, state);
        teacher.setAvailabilities(map);
        return repository.save(teacher);
    }

    // --- Documents ---

    public Teacher addDocument(String teacherId, TeacherDocument doc) {
        Teacher teacher = getTeacherById(teacherId);
        if (doc.getId() == null || doc.getId().isBlank()) {
            doc.setId("tdoc_" + System.currentTimeMillis());
        }
        if (doc.getUploadDate() == null) {
            doc.setUploadDate(Instant.now());
        }
        List<TeacherDocument> docs = new ArrayList<>(teacher.getDocuments());
        docs.add(doc);
        teacher.setDocuments(docs);
        return repository.save(teacher);
    }

    public Teacher deleteDocument(String teacherId, String docId) {
        Teacher teacher = getTeacherById(teacherId);
        List<TeacherDocument> docs = teacher.getDocuments().stream()
                .filter(d -> !Objects.equals(d.getId(), docId))
                .collect(Collectors.toList());
        teacher.setDocuments(docs);
        return repository.save(teacher);
    }

    // --- Statistiques & Radar des Conflits ---

    public Map<String, Object> getStats() {
        List<Teacher> active = repository.findByArchivedFalse();
        double totalAssigned = active.stream().mapToDouble(Teacher::computeAssignedWeeklyHours).sum();
        double totalCapacity = active.stream()
                .filter(t -> t.getStatut() == TeacherStatus.actif)
                .mapToDouble(Teacher::getMaxWeeklyHours)
                .sum();
        double totalOvertime = active.stream()
                .mapToDouble(t -> Math.max(0.0, t.computeAssignedWeeklyHours() - t.getMaxWeeklyHours()))
                .sum();
        long overloaded = active.stream()
                .filter(t -> t.computeAssignedWeeklyHours() > t.getMaxWeeklyHours())
                .count();

        Map<String, Object> stats = new LinkedHashMap<>();
        stats.put("total", active.size());
        stats.put("actifs", active.stream().filter(t -> t.getStatut() == TeacherStatus.actif).count());
        stats.put("enConge", active.stream().filter(t -> t.getStatut() == TeacherStatus.en_conge).count());
        stats.put("inactifs", active.stream().filter(t -> t.getStatut() == TeacherStatus.inactif).count());
        stats.put("surcharges", overloaded);
        stats.put("totalAssignedHours", totalAssigned);
        stats.put("totalCapacityHours", totalCapacity);
        stats.put("totalOvertimeHours", totalOvertime);
        stats.put("occupancyRate", totalCapacity > 0 ? totalAssigned / totalCapacity : 0.0);
        stats.put("conflictsCount", detectAllConflicts().size());
        return stats;
    }

    public List<Map<String, Object>> detectAllConflicts() {
        List<Teacher> active = repository.findByArchivedFalse();
        List<Map<String, Object>> conflicts = new ArrayList<>();

        // 1. Conflits internes par enseignant
        for (Teacher t : active) {
            String teacherName = (t.getPrenom() + " " + t.getNom()).trim();

            Map<String, List<TeacherCourseAssignment>> bySlot = new HashMap<>();
            for (TeacherCourseAssignment a : t.getAssignments()) {
                bySlot.computeIfAbsent(a.getSlotKey(), k -> new ArrayList<>()).add(a);
                if (t.getAvailabilityFor(a.getDay(), a.getTimeSlot()) == AvailabilityState.indisponible) {
                    Map<String, Object> c = new LinkedHashMap<>();
                    c.put("type", "indisponibilite");
                    c.put("severity", "avertissement");
                    c.put("teacherId", t.getId());
                    c.put("teacherName", teacherName);
                    c.put("day", a.getDay());
                    c.put("timeSlot", a.getTimeSlot());
                    c.put("room", a.getRoom());
                    c.put("message", a.getSubjectName() + " (" + a.getClassName()
                            + ") programmé sur un créneau indisponible (" + a.getDay() + " " + a.getTimeSlot() + ").");
                    conflicts.add(c);
                }
            }

            bySlot.values().stream().filter(list -> list.size() > 1).forEach(list -> {
                TeacherCourseAssignment first = list.get(0);
                String names = list.stream()
                        .map(e -> e.getSubjectCode() + " (" + e.getClassName() + ")")
                        .collect(Collectors.joining(" & "));
                Map<String, Object> c = new LinkedHashMap<>();
                c.put("type", "chevauchementHoraire");
                c.put("severity", "critique");
                c.put("teacherId", t.getId());
                c.put("teacherName", teacherName);
                c.put("day", first.getDay());
                c.put("timeSlot", first.getTimeSlot());
                c.put("message", list.size() + " cours simultanés le " + first.getDay()
                        + " (" + first.getTimeSlot() + ") : " + names);
                conflicts.add(c);
            });

            double assigned = t.computeAssignedWeeklyHours();
            if (assigned > t.getMaxWeeklyHours()) {
                double over = assigned - t.getMaxWeeklyHours();
                Map<String, Object> c = new LinkedHashMap<>();
                c.put("type", "surchargeHoraire");
                c.put("severity", "critique");
                c.put("teacherId", t.getId());
                c.put("teacherName", teacherName);
                c.put("message", String.format(Locale.US,
                        "Charge dépassée : %.1fh / %.1fh (+%.1fh sup.).",
                        assigned, t.getMaxWeeklyHours(), over));
                conflicts.add(c);
            }
        }

        // 2. Conflits de salle inter-enseignants
        record RoomEntry(Teacher teacher, TeacherCourseAssignment course) {}
        Map<String, List<RoomEntry>> roomSlots = new HashMap<>();
        for (Teacher t : active) {
            for (TeacherCourseAssignment a : t.getAssignments()) {
                if (a.getRoom() == null || a.getRoom().isBlank()) continue;
                String key = a.getDay() + "_" + a.getTimeSlot() + "_" + a.getRoom().trim().toLowerCase();
                roomSlots.computeIfAbsent(key, k -> new ArrayList<>()).add(new RoomEntry(t, a));
            }
        }

        for (List<RoomEntry> entries : roomSlots.values()) {
            if (entries.size() > 1) {
                RoomEntry first = entries.get(0);
                for (int i = 1; i < entries.size(); i++) {
                    RoomEntry other = entries.get(i);
                    if (!Objects.equals(first.teacher().getId(), other.teacher().getId())) {
                        String n1 = (first.teacher().getPrenom() + " " + first.teacher().getNom()).trim();
                        String n2 = (other.teacher().getPrenom() + " " + other.teacher().getNom()).trim();
                        Map<String, Object> c = new LinkedHashMap<>();
                        c.put("type", "conflitSalle");
                        c.put("severity", "critique");
                        c.put("teacherId", first.teacher().getId());
                        c.put("teacherName", n1);
                        c.put("secondaryTeacherName", n2);
                        c.put("day", first.course().getDay());
                        c.put("timeSlot", first.course().getTimeSlot());
                        c.put("room", first.course().getRoom());
                        c.put("message", "Salle " + first.course().getRoom()
                                + " réservée simultanément (" + first.course().getDay() + " " + first.course().getTimeSlot()
                                + ") par " + n1 + " (" + first.course().getClassName() + ") et "
                                + n2 + " (" + other.course().getClassName() + ").");
                        conflicts.add(c);
                    }
                }
            }
        }

        return conflicts;
    }

    // --- Recommandation Intelligente ---

    public List<Map<String, Object>> recommendTeachers(
            String departement,
            String keyword,
            String day,
            String timeSlot,
            double weeklyHours,
            String room
    ) {
        String q = keyword != null ? keyword.trim().toLowerCase() : "";
        boolean roomClash = room != null && !room.isBlank() && hasRoomConflict(day, timeSlot, room);

        List<Teacher> candidates = repository.findByArchivedFalse().stream()
                .filter(t -> t.getStatut() == TeacherStatus.actif)
                .collect(Collectors.toList());

        List<Map<String, Object>> results = new ArrayList<>();
        for (Teacher t : candidates) {
            int score = 0;
            boolean hardConflict = false;
            List<String> reasons = new ArrayList<>();
            List<String> warnings = new ArrayList<>();

            boolean deptMatch = departement != null && departement.equalsIgnoreCase(t.getDepartement());
            boolean specMatch = !q.isEmpty() && t.getSpecialites().stream().anyMatch(s -> s.toLowerCase().contains(q));
            boolean courseMatch = !q.isEmpty() && t.getAssignments().stream()
                    .anyMatch(a -> safeLower(a.getSubjectName()).contains(q));

            if (deptMatch && (specMatch || courseMatch)) {
                score += 35;
                reasons.add("Spécialité & département exacts");
            } else if (specMatch || courseMatch) {
                score += 28;
                reasons.add("Compétence correspondante");
            } else if (deptMatch) {
                score += 22;
                reasons.add("Même département");
            } else {
                warnings.add("Hors département cible");
            }

            AvailabilityState avail = t.getAvailabilityFor(day, timeSlot);
            if (avail == AvailabilityState.prefere) {
                score += 25;
                reasons.add("Créneau préféré");
            } else if (avail == AvailabilityState.disponible) {
                score += 18;
                reasons.add("Créneau disponible");
            } else {
                score -= 25;
                hardConflict = true;
                warnings.add("Marqué indisponible");
            }

            Optional<TeacherCourseAssignment> overlap = t.getAssignments().stream()
                    .filter(a -> day.equals(a.getDay()) && timeSlot.equals(a.getTimeSlot()))
                    .findFirst();
            if (overlap.isEmpty()) {
                score += 20;
                reasons.add("Aucun conflit horaire");
            } else {
                score -= 35;
                hardConflict = true;
                warnings.add("Déjà en cours (" + overlap.get().getClassName() + ")");
            }

            double assigned = t.computeAssignedWeeklyHours();
            double projected = assigned + weeklyHours;
            double remaining = Math.max(0.0, t.getMaxWeeklyHours() - assigned);
            if (projected <= t.getMaxWeeklyHours()) {
                double freeAfter = t.getMaxWeeklyHours() - projected;
                double ratioBoost = t.getMaxWeeklyHours() > 0 ? Math.min(1.0, remaining / t.getMaxWeeklyHours()) : 0.0;
                score += (int) Math.round(12 + (ratioBoost * 8));
                reasons.add(String.format(Locale.US, "+%.1fh de marge restante", freeAfter));
            } else {
                double over = projected - t.getMaxWeeklyHours();
                warnings.add(String.format(Locale.US, "Surcharge (+%.1fh sup.)", over));
                score -= 10;
            }

            if (roomClash) {
                warnings.add("Salle " + room + " déjà occupée");
            }

            Map<String, Object> item = new LinkedHashMap<>();
            item.put("teacher", t);
            item.put("score", Math.max(0, Math.min(100, score)));
            item.put("hasHardConflict", hardConflict);
            item.put("reasons", reasons);
            item.put("warnings", warnings);
            results.add(item);
        }

        results.sort((a, b) -> {
            boolean ca = Boolean.TRUE.equals(a.get("hasHardConflict"));
            boolean cb = Boolean.TRUE.equals(b.get("hasHardConflict"));
            if (ca != cb) return ca ? 1 : -1;
            return Integer.compare((Integer) b.get("score"), (Integer) a.get("score"));
        });
        return results;
    }

    // --- Helpers & Validations ---

    private void validateBusinessRules(Teacher teacher, String excludeId) {
        if (teacher.getMaxWeeklyHours() <= 0) {
            throw new IllegalArgumentException("La charge horaire maximale doit être supérieure à 0 heure.");
        }
        if (teacher.getStatut() != TeacherStatus.actif
                && (teacher.getStatusReason() == null || teacher.getStatusReason().isBlank())) {
            throw new IllegalArgumentException(
                    "Un motif est obligatoire pour le statut \"" + teacher.getStatut().name() + "\".");
        }
        if (teacher.getStatut() != TeacherStatus.inactif) {
            boolean exists = (excludeId == null)
                    ? repository.existsByEmailIgnoreCaseAndStatutNot(teacher.getEmail(), TeacherStatus.inactif)
                    : repository.existsByEmailIgnoreCaseAndStatutNotAndIdNot(teacher.getEmail(), TeacherStatus.inactif, excludeId);
            if (exists) {
                throw new IllegalArgumentException(
                        "L'adresse email " + teacher.getEmail() + " est déjà associée à un enseignant actif.");
            }
        }
    }

    private String generateNextMatricule(String departement, TeacherContractType contractType) {
        String deptCode = resolveDepartementCode(departement);
        String typeCode = contractType != null ? contractType.getShortCode() : "PERM";
        long seq = repository.count() + 1;
        String candidate;
        do {
            candidate = String.format("ENS_%s_%s_%04d", deptCode, typeCode, seq);
            seq++;
        } while (repository.existsByMatriculeIgnoreCase(candidate));
        return candidate;
    }

    private String resolveDepartementCode(String dept) {
        String lower = safeLower(dept);
        if (lower.contains("génie logiciel") || lower.contains("genie logiciel")) return "GL";
        if (lower.contains("intelligence artificielle") || lower.contains("data")) return "IAD";
        if (lower.contains("systèmes") || lower.contains("systemes") || lower.contains("réseaux")) return "SRI";
        if (lower.contains("cybersécurité") || lower.contains("cybersecurite")) return "CYB";
        if (lower.contains("management")) return "MSI";
        String cleaned = dept != null ? dept.replaceAll("[^A-Za-z0-9]", "").toUpperCase() : "GEN";
        return cleaned.length() >= 3 ? cleaned.substring(0, 3) : cleaned;
    }

    private boolean hasRoomConflict(String day, String timeSlot, String room) {
        String cleanRoom = room.trim().toLowerCase();
        return repository.findByArchivedFalse().stream()
                .flatMap(t -> t.getAssignments().stream())
                .anyMatch(a -> day.equals(a.getDay())
                        && timeSlot.equals(a.getTimeSlot())
                        && a.getRoom() != null
                        && a.getRoom().trim().toLowerCase().equals(cleanRoom));
    }

    private double workloadRatio(Teacher t) {
        return t.getMaxWeeklyHours() > 0 ? t.computeAssignedWeeklyHours() / t.getMaxWeeklyHours() : 0.0;
    }

    private String safeLower(String s) {
        return s != null ? s.toLowerCase() : "";
    }
}
