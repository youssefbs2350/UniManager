package com.unimanager.backend.controller;

import com.unimanager.backend.model.ScheduleSession;
import com.unimanager.backend.service.ScheduleSessionService;
import jakarta.validation.Valid;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.http.HttpStatus;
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

    public TimetableController(ScheduleSessionService sessionService) {
        this.sessionService = sessionService;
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
}
