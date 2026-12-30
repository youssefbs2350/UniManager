package com.unimanager.backend.service;

import com.unimanager.backend.model.*;
import com.unimanager.backend.repository.*;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;

import java.time.DayOfWeek;
import java.time.Instant;
import java.time.LocalDate;
import java.time.LocalTime;
import java.time.format.DateTimeParseException;
import java.util.*;

@Service
public class ScheduleSessionService {

    private final ScheduleSessionMongoRepository sessionRepository;
    private final SubjectMongoRepository subjectRepository;
    private final RoomMongoRepository roomRepository;
    private final CourseMongoRepository courseRepository;
    private final StudentMongoRepository studentRepository;
    private final TeacherMongoRepository teacherRepository;

    public ScheduleSessionService(
            ScheduleSessionMongoRepository sessionRepository,
            SubjectMongoRepository subjectRepository,
            RoomMongoRepository roomRepository,
            CourseMongoRepository courseRepository,
            StudentMongoRepository studentRepository
    ) {
        this(sessionRepository, subjectRepository, roomRepository, courseRepository, studentRepository, null);
    }

    @Autowired
    public ScheduleSessionService(
            ScheduleSessionMongoRepository sessionRepository,
            SubjectMongoRepository subjectRepository,
            RoomMongoRepository roomRepository,
            CourseMongoRepository courseRepository,
            StudentMongoRepository studentRepository,
            TeacherMongoRepository teacherRepository
    ) {
        this.sessionRepository = sessionRepository;
        this.subjectRepository = subjectRepository;
        this.roomRepository = roomRepository;
        this.courseRepository = courseRepository;
        this.studentRepository = studentRepository;
        this.teacherRepository = teacherRepository;
    }

    public List<ScheduleSession> getSessions(
            LocalDate date,
            LocalDate startDate,
            LocalDate endDate,
            String classe,
            String groupe,
            String enseignant,
            String salleId,
            String studentId
    ) {
        List<ScheduleSession> sessions;
        if (date != null) {
            sessions = sessionRepository.findByDate(date);
        } else if (startDate != null && endDate != null) {
            sessions = sessionRepository.findByDateBetween(startDate, endDate);
        } else {
            sessions = sessionRepository.findAll();
        }

        // Consultation du planning par étudiant (lien avec Module 1)
        String resolvedClasse = classe;
        if (studentId != null && !studentId.isBlank()) {
            Student student = studentRepository.findById(studentId)
                    .orElseThrow(() -> new IllegalArgumentException("Étudiant introuvable : " + studentId));
            resolvedClasse = student.getClasse();
        }

        if (resolvedClasse != null && !resolvedClasse.isBlank() && !"Toutes".equalsIgnoreCase(resolvedClasse)) {
            String targetClasse = resolvedClasse.trim();
            sessions = sessions.stream()
                    .filter(s -> targetClasse.equalsIgnoreCase(s.getClasse()))
                    .toList();
        }

        if (groupe != null && !groupe.isBlank() && !"Tous".equalsIgnoreCase(groupe)) {
            String targetGroupe = groupe.trim();
            sessions = sessions.stream()
                    .filter(s -> "Classe entière".equalsIgnoreCase(s.getGroupe())
                            || targetGroupe.equalsIgnoreCase(s.getGroupe()))
                    .toList();
        }

        if (enseignant != null && !enseignant.isBlank() && !"Tous".equalsIgnoreCase(enseignant)) {
            String targetTeacher = normalizePersonName(enseignant);
            sessions = sessions.stream()
                    .filter(s -> s.getEnseignantNom() != null
                            && normalizePersonName(s.getEnseignantNom()).equals(targetTeacher))
                    .toList();
        }

        if (salleId != null && !salleId.isBlank() && !"Toutes".equalsIgnoreCase(salleId)) {
            sessions = sessions.stream()
                    .filter(s -> salleId.equals(s.getSalleId()))
                    .toList();
        }

        return sessions.stream()
                .sorted(Comparator.comparing(ScheduleSession::getDate)
                        .thenComparing(ScheduleSession::getHeureDebut))
                .toList();
    }

