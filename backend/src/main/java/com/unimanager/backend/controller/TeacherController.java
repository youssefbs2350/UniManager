package com.unimanager.backend.controller;

import com.unimanager.backend.model.*;
import com.unimanager.backend.service.Module3AccessControl;
import com.unimanager.backend.service.TeacherService;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/teachers")
@CrossOrigin(origins = "*")
public class TeacherController {

    private final TeacherService teacherService;
    private final Module3AccessControl accessControl;

    public TeacherController(TeacherService teacherService, Module3AccessControl accessControl) {
        this.teacherService = teacherService;
        this.accessControl = accessControl;
    }

    @GetMapping
    public ResponseEntity<List<Teacher>> getAllTeachers(
            @RequestHeader(value = "X-User-Role", required = false) String userRole,
            @RequestParam(required = false) String query,
            @RequestParam(required = false) TeacherStatus status,
            @RequestParam(required = false) TeacherContractType contractType,
            @RequestParam(required = false) String departement,
            @RequestParam(required = false, defaultValue = "false") boolean includeArchived,
            @RequestParam(required = false, defaultValue = "name_asc") String sortBy
    ) {
        accessControl.requireScheduleManager(userRole, "consulter le répertoire des enseignants");
        return ResponseEntity.ok(teacherService.getAllTeachers(
                query, status, contractType, departement, includeArchived, sortBy));
    }

    @GetMapping("/{id}")
    public ResponseEntity<Teacher> getTeacherById(
            @RequestHeader(value = "X-User-Role", required = false) String userRole,
            @PathVariable String id
    ) {
        accessControl.requireScheduleManager(userRole, "consulter un enseignant");
        return ResponseEntity.ok(teacherService.getTeacherById(id));
    }

    @GetMapping("/stats")
    public ResponseEntity<Map<String, Object>> getStats(
            @RequestHeader(value = "X-User-Role", required = false) String userRole
    ) {
        accessControl.requireScheduleManager(userRole, "consulter les statistiques enseignants");
        return ResponseEntity.ok(teacherService.getStats());
    }

    @GetMapping("/conflicts")
    public ResponseEntity<List<Map<String, Object>>> getConflicts(
            @RequestHeader(value = "X-User-Role", required = false) String userRole
    ) {
        accessControl.requireScheduleManager(userRole, "consulter les conflits enseignants");
        return ResponseEntity.ok(teacherService.detectAllConflicts());
    }

    @PostMapping("/recommend")
    public ResponseEntity<List<Map<String, Object>>> recommendTeachers(
            @RequestHeader(value = "X-User-Role", required = false) String userRole,
            @RequestBody Map<String, Object> payload
    ) {
        accessControl.requireScheduleManager(userRole, "recommander un enseignant");
        String departement = (String) payload.getOrDefault("departement", "");
        String keyword = (String) payload.getOrDefault("keyword", "");
        String day = (String) payload.getOrDefault("day", "Lundi");
        String timeSlot = (String) payload.getOrDefault("timeSlot", "08:30-10:00");
        double weeklyHours = payload.get("weeklyHours") instanceof Number n ? n.doubleValue() : 3.0;
        String room = (String) payload.getOrDefault("room", "");
        return ResponseEntity.ok(teacherService.recommendTeachers(
                departement, keyword, day, timeSlot, weeklyHours, room));
    }

    @PostMapping
    public ResponseEntity<Teacher> createTeacher(
            @RequestHeader(value = "X-User-Role", required = false) String userRole,
            @Valid @RequestBody Teacher teacher
    ) {
        accessControl.requireAdmin(userRole, "créer un enseignant");
        return ResponseEntity.status(HttpStatus.CREATED).body(teacherService.createTeacher(teacher));
    }

    @PutMapping("/{id}")
    public ResponseEntity<Teacher> updateTeacher(
            @RequestHeader(value = "X-User-Role", required = false) String userRole,
            @PathVariable String id,
            @Valid @RequestBody Teacher teacher
    ) {
        accessControl.requireScheduleManager(userRole, "modifier un enseignant");
        return ResponseEntity.ok(teacherService.updateTeacher(id, teacher));
    }

    @PatchMapping("/{id}/status")
    public ResponseEntity<Teacher> updateStatus(
            @RequestHeader(value = "X-User-Role", required = false) String userRole,
            @PathVariable String id,
            @RequestBody Map<String, String> payload
    ) {
        accessControl.requireAdmin(userRole, "modifier le statut d'un enseignant");
        String statusValue = payload.get("statut");
        if (statusValue == null || statusValue.isBlank()) {
            throw new IllegalArgumentException("Le champ 'statut' est requis.");
        }
        TeacherStatus newStatus = TeacherStatus.valueOf(statusValue);
        String reason = payload.get("statusReason");
        return ResponseEntity.ok(teacherService.updateStatus(id, newStatus, reason));
    }

    @PatchMapping("/{id}/archive")
    public ResponseEntity<Teacher> toggleArchive(
            @RequestHeader(value = "X-User-Role", required = false) String userRole,
            @PathVariable String id,
            @RequestBody Map<String, Boolean> payload
    ) {
        accessControl.requireAdmin(userRole, "archiver un enseignant");
        boolean archived = Boolean.TRUE.equals(payload.get("archived"));
        return ResponseEntity.ok(teacherService.toggleArchive(id, archived));
    }

    @PostMapping("/{id}/assignments")
    public ResponseEntity<Teacher> addAssignment(
            @RequestHeader(value = "X-User-Role", required = false) String userRole,
            @PathVariable String id,
            @RequestBody TeacherCourseAssignment assignment
    ) {
        accessControl.requireScheduleManager(userRole, "affecter un cours à un enseignant");
        return ResponseEntity.ok(teacherService.addAssignment(id, assignment));
    }

    @DeleteMapping("/{id}/assignments/{assignmentId}")
    public ResponseEntity<Teacher> removeAssignment(
            @RequestHeader(value = "X-User-Role", required = false) String userRole,
            @PathVariable String id,
            @PathVariable String assignmentId
    ) {
        accessControl.requireScheduleManager(userRole, "retirer une affectation d'enseignant");
        return ResponseEntity.ok(teacherService.removeAssignment(id, assignmentId));
    }

    @PatchMapping("/{id}/availabilities")
    public ResponseEntity<Teacher> setAvailability(@PathVariable String id, @RequestBody Map<String, String> payload) {
        String day = payload.get("day");
        String timeSlot = payload.get("timeSlot");
        String stateStr = payload.get("state");
        if (day == null || timeSlot == null || stateStr == null) {
            throw new IllegalArgumentException("Les champs 'day', 'timeSlot' et 'state' sont requis.");
        }
        return ResponseEntity.ok(teacherService.setAvailability(
                id, day, timeSlot, AvailabilityState.valueOf(stateStr)));
    }

    @PostMapping("/{id}/documents")
    public ResponseEntity<Teacher> addDocument(@PathVariable String id, @RequestBody TeacherDocument document) {
        return ResponseEntity.ok(teacherService.addDocument(id, document));
    }

    @DeleteMapping("/{id}/documents/{docId}")
    public ResponseEntity<Teacher> deleteDocument(@PathVariable String id, @PathVariable String docId) {
        return ResponseEntity.ok(teacherService.deleteDocument(id, docId));
    }

    @DeleteMapping("/{id}")
    public ResponseEntity<Void> deleteTeacher(@PathVariable String id) {
        teacherService.deleteTeacher(id);
        return ResponseEntity.noContent().build();
    }
}
