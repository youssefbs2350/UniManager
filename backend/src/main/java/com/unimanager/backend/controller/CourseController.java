package com.unimanager.backend.controller;

import com.unimanager.backend.model.Course;
import com.unimanager.backend.model.UserRole;
import com.unimanager.backend.service.CourseService;
import com.unimanager.backend.service.Module3AccessControl;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/courses")
@CrossOrigin(origins = "*")
public class CourseController {

    private final CourseService courseService;
    private final Module3AccessControl accessControl;

    public CourseController(CourseService courseService, Module3AccessControl accessControl) {
        this.courseService = courseService;
        this.accessControl = accessControl;
    }

    @GetMapping
    public ResponseEntity<List<Course>> getAllCourses(
            @RequestHeader(value = "X-User-Role", required = false) String userRole,
            @RequestHeader(value = "X-User-Identity", required = false) String userIdentity,
            @RequestParam(required = false) String query,
            @RequestParam(required = false) String classe,
            @RequestParam(required = false) String enseignant,
            @RequestParam(required = false) String filiere,
            @RequestParam(required = false, defaultValue = "false") boolean includeArchived
    ) {
        accessControl.requireNotStudent(userRole, "les cours et affectations");
        UserRole role = accessControl.resolveRole(userRole);
        String effectiveTeacher = (role == UserRole.ENSEIGNANT && userIdentity != null && !userIdentity.isBlank())
                ? userIdentity.trim()
                : enseignant;
        return ResponseEntity.ok(courseService.getAllCourses(query, classe, effectiveTeacher, filiere, includeArchived));
    }

    @GetMapping("/{id}")
    public ResponseEntity<Course> getById(
            @RequestHeader(value = "X-User-Role", required = false) String userRole,
            @PathVariable String id
    ) {
        accessControl.requireNotStudent(userRole, "un cours");
        return ResponseEntity.ok(courseService.getById(id));
    }

    @PostMapping
    public ResponseEntity<Course> createCourse(
            @RequestHeader(value = "X-User-Role", required = false) String userRole,
            @Valid @RequestBody Course course
    ) {
        accessControl.requireScheduleManager(userRole, "créer un cours");
        return ResponseEntity.status(HttpStatus.CREATED).body(courseService.createCourse(course));
    }

    @PutMapping("/{id}")
    public ResponseEntity<Course> updateCourse(
            @RequestHeader(value = "X-User-Role", required = false) String userRole,
            @PathVariable String id,
            @Valid @RequestBody Course course
    ) {
        accessControl.requireScheduleManager(userRole, "modifier un cours");
        return ResponseEntity.ok(courseService.updateCourse(id, course));
    }

    @DeleteMapping("/{id}")
    public ResponseEntity<Void> deleteCourse(
            @RequestHeader(value = "X-User-Role", required = false) String userRole,
            @PathVariable String id
    ) {
        accessControl.requireScheduleManager(userRole, "supprimer un cours");
        courseService.deleteCourse(id);
        return ResponseEntity.noContent().build();
    }
}