    public ScheduleSession getById(String id) {
        return sessionRepository.findById(id)
                .orElseThrow(() -> new IllegalArgumentException("Séance introuvable avec l'id : " + id));
    }

    public ScheduleSession createSession(ScheduleSession session) {
        hydrateAndValidate(session, null);
        if (session.getId() == null || session.getId().isBlank()) {
            session.setId("ses_" + UUID.randomUUID().toString().substring(0, 8));
        }
        if (session.getStatut() == null) {
            session.setStatut(SessionStatus.planifiee);
        }
        if (session.getDateCreation() == null) {
            session.setDateCreation(Instant.now());
        }
        return sessionRepository.save(session);
    }

    public ScheduleSession updateSession(String id, ScheduleSession updated) {
        ScheduleSession existing = getById(id);
        hydrateAndValidate(updated, id);

        existing.setCoursId(updated.getCoursId());
        existing.setMatiereId(updated.getMatiereId());
        existing.setMatiereCode(updated.getMatiereCode());
        existing.setMatiereLibelle(updated.getMatiereLibelle());
        existing.setClasse(updated.getClasse().trim());
        existing.setGroupe(updated.getGroupe() != null && !updated.getGroupe().isBlank() ? updated.getGroupe().trim() : "Classe entière");
        existing.setEnseignantId(updated.getEnseignantId());
        existing.setEnseignantNom(updated.getEnseignantNom().trim());
        existing.setSalleId(updated.getSalleId());
        existing.setSalleNom(updated.getSalleNom());
        existing.setDate(updated.getDate());
        existing.setHeureDebut(updated.getHeureDebut().trim());
        existing.setHeureFin(updated.getHeureFin().trim());
        existing.setTypeSeance(updated.getTypeSeance() != null ? updated.getTypeSeance() : SessionType.CM);
        existing.setStatut(updated.getStatut() != null ? updated.getStatut() : SessionStatus.planifiee);
        existing.setNotes(updated.getNotes() != null ? updated.getNotes() : "");

        return sessionRepository.save(existing);
    }

    public void deleteSession(String id) {
        if (!sessionRepository.existsById(id)) {
            throw new IllegalArgumentException("Séance introuvable avec l'id : " + id);
        }
        sessionRepository.deleteById(id);
    }

