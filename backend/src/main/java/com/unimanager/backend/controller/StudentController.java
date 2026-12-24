package com.unimanager.backend.controller;

import com.unimanager.backend.model.AcademicRecord;
import com.unimanager.backend.model.Student;
import com.unimanager.backend.model.StudentDocument;
import com.unimanager.backend.model.StudentStatus;
import com.unimanager.backend.model.StudentType;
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

    public StudentController(StudentService studentService) {
        this.studentService = studentService;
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
    public ResponseEntity<Student> createStudent(@Valid @RequestBody Student student) {
        return ResponseEntity.status(HttpStatus.CREATED).body(studentService.createStudent(student));
    }

    @PutMapping("/{id}")
    public ResponseEntity<Student> updateStudent(@PathVariable String id, @Valid @RequestBody Student student) {
        return ResponseEntity.ok(studentService.updateStudent(id, student));
    }

    @PatchMapping("/{id}/status")
    public ResponseEntity<Student> updateStatus(@PathVariable String id, @RequestBody Map<String, String> payload) {
        String statusValue = payload.get("statut");
        if (statusValue == null) {
            throw new IllegalArgumentException("Le champ 'statut' est requis.");
        }
        StudentStatus newStatus = StudentStatus.valueOf(statusValue);
        String suspensionReason = payload.get("suspensionReason");
        return ResponseEntity.ok(studentService.updateStatus(id, newStatus, suspensionReason));
    }

    @PatchMapping("/{id}/archive")
    public ResponseEntity<Student> archiveStudent(@PathVariable String id, @RequestBody Map<String, Boolean> payload) {
        boolean archived = Boolean.TRUE.equals(payload.get("archived"));
        return ResponseEntity.ok(studentService.toggleArchive(id, archived));
    }

    @PostMapping("/{id}/academic-results")
    public ResponseEntity<Student> applyAnnualResult(@PathVariable String id, @RequestBody AcademicRecord record) {
        return ResponseEntity.ok(studentService.applyAnnualResult(id, record));
    }

    @PostMapping("/{id}/documents")
    public ResponseEntity<Student> addDocument(@PathVariable String id, @RequestBody StudentDocument document) {
        return ResponseEntity.ok(studentService.addDocument(id, document));
    }

    @DeleteMapping("/{id}/documents/{docId}")
    public ResponseEntity<Student> deleteDocument(@PathVariable String id, @PathVariable String docId) {
        return ResponseEntity.ok(studentService.deleteDocument(id, docId));
    }

    @DeleteMapping("/{id}")
    public ResponseEntity<Void> deleteStudent(@PathVariable String id) {
        studentService.deleteStudent(id);
        return ResponseEntity.noContent().build();
    }
}
