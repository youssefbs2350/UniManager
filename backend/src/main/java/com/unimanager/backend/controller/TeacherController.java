package com.unimanager.backend.controller;

import com.unimanager.backend.model.*;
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

    public TeacherController(TeacherService teacherService) {
        this.teacherService = teacherService;
    }

    @GetMapping
    public ResponseEntity<List<Teacher>> getAllTeachers(
            @RequestParam(required = false) String query,
            @RequestParam(required = false) TeacherStatus status,
            @RequestParam(required = false) TeacherContractType contractType,
            @RequestParam(required = false) String departement,
            @RequestParam(required = false, defaultValue = "false") boolean includeArchived,
            @RequestParam(required = false, defaultValue = "name_asc") String sortBy
    ) {
        return ResponseEntity.ok(teacherService.getAllTeachers(
                query, status, contractType, departement, includeArchived, sortBy));
    }

    @GetMapping("/{id}")
    public ResponseEntity<Teacher> getTeacherById(@PathVariable String id) {
        return ResponseEntity.ok(teacherService.getTeacherById(id));
    }

    @GetMapping("/stats")
    public ResponseEntity<Map<String, Object>> getStats() {
        return ResponseEntity.ok(teacherService.getStats());
    }

    @GetMapping("/conflicts")
    public ResponseEntity<List<Map<String, Object>>> getConflicts() {
        return ResponseEntity.ok(teacherService.detectAllConflicts());
    }

    @PostMapping("/recommend")
    public ResponseEntity<List<Map<String, Object>>> recommendTeachers(@RequestBody Map<String, Object> payload) {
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
    public ResponseEntity<Teacher> createTeacher(@Valid @RequestBody Teacher teacher) {
        return ResponseEntity.status(HttpStatus.CREATED).body(teacherService.createTeacher(teacher));
    }

    @PutMapping("/{id}")
    public ResponseEntity<Teacher> updateTeacher(@PathVariable String id, @Valid @RequestBody Teacher teacher) {
        return ResponseEntity.ok(teacherService.updateTeacher(id, teacher));
    }

    @PatchMapping("/{id}/status")
    public ResponseEntity<Teacher> updateStatus(@PathVariable String id, @RequestBody Map<String, String> payload) {
        String statusValue = payload.get("statut");
        if (statusValue == null || statusValue.isBlank()) {
            throw new IllegalArgumentException("Le champ 'statut' est requis.");
        }
        TeacherStatus newStatus = TeacherStatus.valueOf(statusValue);
        String reason = payload.get("statusReason");
        return ResponseEntity.ok(teacherService.updateStatus(id, newStatus, reason));
    }

    @PatchMapping("/{id}/archive")
    public ResponseEntity<Teacher> toggleArchive(@PathVariable String id, @RequestBody Map<String, Boolean> payload) {
        boolean archived = Boolean.TRUE.equals(payload.get("archived"));
        return ResponseEntity.ok(teacherService.toggleArchive(id, archived));
    }

    @PostMapping("/{id}/assignments")
    public ResponseEntity<Teacher> addAssignment(@PathVariable String id, @RequestBody TeacherCourseAssignment assignment) {
        return ResponseEntity.ok(teacherService.addAssignment(id, assignment));
    }

    @DeleteMapping("/{id}/assignments/{assignmentId}")
    public ResponseEntity<Teacher> removeAssignment(@PathVariable String id, @PathVariable String assignmentId) {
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