    public Map<String, Object> checkConflicts(ScheduleSession candidate, String excludeId) {
        validateTimeOrder(candidate.getHeureDebut(), candidate.getHeureFin());
        LocalTime start = parseTime(candidate.getHeureDebut(), "heure de début");
        LocalTime end = parseTime(candidate.getHeureFin(), "heure de fin");

        List<ScheduleSession> sameDay = sessionRepository.findByDate(candidate.getDate()).stream()
                .filter(s -> excludeId == null || !excludeId.equals(s.getId()))
                .filter(s -> s.getStatut() != SessionStatus.annulee)
                .toList();

        List<Map<String, Object>> roomConflicts = new ArrayList<>();
        List<Map<String, Object>> teacherConflicts = new ArrayList<>();
        List<Map<String, Object>> classConflicts = new ArrayList<>();
        List<String> messages = new ArrayList<>();

        for (ScheduleSession other : sameDay) {
            LocalTime oStart = parseTime(other.getHeureDebut(), "heure de début");
            LocalTime oEnd = parseTime(other.getHeureFin(), "heure de fin");
            if (!timesOverlap(start, end, oStart, oEnd)) {
                continue;
            }

            if (candidate.getSalleId() != null && candidate.getSalleId().equals(other.getSalleId())) {
                String msg = String.format(
                        "Conflit de salle : %s est déjà occupée de %s à %s (%s - %s).",
                        other.getSalleNom() != null ? other.getSalleNom() : other.getSalleId(),
                        other.getHeureDebut(), other.getHeureFin(),
                        other.getMatiereLibelle() != null ? other.getMatiereLibelle() : other.getMatiereId(),
                        other.getClasse()
                );
                messages.add(msg);
                roomConflicts.add(toConflictEntry("SALLE", msg, other));
            }

            if (candidate.getEnseignantNom() != null
                    && other.getEnseignantNom() != null
                    && candidate.getEnseignantNom().trim().equalsIgnoreCase(other.getEnseignantNom().trim())) {
                String msg = String.format(
                        "Conflit d'enseignant : %s assure déjà %s (%s) de %s à %s.",
                        other.getEnseignantNom(),
                        other.getMatiereLibelle() != null ? other.getMatiereLibelle() : other.getMatiereId(),
                        other.getClasse(),
                        other.getHeureDebut(), other.getHeureFin()
                );
                messages.add(msg);
                teacherConflicts.add(toConflictEntry("ENSEIGNANT", msg, other));
            }

            if (candidate.getClasse() != null
                    && other.getClasse() != null
                    && candidate.getClasse().trim().equalsIgnoreCase(other.getClasse().trim())
                    && groupsOverlap(candidate.getGroupe(), other.getGroupe())) {
                String msg = String.format(
                        "Conflit de classe : %s (%s) a déjà %s de %s à %s en salle %s.",
                        other.getClasse(),
                        other.getGroupe(),
                        other.getMatiereLibelle() != null ? other.getMatiereLibelle() : other.getMatiereId(),
                        other.getHeureDebut(), other.getHeureFin(),
                        other.getSalleNom() != null ? other.getSalleNom() : other.getSalleId()
                );
                messages.add(msg);
                classConflicts.add(toConflictEntry("CLASSE", msg, other));
            }
        }

        // Vérification croisée avec le module Enseignants (statut & disponibilités hebdomadaires)
        Teacher linkedTeacher = resolveTeacher(candidate);
        if (linkedTeacher != null) {
            if (candidate.getEnseignantId() == null || candidate.getEnseignantId().isBlank()) {
                candidate.setEnseignantId(linkedTeacher.getId());
            }
            if (linkedTeacher.getStatut() != TeacherStatus.actif) {
                String msg = String.format(
                        "Enseignant indisponible (%s) : %s %s a le statut '%s'.",
                        linkedTeacher.getMatricule(),
                        linkedTeacher.getPrenom(),
                        linkedTeacher.getNom(),
                        linkedTeacher.getStatut().name()
                );
                messages.add(msg);
                teacherConflicts.add(Map.of(
                        "type", "ENSEIGNANT_STATUT",
                        "message", msg,
                        "teacherId", linkedTeacher.getId()
                ));
            } else if (candidate.getDate() != null && hasTeacherSlotUnavailability(linkedTeacher, candidate.getDate(), start, end)) {
                String msg = String.format(
                        "Indisponibilité déclarée (Module Enseignants) : %s %s est marqué(e) indisponible sur le créneau %s - %s.",
                        linkedTeacher.getPrenom(),
                        linkedTeacher.getNom(),
                        candidate.getHeureDebut(),
                        candidate.getHeureFin()
                );
                messages.add(msg);
                teacherConflicts.add(Map.of(
                        "type", "ENSEIGNANT_DISPONIBILITE",
                        "message", msg,
                        "teacherId", linkedTeacher.getId()
                ));
            }
        }

        boolean hasConflict = !messages.isEmpty();
        return Map.of(
                "hasConflict", hasConflict,
                "roomConflicts", roomConflicts,
                "teacherConflicts", teacherConflicts,
                "classConflicts", classConflicts,
                "messages", messages
        );
    }

