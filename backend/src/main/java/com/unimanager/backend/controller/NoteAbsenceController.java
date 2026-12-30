package com.unimanager.backend.controller;

import com.unimanager.backend.model.AbsenceRecord;
import com.unimanager.backend.model.NoteRecord;
import com.unimanager.backend.model.Student;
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
            @RequestParam(required = false) String studentId,
            @RequestParam(required = false) String classe,
            @RequestParam(required = false) String matiere
    ) {
        return ResponseEntity.ok(service.getNotes(studentId, classe, matiere));
    }

    @PostMapping("/api/notes")
    public ResponseEntity<NoteRecord> createNote(
            @RequestHeader(value = "X-User-Role", required = false) String userRole,
            @Valid @RequestBody NoteRecord note
    ) {
        accessControl.requireNotStudent(userRole, "la saisie des notes");
        return ResponseEntity.status(HttpStatus.CREATED).body(service.createNote(note));
    }

    @PutMapping("/api/notes/{id}")
    public ResponseEntity<NoteRecord> updateNote(
            @RequestHeader(value = "X-User-Role", required = false) String userRole,
            @PathVariable String id,
            @Valid @RequestBody NoteRecord note
    ) {
        accessControl.requireNotStudent(userRole, "la modification des notes");
        return ResponseEntity.ok(service.updateNote(id, note));
    }

    @DeleteMapping("/api/notes/{id}")
    public ResponseEntity<Void> deleteNote(
            @RequestHeader(value = "X-User-Role", required = false) String userRole,
            @PathVariable String id
    ) {
        accessControl.requireNotStudent(userRole, "la suppression des notes");
        service.deleteNote(id);
        return ResponseEntity.noContent().build();
    }

    @PostMapping("/api/notes/publish-annual-result/{studentId}")
    public ResponseEntity<Student> publishAnnualResult(
            @RequestHeader(value = "X-User-Role", required = false) String userRole,
            @PathVariable String studentId,
            @RequestParam(required = false, defaultValue = "2025-2026") String academicYear
    ) {
        accessControl.requireNotStudent(userRole, "la publication des résultats annuels");
        return ResponseEntity.ok(service.publishAnnualResultForStudent(studentId, academicYear));
    }

    @GetMapping("/api/absences")
    public ResponseEntity<List<AbsenceRecord>> getAbsences(
            @RequestParam(required = false) String studentId,
            @RequestParam(required = false) String classe,
            @RequestParam(required = false) String statut
    ) {
        return ResponseEntity.ok(service.getAbsences(studentId, classe, statut));
    }

    @PostMapping("/api/absences")
    public ResponseEntity<AbsenceRecord> createAbsence(
            @RequestHeader(value = "X-User-Role", required = false) String userRole,
            @Valid @RequestBody AbsenceRecord absence
    ) {
        accessControl.requireNotStudent(userRole, "l'enregistrement des absences");
        return ResponseEntity.status(HttpStatus.CREATED).body(service.createAbsence(absence));
    }

    @PatchMapping("/api/absences/{id}/justify")
    public ResponseEntity<AbsenceRecord> justifyAbsence(
            @PathVariable String id,
            @RequestBody Map<String, String> payload
    ) {
        String statut = payload.getOrDefault("statut", "en_attente");
        String motif = payload.get("motifJustification");
        return ResponseEntity.ok(service.justifyAbsence(id, statut, motif));
    }

    @DeleteMapping("/api/absences/{id}")
    public ResponseEntity<Void> deleteAbsence(
            @RequestHeader(value = "X-User-Role", required = false) String userRole,
            @PathVariable String id
    ) {
        accessControl.requireNotStudent(userRole, "la suppression des absences");
        service.deleteAbsence(id);
        return ResponseEntity.noContent().build();
    }

    @GetMapping("/api/notes-dashboard")
    public ResponseEntity<Map<String, Object>> getDashboard() {
        return ResponseEntity.ok(service.getDashboardStats());
    }
}
