package com.unimanager.backend.controller;

import com.unimanager.backend.model.AcademicRecord;
import com.unimanager.backend.model.Student;
import com.unimanager.backend.model.StudentDocument;
import com.unimanager.backend.model.StudentStatus;
import com.unimanager.backend.model.StudentType;
import com.unimanager.backend.service.Module3AccessControl;
import com.unimanager.backend.service.StudentService;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/students")
@CrossOrigin(origins = "*")
public class StudentController {

    private final StudentService studentService;
    private final Module3AccessControl accessControl;

    public StudentController(StudentService studentService, Module3AccessControl accessControl) {
        this.studentService = studentService;
        this.accessControl = accessControl;
    }

    @GetMapping
    public ResponseEntity<List<Student>> getAllStudents(
            @RequestParam(required = false) String query,
            @RequestParam(required = false) StudentStatus status,
            @RequestParam(required = false) StudentType studentType,
            @RequestParam(required = false) String filiere,
            @RequestParam(required = false, defaultValue = "false") boolean includeArchived,
            @RequestParam(required = false, defaultValue = "name_asc") String sortBy
    ) {
        return ResponseEntity.ok(studentService.getAllStudents(query, status, studentType, filiere, includeArchived, sortBy));
    }

    @GetMapping("/{id}")
    public ResponseEntity<Student> getStudentById(@PathVariable String id) {
        return ResponseEntity.ok(studentService.getStudentById(id));
    }

    @GetMapping("/stats")
    public ResponseEntity<Map<String, Long>> getStats() {
        return ResponseEntity.ok(studentService.getStats());
    }

    @PostMapping
    public ResponseEntity<Student> createStudent(
            @RequestHeader(value = "X-User-Role", required = false) String userRole,
            @Valid @RequestBody Student student) {
        accessControl.requireScheduleManager(userRole, "créer un dossier étudiant");
        return ResponseEntity.status(HttpStatus.CREATED).body(studentService.createStudent(student));
    }

    @PutMapping("/{id}")
    public ResponseEntity<Student> updateStudent(
            @RequestHeader(value = "X-User-Role", required = false) String userRole,
            @PathVariable String id,
            @Valid @RequestBody Student student) {
        accessControl.requireScheduleManager(userRole, "modifier un dossier étudiant");
        return ResponseEntity.ok(studentService.updateStudent(id, student));
    }

    @PatchMapping("/{id}/status")
    public ResponseEntity<Student> updateStatus(
            @RequestHeader(value = "X-User-Role", required = false) String userRole,
            @PathVariable String id,
            @RequestBody Map<String, String> payload) {
        accessControl.requireScheduleManager(userRole, "modifier le statut d'un étudiant");
        String statusValue = payload.get("statut");
        if (statusValue == null) {
            throw new IllegalArgumentException("Le champ 'statut' est requis.");
        }
        StudentStatus newStatus = StudentStatus.valueOf(statusValue);
        String suspensionReason = payload.get("suspensionReason");
        return ResponseEntity.ok(studentService.updateStatus(id, newStatus, suspensionReason));
    }

    @PatchMapping("/{id}/archive")
    public ResponseEntity<Student> archiveStudent(
            @RequestHeader(value = "X-User-Role", required = false) String userRole,
            @PathVariable String id,
            @RequestBody Map<String, Boolean> payload) {
        accessControl.requireScheduleManager(userRole, "archiver un dossier étudiant");
        boolean archived = Boolean.TRUE.equals(payload.get("archived"));
        return ResponseEntity.ok(studentService.toggleArchive(id, archived));
    }

    @PostMapping("/{id}/academic-results")
    public ResponseEntity<Student> applyAnnualResult(
            @RequestHeader(value = "X-User-Role", required = false) String userRole,
            @PathVariable String id,
            @RequestBody AcademicRecord record) {
        accessControl.requireScheduleManager(userRole, "publier un résultat annuel");
        return ResponseEntity.ok(studentService.applyAnnualResult(id, record));
    }

    @PostMapping("/{id}/documents")
    public ResponseEntity<Student> addDocument(@PathVariable String id, @RequestBody StudentDocument document) {
        return ResponseEntity.ok(studentService.addDocument(id, document));
    }

    @DeleteMapping("/{id}/documents/{docId}")
    public ResponseEntity<Student> deleteDocument(
            @RequestHeader(value = "X-User-Role", required = false) String userRole,
            @PathVariable String id,
            @PathVariable String docId) {
        accessControl.requireScheduleManager(userRole, "supprimer un document étudiant");
        return ResponseEntity.ok(studentService.deleteDocument(id, docId));
    }

    @DeleteMapping("/{id}")
    public ResponseEntity<Void> deleteStudent(
            @RequestHeader(value = "X-User-Role", required = false) String userRole,
            @PathVariable String id) {
        accessControl.requireScheduleManager(userRole, "supprimer un dossier étudiant");
        studentService.deleteStudent(id);
        return ResponseEntity.noContent().build();
    }
}