    public List<Map<String, Object>> getAllExistingConflicts() {
        List<ScheduleSession> active = sessionRepository.findAll().stream()
                .filter(s -> s.getStatut() != SessionStatus.annulee)
                .sorted(Comparator.comparing(ScheduleSession::getDate).thenComparing(ScheduleSession::getHeureDebut))
                .toList();

        List<Map<String, Object>> conflicts = new ArrayList<>();
        for (int i = 0; i < active.size(); i++) {
            ScheduleSession a = active.get(i);
            LocalTime aStart = parseTime(a.getHeureDebut(), "heureDebut");
            LocalTime aEnd = parseTime(a.getHeureFin(), "heureFin");

            for (int j = i + 1; j < active.size(); j++) {
                ScheduleSession b = active.get(j);
                if (!a.getDate().equals(b.getDate())) continue;

                LocalTime bStart = parseTime(b.getHeureDebut(), "heureDebut");
                LocalTime bEnd = parseTime(b.getHeureFin(), "heureFin");
                if (!timesOverlap(aStart, aEnd, bStart, bEnd)) continue;

                if (Objects.equals(a.getSalleId(), b.getSalleId())) {
                    conflicts.add(Map.of(
                            "type", "SALLE",
                            "date", a.getDate().toString(),
                            "resource", a.getSalleNom() != null ? a.getSalleNom() : a.getSalleId(),
                            "message", "Double occupation de la salle " + (a.getSalleNom() != null ? a.getSalleNom() : a.getSalleId()),
                            "sessionA", a,
                            "sessionB", b
                    ));
                }
                if (a.getEnseignantNom() != null && b.getEnseignantNom() != null
                        && a.getEnseignantNom().trim().equalsIgnoreCase(b.getEnseignantNom().trim())) {
                    conflicts.add(Map.of(
                            "type", "ENSEIGNANT",
                            "date", a.getDate().toString(),
                            "resource", a.getEnseignantNom(),
                            "message", "Chevauchement enseignant pour " + a.getEnseignantNom(),
                            "sessionA", a,
                            "sessionB", b
                    ));
                }
                if (a.getClasse() != null && b.getClasse() != null
                        && a.getClasse().trim().equalsIgnoreCase(b.getClasse().trim())
                        && groupsOverlap(a.getGroupe(), b.getGroupe())) {
                    conflicts.add(Map.of(
                            "type", "CLASSE",
                            "date", a.getDate().toString(),
                            "resource", a.getClasse() + " (" + a.getGroupe() + ")",
                            "message", "Chevauchement de cours pour la classe " + a.getClasse(),
                            "sessionA", a,
                            "sessionB", b
                    ));
                }
            }
        }
        return conflicts;
    }

