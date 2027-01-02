package com.unimanager.backend.controller;

import com.unimanager.backend.config.ForbiddenActionException;
import com.unimanager.backend.model.ScheduleSession;
import com.unimanager.backend.model.UserRole;
import com.unimanager.backend.service.Module3AccessControl;
import com.unimanager.backend.service.ScheduleSessionService;
import com.unimanager.backend.service.TimetableExportService;
import jakarta.validation.Valid;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.time.LocalDate;
import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/timetable")
@CrossOrigin(origins = "*")
public class TimetableController {

    private final ScheduleSessionService sessionService;
    private final TimetableExportService exportService;
    private final Module3AccessControl accessControl;

    public TimetableController(
            ScheduleSessionService sessionService,
            TimetableExportService exportService,
            Module3AccessControl accessControl
    ) {
        this.sessionService = sessionService;
        this.exportService = exportService;
        this.accessControl = accessControl;
    }

    @GetMapping("/sessions")
    public ResponseEntity<List<ScheduleSession>> getSessions(
            @RequestHeader(value = "X-User-Role", required = false) String userRole,
            @RequestHeader(value = "X-User-Identity", required = false) String userIdentity,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate date,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate startDate,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate endDate,
            @RequestParam(required = false) String classe,
            @RequestParam(required = false) String groupe,
            @RequestParam(required = false) String enseignant,
            @RequestParam(required = false) String salleId,
            @RequestParam(required = false) String studentId
    ) {
        UserRole role = accessControl.resolveRole(userRole);
        String effectiveClasse = classe;
        String effectiveTeacher = enseignant;
        String effectiveStudentId = studentId;
        String effectiveSalleId = salleId;

        if (role == UserRole.ENSEIGNANT && userIdentity != null && !userIdentity.isBlank()) {
            if (enseignant != null && !enseignant.isBlank()
                    && !normalizeTeacherIdentity(enseignant).equals(normalizeTeacherIdentity(userIdentity))) {
                throw new ForbiddenActionException("Accès refusé (ENSEIGNANT) : vous ne pouvez consulter que vos propres séances.");
            }
            effectiveTeacher = userIdentity.trim();
        } else if (role == UserRole.ETUDIANT && userIdentity != null && !userIdentity.isBlank()) {
            // Pour un étudiant, X-User-Identity contient soit son studentId, soit sa classe
            if (enseignant != null && !enseignant.isBlank()) {
                throw new ForbiddenActionException("Accès refusé (ETUDIANT) : consultation du planning enseignant non autorisée.");
            }
            if (salleId != null && !salleId.isBlank()) {
                throw new ForbiddenActionException("Accès refusé (ETUDIANT) : consultation du planning par salle non autorisée.");
            }
            if (userIdentity.startsWith("std_")) {
                effectiveStudentId = userIdentity.trim();
                effectiveClasse = null;
            } else {
                effectiveClasse = userIdentity.trim();
                effectiveStudentId = null;
            }
        }

        return ResponseEntity.ok(
                sessionService.getSessions(date, startDate, endDate, effectiveClasse, groupe, effectiveTeacher, effectiveSalleId, effectiveStudentId)
        );
    }

    @GetMapping("/sessions/{id}")
    public ResponseEntity<ScheduleSession> getSessionById(@PathVariable String id) {
        return ResponseEntity.ok(sessionService.getById(id));
    }

    @PostMapping("/sessions")
    public ResponseEntity<ScheduleSession> createSession(
            @RequestHeader(value = "X-User-Role", required = false) String userRole,
            @Valid @RequestBody ScheduleSession session
    ) {
        accessControl.requireScheduleManager(userRole, "planifier une séance");
        return ResponseEntity.status(HttpStatus.CREATED).body(sessionService.createSession(session));
    }

    @PutMapping("/sessions/{id}")
    public ResponseEntity<ScheduleSession> updateSession(
            @RequestHeader(value = "X-User-Role", required = false) String userRole,
            @PathVariable String id,
            @Valid @RequestBody ScheduleSession session
    ) {
        accessControl.requireScheduleManager(userRole, "modifier une séance");
        return ResponseEntity.ok(sessionService.updateSession(id, session));
    }

    @DeleteMapping("/sessions/{id}")
    public ResponseEntity<Void> deleteSession(
            @RequestHeader(value = "X-User-Role", required = false) String userRole,
            @PathVariable String id
    ) {
        accessControl.requireScheduleManager(userRole, "supprimer une séance");
        sessionService.deleteSession(id);
        return ResponseEntity.noContent().build();
    }

    @PostMapping("/sessions/check-conflicts")
    public ResponseEntity<Map<String, Object>> checkConflicts(
            @RequestHeader(value = "X-User-Role", required = false) String userRole,
            @RequestBody ScheduleSession candidate,
            @RequestParam(required = false) String excludeId
    ) {
        accessControl.requireScheduleManager(userRole, "vérifier les conflits");
        return ResponseEntity.ok(sessionService.checkConflicts(candidate, excludeId));
    }

    @GetMapping("/conflicts")
    public ResponseEntity<List<Map<String, Object>>> getAllConflicts(
            @RequestHeader(value = "X-User-Role", required = false) String userRole
    ) {
        accessControl.requireScheduleManager(userRole, "consulter les conflits");
        return ResponseEntity.ok(sessionService.getAllExistingConflicts());
    }

