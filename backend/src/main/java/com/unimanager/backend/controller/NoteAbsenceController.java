package com.unimanager.backend.controller;

import com.unimanager.backend.model.AbsenceRecord;
import com.unimanager.backend.model.NoteRecord;
import com.unimanager.backend.model.Student;
import com.unimanager.backend.model.UserRole;
import com.unimanager.backend.service.Module3AccessControl;
import com.unimanager.backend.service.NoteAbsenceService;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

@RestController
@CrossOrigin(origins = "*")
public class NoteAbsenceController {

    private final NoteAbsenceService service;
    private final Module3AccessControl accessControl;

    public NoteAbsenceController(NoteAbsenceService service, Module3AccessControl accessControl) {
        this.service = service;
        this.accessControl = accessControl;
    }

    @GetMapping("/api/notes")
    public ResponseEntity<List<NoteRecord>> getNotes(
            @RequestHeader(value = "X-User-Role", required = false) String userRole,
            @RequestHeader(value = "X-User-Identity", required = false) String userIdentity,
            @RequestParam(required = false) String studentId,
            @RequestParam(required = false) String classe,
            @RequestParam(required = false) String matiere
    ) {
        UserRole role = accessControl.resolveRole(userRole);
        return ResponseEntity.ok(service.getNotes(studentId, classe, matiere, role, userIdentity));
    }

    @PostMapping("/api/notes")
    public ResponseEntity<NoteRecord> createNote(
            @RequestHeader(value = "X-User-Role", required = false) String userRole,
            @RequestHeader(value = "X-User-Identity", required = false) String userIdentity,
            @Valid @RequestBody NoteRecord note
    ) {
        accessControl.requireNotStudent(userRole, "la saisie des notes");
        UserRole role = accessControl.resolveRole(userRole);
        return ResponseEntity.status(HttpStatus.CREATED).body(service.createNote(note, role, userIdentity));
    }

    @PutMapping("/api/notes/{id}")
    public ResponseEntity<NoteRecord> updateNote(
            @RequestHeader(value = "X-User-Role", required = false) String userRole,
            @RequestHeader(value = "X-User-Identity", required = false) String userIdentity,
            @PathVariable String id,
            @Valid @RequestBody NoteRecord note
    ) {
        accessControl.requireNotStudent(userRole, "la modification des notes");
        UserRole role = accessControl.resolveRole(userRole);
        return ResponseEntity.ok(service.updateNote(id, note, role, userIdentity));
    }

    @DeleteMapping("/api/notes/{id}")
    public ResponseEntity<Void> deleteNote(
            @RequestHeader(value = "X-User-Role", required = false) String userRole,
            @RequestHeader(value = "X-User-Identity", required = false) String userIdentity,
            @PathVariable String id
    ) {
        accessControl.requireNotStudent(userRole, "la suppression des notes");
        UserRole role = accessControl.resolveRole(userRole);
        service.deleteNote(id, role, userIdentity);
        return ResponseEntity.noContent().build();
    }

    @PostMapping("/api/notes/publish-annual-result/{studentId}")
    public ResponseEntity<Student> publishAnnualResult(
            @RequestHeader(value = "X-User-Role", required = false) String userRole,
            @PathVariable String studentId,
            @RequestParam(required = false, defaultValue = "2025-2026") String academicYear
    ) {
        accessControl.requireScheduleManager(userRole, "publier le résultat annuel");
        return ResponseEntity.ok(service.publishAnnualResultForStudent(studentId, academicYear));
    }

    @GetMapping("/api/absences")
    public ResponseEntity<List<AbsenceRecord>> getAbsences(
            @RequestHeader(value = "X-User-Role", required = false) String userRole,
            @RequestHeader(value = "X-User-Identity", required = false) String userIdentity,
            @RequestParam(required = false) String studentId,
            @RequestParam(required = false) String classe,
            @RequestParam(required = false) String statut
    ) {
        UserRole role = accessControl.resolveRole(userRole);
        return ResponseEntity.ok(service.getAbsences(studentId, classe, statut, role, userIdentity));
    }

    @PostMapping("/api/absences")
    public ResponseEntity<AbsenceRecord> createAbsence(
            @RequestHeader(value = "X-User-Role", required = false) String userRole,
            @RequestHeader(value = "X-User-Identity", required = false) String userIdentity,
            @Valid @RequestBody AbsenceRecord absence
    ) {
        accessControl.requireNotStudent(userRole, "l'enregistrement des absences");
        UserRole role = accessControl.resolveRole(userRole);
        return ResponseEntity.status(HttpStatus.CREATED).body(service.createAbsence(absence, role, userIdentity));
    }

    @PatchMapping("/api/absences/{id}/justify")
    public ResponseEntity<AbsenceRecord> justifyAbsence(
            @RequestHeader(value = "X-User-Role", required = false) String userRole,
            @RequestHeader(value = "X-User-Identity", required = false) String userIdentity,
            @PathVariable String id,
            @RequestBody Map<String, String> payload
    ) {
        UserRole role = accessControl.resolveRole(userRole);
        String statut = payload.getOrDefault("statut", "en_attente");
        String motif = payload.get("motifJustification");
        return ResponseEntity.ok(service.justifyAbsence(id, statut, motif, role, userIdentity));
    }

    @DeleteMapping("/api/absences/{id}")
    public ResponseEntity<Void> deleteAbsence(
            @RequestHeader(value = "X-User-Role", required = false) String userRole,
            @RequestHeader(value = "X-User-Identity", required = false) String userIdentity,
            @PathVariable String id
    ) {
        accessControl.requireNotStudent(userRole, "la suppression des absences");
        UserRole role = accessControl.resolveRole(userRole);
        service.deleteAbsence(id, role, userIdentity);
        return ResponseEntity.noContent().build();
    }

    @GetMapping("/api/notes/student-ranking/{studentId}")
    public ResponseEntity<Map<String, Object>> getStudentRanking(
            @RequestHeader(value = "X-User-Role", required = false) String userRole,
            @RequestHeader(value = "X-User-Identity", required = false) String userIdentity,
            @PathVariable String studentId
    ) {
        UserRole role = accessControl.resolveRole(userRole);
        String effectiveId = (role == UserRole.ETUDIANT && userIdentity != null && !userIdentity.isBlank())
                ? userIdentity.trim()
                : studentId;
        return ResponseEntity.ok(service.getStudentRankingSummary(effectiveId));
    }

    @GetMapping("/api/notes-dashboard")
    public ResponseEntity<Map<String, Object>> getDashboard(
            @RequestHeader(value = "X-User-Role", required = false) String userRole,
            @RequestHeader(value = "X-User-Identity", required = false) String userIdentity
    ) {
        UserRole role = accessControl.resolveRole(userRole);
        return ResponseEntity.ok(service.getDashboardStats(role, userIdentity));
    }
}