    /**
     * Fonctionnalité avancée facultative (CDC) : Génération assistée de planning à partir des disponibilités.
     */
    @SuppressWarnings("unchecked")
    public Map<String, Object> generateAssistedSchedule(Map<String, Object> request) {
        LocalDate startDate = request.get("startDate") != null
                ? LocalDate.parse(request.get("startDate").toString())
                : LocalDate.now().with(DayOfWeek.MONDAY);
        LocalDate endDate = request.get("endDate") != null
                ? LocalDate.parse(request.get("endDate").toString())
                : startDate.plusDays(4);
        boolean dryRun = request.get("dryRun") == null || Boolean.parseBoolean(request.get("dryRun").toString());

        List<String> courseIds = request.get("courseIds") instanceof List<?> list
                ? list.stream().map(Object::toString).toList()
                : List.of();

        List<Course> targetCourses = courseIds.isEmpty()
                ? courseRepository.findAll().stream().filter(c -> !c.isArchived() && c.getStatut() != CourseStatus.annule).toList()
                : courseRepository.findAllById(courseIds);

        List<Room> availableRooms = roomRepository.findAll().stream()
                .filter(r -> !r.isArchived() && r.isDisponible())
                .sorted(Comparator.comparingInt(Room::getCapacite))
                .toList();

        if (availableRooms.isEmpty()) {
            throw new IllegalArgumentException("Aucune salle disponible pour la génération assistée.");
        }

        List<String[]> standardSlots = List.of(
                new String[]{"08:30", "10:30"},
                new String[]{"10:45", "12:45"},
                new String[]{"14:00", "16:00"},
                new String[]{"16:15", "18:15"}
        );

        // Indisponibilités optionnelles passées par le client : [{ "enseignantNom": "...", "date": "2026-...", "heureDebut": "08:30" }]
        List<Map<String, Object>> unavailabilities = request.get("unavailabilities") instanceof List<?> uList
                ? (List<Map<String, Object>>) uList
                : List.of();

        List<ScheduleSession> existingAndProposed = new ArrayList<>(
                sessionRepository.findByDateBetween(startDate, endDate).stream()
                        .filter(s -> s.getStatut() != SessionStatus.annulee)
                        .toList()
        );

        List<ScheduleSession> proposed = new ArrayList<>();
        List<String> unplacedCourses = new ArrayList<>();

        for (Course course : targetCourses) {
            boolean placed = false;
            LocalDate cursor = startDate;
            while (!cursor.isAfter(endDate) && !placed) {
                if (cursor.getDayOfWeek() == DayOfWeek.SUNDAY) {
                    cursor = cursor.plusDays(1);
                    continue;
                }
                for (String[] slot : standardSlots) {
                    if (isTeacherUnavailable(course.getEnseignantNom(), cursor, slot[0], slot[1], unavailabilities)) {
                        continue;
                    }
                    for (Room room : availableRooms) {
                        ScheduleSession candidate = new ScheduleSession();
                        candidate.setId("gen_" + UUID.randomUUID().toString().substring(0, 8));
                        candidate.setCoursId(course.getId());
                        candidate.setMatiereId(course.getMatiereId());
                        candidate.setMatiereCode(course.getMatiereCode());
                        candidate.setMatiereLibelle(course.getMatiereLibelle());
                        candidate.setClasse(course.getClasse());
                        candidate.setGroupe(course.getGroupe());
                        candidate.setEnseignantId(course.getEnseignantId());
                        candidate.setEnseignantNom(course.getEnseignantNom());
                        candidate.setSalleId(room.getId());
                        candidate.setSalleNom(room.getNom());
                        candidate.setDate(cursor);
                        candidate.setHeureDebut(slot[0]);
                        candidate.setHeureFin(slot[1]);
                        candidate.setTypeSeance(room.getType() == RoomType.labo_info ? SessionType.TP : SessionType.CM);
                        candidate.setStatut(SessionStatus.planifiee);
                        candidate.setNotes("Séance générée par assistant de planning");

                        if (isConflictFreeAgainstList(candidate, existingAndProposed)) {
                            proposed.add(candidate);
                            existingAndProposed.add(candidate);
                            placed = true;
                            break;
                        }
                    }
                    if (placed) break;
                }
                cursor = cursor.plusDays(1);
            }
            if (!placed) {
                unplacedCourses.add(course.getMatiereLibelle() + " (" + course.getClasse() + ")");
            }
        }

        if (!dryRun && !proposed.isEmpty()) {
            sessionRepository.saveAll(proposed);
        }

        return Map.of(
                "dryRun", dryRun,
                "generatedCount", proposed.size(),
                "unplacedCount", unplacedCourses.size(),
                "unplacedCourses", unplacedCourses,
                "sessions", proposed
        );
    }

    public Map<String, Object> getStats() {
        long subjectsCount = subjectRepository.findAll().stream().filter(s -> !s.isArchived()).count();
        long roomsCount = roomRepository.findAll().stream().filter(r -> !r.isArchived()).count();
        long coursesCount = courseRepository.findAll().stream().filter(c -> !c.isArchived()).count();
        long sessionsCount = sessionRepository.findAll().stream().filter(s -> s.getStatut() != SessionStatus.annulee).count();
        long conflictsCount = getAllExistingConflicts().size();

        return Map.of(
                "subjectsCount", subjectsCount,
                "roomsCount", roomsCount,
                "coursesCount", coursesCount,
                "sessionsCount", sessionsCount,
                "conflictsCount", conflictsCount
        );
    }