    @PostMapping("/generate")
    public ResponseEntity<Map<String, Object>> generateAssistedSchedule(
            @RequestHeader(value = "X-User-Role", required = false) String userRole,
            @RequestBody Map<String, Object> request
    ) {
        accessControl.requireScheduleManager(userRole, "générer automatiquement le planning");
        return ResponseEntity.ok(sessionService.generateAssistedSchedule(request));
    }

    @GetMapping("/stats")
    public ResponseEntity<Map<String, Object>> getStats() {
        return ResponseEntity.ok(sessionService.getStats());
    }

    @GetMapping("/rooms-availability")
    public ResponseEntity<Map<String, Object>> getRoomsAvailability(
            @RequestHeader(value = "X-User-Role", required = false) String userRole,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate date,
            @RequestParam(required = false) String heureDebut,
            @RequestParam(required = false) String heureFin
    ) {
        UserRole role = accessControl.resolveRole(userRole);
        if (role == UserRole.ETUDIANT) {
            throw new ForbiddenActionException("Accès refusé (ETUDIANT) : consultation de l'occupation des salles non autorisée.");
        }
        return ResponseEntity.ok(sessionService.getRoomsHourlyAvailability(date, heureDebut, heureFin));
    }

    @GetMapping("/export/teacher")
    public ResponseEntity<byte[]> exportTeacherTimetable(
            @RequestHeader(value = "X-User-Role", required = false) String userRole,
            @RequestHeader(value = "X-User-Identity", required = false) String userIdentity,
            @RequestParam(required = false) String enseignant,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate startDate,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate endDate,
            @RequestParam(required = false, defaultValue = "pdf") String format
    ) {
        UserRole role = accessControl.resolveRole(userRole);
        if (role == UserRole.ETUDIANT) {
            throw new ForbiddenActionException("Accès refusé (ETUDIANT) : export emploi enseignant non autorisé.");
        }
        String effectiveTeacher = enseignant;
        if (role == UserRole.ENSEIGNANT && userIdentity != null && !userIdentity.isBlank()) {
            effectiveTeacher = userIdentity.trim();
        }
        String target = (effectiveTeacher == null || effectiveTeacher.isBlank()) ? "Tous les enseignants" : effectiveTeacher.trim();
        List<ScheduleSession> sessions = sessionService.getSessions(
                null, startDate, endDate, null, null,
                (effectiveTeacher == null || effectiveTeacher.isBlank()) ? null : effectiveTeacher, null, null
        );
        return buildExportResponse("Enseignant", target, startDate, endDate, sessions, format, "emploi_enseignant");
    }

    @GetMapping("/export/class")
    public ResponseEntity<byte[]> exportClassTimetable(
            @RequestHeader(value = "X-User-Role", required = false) String userRole,
            @RequestHeader(value = "X-User-Identity", required = false) String userIdentity,
            @RequestParam(required = false) String classe,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate startDate,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate endDate,
            @RequestParam(required = false, defaultValue = "pdf") String format
    ) {
        UserRole role = accessControl.resolveRole(userRole);
        if (role == UserRole.ENSEIGNANT) {
            throw new ForbiddenActionException("Accès refusé (ENSEIGNANT) : export emploi classe non autorisé.");
        }
        String effectiveClasse = classe;
        String effectiveStudentId = null;
        if (role == UserRole.ETUDIANT && userIdentity != null && !userIdentity.isBlank()) {
            if (userIdentity.startsWith("std_")) {
                effectiveStudentId = userIdentity.trim();
                effectiveClasse = null;
            } else {
                effectiveClasse = userIdentity.trim();
            }
        }
        String target = (effectiveClasse == null || effectiveClasse.isBlank())
                ? (effectiveStudentId != null ? "Ma classe" : "Toutes les classes")
                : effectiveClasse.trim();
        List<ScheduleSession> sessions = sessionService.getSessions(
                null, startDate, endDate,
                effectiveClasse, null, null, null, effectiveStudentId
        );
        return buildExportResponse("Classe", target, startDate, endDate, sessions, format, "emploi_classe");
    }

    private ResponseEntity<byte[]> buildExportResponse(
            String scopeLabel,
            String target,
            LocalDate startDate,
            LocalDate endDate,
            List<ScheduleSession> sessions,
            String format,
            String baseFileName
    ) {
        String safeSlug = target.replaceAll("[^A-Za-z0-9_-]", "_");
        if ("csv".equalsIgnoreCase(format)) {
            byte[] csv = exportService.generateCsv(sessions);
            return ResponseEntity.ok()
                    .contentType(MediaType.parseMediaType("text/csv; charset=UTF-8"))
                    .header(HttpHeaders.CONTENT_DISPOSITION, "attachment; filename=\"" + baseFileName + "_" + safeSlug + ".csv\"")
                    .body(csv);
        }
        byte[] pdf = exportService.generatePdf(scopeLabel, target, startDate, endDate, sessions);
        return ResponseEntity.ok()
                .contentType(MediaType.APPLICATION_PDF)
                .header(HttpHeaders.CONTENT_DISPOSITION, "attachment; filename=\"" + baseFileName + "_" + safeSlug + ".pdf\"")
                .body(pdf);
    }

    private String normalizeTeacherIdentity(String raw) {
        if (raw == null) return "";
        return raw.toLowerCase(java.util.Locale.ROOT)
                .replaceAll("\\b(dr|pr|m|mme|mlle|mcf|ma|asst|exp)\\b\\.?", " ")
                .replaceAll("\\s+", " ")
                .trim();
    }
}
