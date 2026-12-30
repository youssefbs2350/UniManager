package com.unimanager.backend.controller;

import com.unimanager.backend.model.Subject;
import com.unimanager.backend.model.UserRole;
import com.unimanager.backend.service.Module3AccessControl;
import com.unimanager.backend.service.SubjectService;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/subjects")
@CrossOrigin(origins = "*")
public class SubjectController {

    private final SubjectService subjectService;
    private final Module3AccessControl accessControl;

    public SubjectController(SubjectService subjectService, Module3AccessControl accessControl) {
        this.subjectService = subjectService;
        this.accessControl = accessControl;
    }

    @GetMapping
    public ResponseEntity<List<Subject>> getAllSubjects(
            @RequestHeader(value = "X-User-Role", required = false) String userRole,
            @RequestHeader(value = "X-User-Identity", required = false) String userIdentity,
            @RequestParam(required = false) String query,
            @RequestParam(required = false) String filiere,
            @RequestParam(required = false) String semestre,
            @RequestParam(required = false, defaultValue = "false") boolean includeArchived,
            @RequestParam(required = false, defaultValue = "code_asc") String sortBy
    ) {
        accessControl.requireNotStudent(userRole, "les matières");
        UserRole role = accessControl.resolveRole(userRole);
        List<Subject> subjects = subjectService.getAllSubjects(query, filiere, semestre, includeArchived, sortBy);
        if (role == UserRole.ENSEIGNANT && userIdentity != null && !userIdentity.isBlank()) {
            subjects = subjectService.filterSubjectsForTeacher(subjects, userIdentity);
        }
        return ResponseEntity.ok(subjects);
    }

    @GetMapping("/{id}")
    public ResponseEntity<Subject> getById(
            @RequestHeader(value = "X-User-Role", required = false) String userRole,
            @PathVariable String id
    ) {
        accessControl.requireNotStudent(userRole, "une matière");
        return ResponseEntity.ok(subjectService.getById(id));
    }

    @PostMapping
    public ResponseEntity<Subject> createSubject(
            @RequestHeader(value = "X-User-Role", required = false) String userRole,
            @Valid @RequestBody Subject subject
    ) {
        accessControl.requireAdmin(userRole, "créer une matière");
        return ResponseEntity.status(HttpStatus.CREATED).body(subjectService.createSubject(subject));
    }

    @PutMapping("/{id}")
    public ResponseEntity<Subject> updateSubject(
            @RequestHeader(value = "X-User-Role", required = false) String userRole,
            @PathVariable String id,
            @Valid @RequestBody Subject subject
    ) {
        accessControl.requireAdmin(userRole, "modifier une matière");
        return ResponseEntity.ok(subjectService.updateSubject(id, subject));
    }

    @DeleteMapping("/{id}")
    public ResponseEntity<Void> deleteSubject(
            @RequestHeader(value = "X-User-Role", required = false) String userRole,
            @PathVariable String id
    ) {
        accessControl.requireAdmin(userRole, "supprimer une matière");
        subjectService.deleteSubject(id);
        return ResponseEntity.noContent().build();
    }
}