    /**
     * Retourne la disponibilité horaire de chaque salle (et regroupement par bâtiment pour le plan architectural).
     */
    public Map<String, Object> getRoomsHourlyAvailability(LocalDate date, String heureDebut, String heureFin) {
        LocalDate targetDate = date != null ? date : LocalDate.now();
        List<String[]> slots = List.of(
                new String[]{"08:30", "10:30"},
                new String[]{"10:45", "12:45"},
                new String[]{"14:00", "16:00"},
                new String[]{"16:15", "18:15"}
        );

        LocalTime customStart = (heureDebut != null && !heureDebut.isBlank()) ? parseTime(heureDebut, "heureDebut") : null;
        LocalTime customEnd = (heureFin != null && !heureFin.isBlank()) ? parseTime(heureFin, "heureFin") : null;
        if (customStart != null && customEnd != null && !customEnd.isAfter(customStart)) {
            throw new IllegalArgumentException("L'heure de fin doit être postérieure à l'heure de début.");
        }

        List<Room> rooms = roomRepository.findAll().stream()
                .filter(r -> !r.isArchived())
                .sorted(Comparator.comparing(Room::getBatiment, String.CASE_INSENSITIVE_ORDER)
                        .thenComparing(Room::getCode, String.CASE_INSENSITIVE_ORDER))
                .toList();

        List<ScheduleSession> daySessions = sessionRepository.findByDate(targetDate).stream()
                .filter(s -> s.getStatut() != SessionStatus.annulee)
                .toList();

        List<Map<String, Object>> roomStatuses = new ArrayList<>();
        for (Room room : rooms) {
            List<ScheduleSession> roomSessions = daySessions.stream()
                    .filter(s -> room.getId().equals(s.getSalleId()))
                    .sorted(Comparator.comparing(ScheduleSession::getHeureDebut))
                    .toList();

            List<Map<String, Object>> slotDetails = new ArrayList<>();
            for (String[] slot : slots) {
                LocalTime sStart = parseTime(slot[0], "slotStart");
                LocalTime sEnd = parseTime(slot[1], "slotEnd");
                ScheduleSession occupying = roomSessions.stream()
                        .filter(rs -> timesOverlap(sStart, sEnd,
                                parseTime(rs.getHeureDebut(), "rsStart"),
                                parseTime(rs.getHeureFin(), "rsEnd")))
                        .findFirst()
                        .orElse(null);

                String status = !room.isDisponible()
                        ? "INDISPONIBLE"
                        : (occupying != null ? "OCCUPEE" : "LIBRE");

                Map<String, Object> slotMap = new LinkedHashMap<>();
                slotMap.put("heureDebut", slot[0]);
                slotMap.put("heureFin", slot[1]);
                slotMap.put("status", status);
                if (occupying != null) {
                    slotMap.put("session", occupying);
                }
                slotDetails.add(slotMap);
            }

            String selectedStatus = !room.isDisponible() ? "INDISPONIBLE" : "LIBRE";
            ScheduleSession selectedOccupying = null;
            if (room.isDisponible() && customStart != null && customEnd != null) {
                selectedOccupying = roomSessions.stream()
                        .filter(rs -> timesOverlap(customStart, customEnd,
                                parseTime(rs.getHeureDebut(), "rsStart"),
                                parseTime(rs.getHeureFin(), "rsEnd")))
                        .findFirst()
                        .orElse(null);
                if (selectedOccupying != null) {
                    selectedStatus = "OCCUPEE";
                }
            }

            Map<String, Object> entry = new LinkedHashMap<>();
            entry.put("room", room);
            entry.put("selectedStatus", selectedStatus);
            if (selectedOccupying != null) {
                entry.put("selectedSession", selectedOccupying);
            }
            entry.put("slots", slotDetails);
            entry.put("daySessions", roomSessions);
            roomStatuses.add(entry);
        }

        return Map.of(
                "date", targetDate.toString(),
                "slots", slots.stream().map(s -> Map.of("heureDebut", s[0], "heureFin", s[1])).toList(),
                "rooms", roomStatuses
        );
    }

