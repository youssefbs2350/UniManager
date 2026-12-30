package com.unimanager.backend.controller;

import com.unimanager.backend.model.ScheduleSession;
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

    public TimetableController(ScheduleSessionService sessionService, TimetableExportService exportService) {
        this.sessionService = sessionService;
        this.exportService = exportService;
    }

    @GetMapping("/sessions")
    public ResponseEntity<List<ScheduleSession>> getSessions(
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate date,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate startDate,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate endDate,
            @RequestParam(required = false) String classe,
            @RequestParam(required = false) String groupe,
            @RequestParam(required = false) String enseignant,
            @RequestParam(required = false) String salleId,
            @RequestParam(required = false) String studentId
    ) {
        return ResponseEntity.ok(
                sessionService.getSessions(date, startDate, endDate, classe, groupe, enseignant, salleId, studentId)
        );
    }

    @GetMapping("/sessions/{id}")
    public ResponseEntity<ScheduleSession> getSessionById(@PathVariable String id) {
        return ResponseEntity.ok(sessionService.getById(id));
    }

    @PostMapping("/sessions")
    public ResponseEntity<ScheduleSession> createSession(@Valid @RequestBody ScheduleSession session) {
        return ResponseEntity.status(HttpStatus.CREATED).body(sessionService.createSession(session));
    }

    @PutMapping("/sessions/{id}")
    public ResponseEntity<ScheduleSession> updateSession(
            @PathVariable String id,
            @Valid @RequestBody ScheduleSession session
    ) {
        return ResponseEntity.ok(sessionService.updateSession(id, session));
    }

    @DeleteMapping("/sessions/{id}")
    public ResponseEntity<Void> deleteSession(@PathVariable String id) {
        sessionService.deleteSession(id);
        return ResponseEntity.noContent().build();
    }

    @PostMapping("/sessions/check-conflicts")
    public ResponseEntity<Map<String, Object>> checkConflicts(
            @RequestBody ScheduleSession candidate,
            @RequestParam(required = false) String excludeId
    ) {
        return ResponseEntity.ok(sessionService.checkConflicts(candidate, excludeId));
    }

    @GetMapping("/conflicts")
    public ResponseEntity<List<Map<String, Object>>> getAllConflicts() {
        return ResponseEntity.ok(sessionService.getAllExistingConflicts());
    }

    @PostMapping("/generate")
    public ResponseEntity<Map<String, Object>> generateAssistedSchedule(@RequestBody Map<String, Object> request) {
        return ResponseEntity.ok(sessionService.generateAssistedSchedule(request));
    }

    @GetMapping("/stats")
    public ResponseEntity<Map<String, Object>> getStats() {
        return ResponseEntity.ok(sessionService.getStats());
    }

    @GetMapping("/rooms-availability")
    public ResponseEntity<Map<String, Object>> getRoomsAvailability(
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate date,
            @RequestParam(required = false) String heureDebut,
            @RequestParam(required = false) String heureFin
    ) {
        return ResponseEntity.ok(sessionService.getRoomsHourlyAvailability(date, heureDebut, heureFin));
    }

    @GetMapping("/export/teacher")
    public ResponseEntity<byte[]> exportTeacherTimetable(
            @RequestParam(required = false) String enseignant,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate startDate,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate endDate,
            @RequestParam(required = false, defaultValue = "pdf") String format
    ) {
        String target = (enseignant == null || enseignant.isBlank()) ? "Tous les enseignants" : enseignant.trim();
        List<ScheduleSession> sessions = sessionService.getSessions(
                null, startDate, endDate, null, null,
                (enseignant == null || enseignant.isBlank()) ? null : enseignant, null, null
        );
        return buildExportResponse("Enseignant", target, startDate, endDate, sessions, format, "emploi_enseignant");
    }

    @GetMapping("/export/class")
    public ResponseEntity<byte[]> exportClassTimetable(
            @RequestParam(required = false) String classe,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate startDate,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate endDate,
            @RequestParam(required = false, defaultValue = "pdf") String format
    ) {
        String target = (classe == null || classe.isBlank()) ? "Toutes les classes" : classe.trim();
        List<ScheduleSession> sessions = sessionService.getSessions(
                null, startDate, endDate,
                (classe == null || classe.isBlank()) ? null : classe, null, null, null, null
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
}