    private void hydrateAndValidate(ScheduleSession session, String excludeId) {
        if (session.getDate() == null) {
            throw new IllegalArgumentException("La date de la séance est obligatoire.");
        }
        validateTimeOrder(session.getHeureDebut(), session.getHeureFin());

        Subject subject = subjectRepository.findById(session.getMatiereId())
                .orElseThrow(() -> new IllegalArgumentException("Matière introuvable : " + session.getMatiereId()));
        session.setMatiereCode(subject.getCode());
        session.setMatiereLibelle(subject.getLibelle());

        Room room = roomRepository.findById(session.getSalleId())
                .orElseThrow(() -> new IllegalArgumentException("Salle introuvable : " + session.getSalleId()));
        if (!room.isDisponible() && session.getStatut() != SessionStatus.annulee) {
            throw new IllegalArgumentException("La salle " + room.getNom() + " est actuellement indisponible (maintenance ou fermée).");
        }
        session.setSalleNom(room.getNom());

        if (session.getClasse() == null || session.getClasse().isBlank()) {
            throw new IllegalArgumentException("La classe est obligatoire pour une séance.");
        }
        if (session.getEnseignantNom() == null || session.getEnseignantNom().isBlank()) {
            throw new IllegalArgumentException("L'enseignant est obligatoire pour une séance.");
        }
        if (session.getGroupe() == null || session.getGroupe().isBlank()) {
            session.setGroupe("Classe entière");
        }

        if (session.getStatut() != SessionStatus.annulee) {
            Map<String, Object> report = checkConflicts(session, excludeId);
            if (Boolean.TRUE.equals(report.get("hasConflict"))) {
                @SuppressWarnings("unchecked")
                List<String> msgs = (List<String>) report.get("messages");
                throw new IllegalArgumentException(String.join(" | ", msgs));
            }
        }
    }

    private void validateTimeOrder(String debut, String fin) {
        LocalTime start = parseTime(debut, "heure de début");
        LocalTime end = parseTime(fin, "heure de fin");
        if (!end.isAfter(start)) {
            throw new IllegalArgumentException("L'heure de fin (" + fin + ") doit être strictement postérieure à l'heure de début (" + debut + ").");
        }
    }

    private LocalTime parseTime(String timeStr, String fieldLabel) {
        if (timeStr == null || timeStr.isBlank()) {
            throw new IllegalArgumentException("Le champ '" + fieldLabel + "' est obligatoire (format HH:mm).");
        }
        try {
            return LocalTime.parse(timeStr.trim());
        } catch (DateTimeParseException ex) {
            throw new IllegalArgumentException("Format invalide pour " + fieldLabel + " : " + timeStr + " (attendu HH:mm).");
        }
    }

    private boolean timesOverlap(LocalTime aStart, LocalTime aEnd, LocalTime bStart, LocalTime bEnd) {
        return aStart.isBefore(bEnd) && aEnd.isAfter(bStart);
    }

    private boolean groupsOverlap(String g1, String g2) {
        String a = (g1 == null || g1.isBlank()) ? "Classe entière" : g1.trim();
        String b = (g2 == null || g2.isBlank()) ? "Classe entière" : g2.trim();
        return "Classe entière".equalsIgnoreCase(a)
                || "Classe entière".equalsIgnoreCase(b)
                || a.equalsIgnoreCase(b);
    }

    private boolean isConflictFreeAgainstList(ScheduleSession candidate, List<ScheduleSession> existing) {
        LocalTime start = parseTime(candidate.getHeureDebut(), "heureDebut");
        LocalTime end = parseTime(candidate.getHeureFin(), "heureFin");

        for (ScheduleSession other : existing) {
            if (!candidate.getDate().equals(other.getDate())) continue;
            LocalTime oStart = parseTime(other.getHeureDebut(), "heureDebut");
            LocalTime oEnd = parseTime(other.getHeureFin(), "heureFin");
            if (!timesOverlap(start, end, oStart, oEnd)) continue;

            if (Objects.equals(candidate.getSalleId(), other.getSalleId())) return false;
            if (candidate.getEnseignantNom().equalsIgnoreCase(other.getEnseignantNom())) return false;
            if (candidate.getClasse().equalsIgnoreCase(other.getClasse())
                    && groupsOverlap(candidate.getGroupe(), other.getGroupe())) return false;
        }
        return true;
    }

    private boolean isTeacherUnavailable(
            String teacherName,
            LocalDate date,
            String slotStart,
            String slotEnd,
            List<Map<String, Object>> unavailabilities
    ) {
        LocalTime sStart = parseTime(slotStart, "slotStart");
        LocalTime sEnd = parseTime(slotEnd, "slotEnd");
        for (Map<String, Object> item : unavailabilities) {
            String t = Objects.toString(item.get("enseignantNom"), "").trim();
            String d = Objects.toString(item.get("date"), "").trim();
            if (!t.equalsIgnoreCase(teacherName) || !d.equals(date.toString())) continue;
            String uStartStr = Objects.toString(item.get("heureDebut"), "00:00");
            String uEndStr = Objects.toString(item.get("heureFin"), "23:59");
            if (timesOverlap(sStart, sEnd, parseTime(uStartStr, "uStart"), parseTime(uEndStr, "uEnd"))) {
                return true;
            }
        }
        return false;
    }

    private Teacher resolveTeacher(ScheduleSession session) {
        if (teacherRepository == null) return null;
        if (session.getEnseignantId() != null && !session.getEnseignantId().isBlank()) {
            Optional<Teacher> byId = teacherRepository.findById(session.getEnseignantId());
            if (byId.isPresent()) return byId.get();
        }
        String name = session.getEnseignantNom();
        if (name == null || name.isBlank()) return null;
        String normTarget = normalizePersonName(name);
        return teacherRepository.findByArchivedFalse().stream()
                .filter(t -> {
                    String full1 = normalizePersonName(t.getPrenom() + " " + t.getNom());
                    String full2 = normalizePersonName(t.getNom() + " " + t.getPrenom());
                    return full1.equals(normTarget) || full2.equals(normTarget);
                })
                .findFirst()
                .orElse(null);
    }

    private String normalizePersonName(String raw) {
        return raw.toLowerCase(Locale.ROOT)
                .replaceAll("\\b(dr|pr|m|mme|mlle)\\b\\.?", " ")
                .replaceAll("\\s+", " ")
                .trim();
    }

    private boolean hasTeacherSlotUnavailability(Teacher teacher, LocalDate date, LocalTime start, LocalTime end) {
        if (teacher.getAvailabilities() == null || teacher.getAvailabilities().isEmpty()) {
            return false;
        }
        String dayPrefix = switch (date.getDayOfWeek()) {
            case MONDAY -> "Lundi";
            case TUESDAY -> "Mardi";
            case WEDNESDAY -> "Mercredi";
            case THURSDAY -> "Jeudi";
            case FRIDAY -> "Vendredi";
            case SATURDAY -> "Samedi";
            case SUNDAY -> "Dimanche";
        };
        for (Map.Entry<String, AvailabilityState> entry : teacher.getAvailabilities().entrySet()) {
            if (entry.getValue() != AvailabilityState.indisponible) continue;
            String key = entry.getKey();
            if (key == null || !key.startsWith(dayPrefix + "_")) continue;
            String slotPart = key.substring((dayPrefix + "_").length());
            String[] bounds = slotPart.split("-");
            if (bounds.length != 2) continue;
            try {
                LocalTime uStart = LocalTime.parse(bounds[0].trim());
                LocalTime uEnd = LocalTime.parse(bounds[1].trim());
                if (timesOverlap(start, end, uStart, uEnd)) {
                    return true;
                }
            } catch (DateTimeParseException ignored) {
                // Ignorer clé mal formée
            }
        }
        return false;
    }

    private Map<String, Object> toConflictEntry(String type, String message, ScheduleSession other) {
        return Map.of(
                "type", type,
                "message", message,
                "sessionId", other.getId(),
                "matiere", other.getMatiereLibelle() != null ? other.getMatiereLibelle() : other.getMatiereId(),
                "classe", other.getClasse(),
                "heureDebut", other.getHeureDebut(),
                "heureFin", other.getHeureFin()
        );
    }
}
