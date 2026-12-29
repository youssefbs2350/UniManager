package com.unimanager.backend.controller;

import com.unimanager.backend.dto.ActionRequest;
import com.unimanager.backend.dto.ReclamationCreateRequest;
import com.unimanager.backend.dto.ReponseRequest;
import com.unimanager.backend.model.*;
import com.unimanager.backend.service.ReclamationService;
import jakarta.validation.Valid;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.time.Instant;
import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/reclamations")
@CrossOrigin(origins = "*")
public class ReclamationController {
    private final ReclamationService service;

    public ReclamationController(ReclamationService service) {
        this.service = service;
    }

    @PostMapping
    public ResponseEntity<Reclamation> create(
            @Valid @RequestBody ReclamationCreateRequest request,
            @RequestHeader("X-User-Id") String userId,
            @RequestHeader(value = "X-User-Role", defaultValue = "ETUDIANT") String role,
            @RequestHeader(value = "X-User-Name", defaultValue = "") String name) {
        return ResponseEntity.status(HttpStatus.CREATED).body(service.create(request, userId, role, name));
    }

    @GetMapping
    public ResponseEntity<List<Reclamation>> search(
            @RequestHeader("X-User-Id") String userId,
            @RequestHeader(value = "X-User-Role", defaultValue = "ETUDIANT") String role,
            @RequestParam(required = false) String query,
            @RequestParam(required = false) ReclamationStatus status,
            @RequestParam(required = false) ReclamationCategory category,
            @RequestParam(required = false) ReclamationPriority priority,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE_TIME) Instant from,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE_TIME) Instant to) {
        return ResponseEntity.ok(service.search(userId, role, query, status, category, priority, from, to));
    }

    @GetMapping("/{id}")
    public ResponseEntity<Reclamation> get(@PathVariable String id,
            @RequestHeader("X-User-Id") String userId,
            @RequestHeader(value = "X-User-Role", defaultValue = "ETUDIANT") String role) {
        return ResponseEntity.ok(service.get(id, userId, role));
    }

    @PutMapping("/{id}")
    public ResponseEntity<Reclamation> update(@PathVariable String id,
            @Valid @RequestBody ReclamationCreateRequest request,
            @RequestHeader("X-User-Id") String userId,
            @RequestHeader(value = "X-User-Role", defaultValue = "ETUDIANT") String role,
            @RequestHeader(value = "X-User-Name", defaultValue = "") String name) {
        return ResponseEntity.ok(service.update(id, request, userId, role, name));
    }

    @PatchMapping("/{id}/cancel")
    public ResponseEntity<Reclamation> cancel(@PathVariable String id,
            @RequestBody(required = false) ActionRequest request,
            @RequestHeader("X-User-Id") String userId,
            @RequestHeader(value = "X-User-Role", defaultValue = "ETUDIANT") String role,
            @RequestHeader(value = "X-User-Name", defaultValue = "") String name) {
        String justification = request != null ? request.justification() : null;
        return ResponseEntity.ok(service.cancel(id, justification, userId, role, name));
    }

    @PatchMapping("/{id}/assign")
    public ResponseEntity<Reclamation> assign(@PathVariable String id, @RequestBody ActionRequest request,
            @RequestHeader("X-User-Id") String userId,
            @RequestHeader(value = "X-User-Role", defaultValue = "ETUDIANT") String role,
            @RequestHeader(value = "X-User-Name", defaultValue = "") String name) {
        return ResponseEntity.ok(service.assign(id, request, userId, role, name));
    }

    @PatchMapping("/{id}/priority")
    public ResponseEntity<Reclamation> priority(@PathVariable String id, @RequestBody ActionRequest request,
            @RequestHeader("X-User-Id") String userId,
            @RequestHeader(value = "X-User-Role", defaultValue = "ETUDIANT") String role,
            @RequestHeader(value = "X-User-Name", defaultValue = "") String name) {
        return ResponseEntity.ok(service.priority(id, request, userId, role, name));
    }

    @PatchMapping("/{id}/status")
    public ResponseEntity<Reclamation> status(@PathVariable String id, @RequestBody ActionRequest request,
            @RequestHeader("X-User-Id") String userId,
            @RequestHeader(value = "X-User-Role", defaultValue = "ETUDIANT") String role,
            @RequestHeader(value = "X-User-Name", defaultValue = "") String name) {
        return ResponseEntity.ok(service.changeStatus(id, request, userId, role, name));
    }

    @PostMapping("/{id}/responses")
    public ResponseEntity<ReponseReclamation> respond(@PathVariable String id,
            @Valid @RequestBody ReponseRequest request,
            @RequestHeader("X-User-Id") String userId,
            @RequestHeader(value = "X-User-Role", defaultValue = "ETUDIANT") String role,
            @RequestHeader(value = "X-User-Name", defaultValue = "") String name) {
        return ResponseEntity.ok(service.respond(id, request, userId, role, name));
    }

    @PostMapping("/{id}/request-information")
    public ResponseEntity<ReponseReclamation> requestInformation(@PathVariable String id,
            @Valid @RequestBody ReponseRequest request,
            @RequestHeader("X-User-Id") String userId,
            @RequestHeader(value = "X-User-Role", defaultValue = "ETUDIANT") String role,
            @RequestHeader(value = "X-User-Name", defaultValue = "") String name) {
        return ResponseEntity.ok(service.requestInformation(id, request, userId, role, name));
    }

    @GetMapping("/{id}/responses")
    public ResponseEntity<List<ReponseReclamation>> responses(@PathVariable String id,
            @RequestHeader("X-User-Id") String userId,
            @RequestHeader(value = "X-User-Role", defaultValue = "ETUDIANT") String role) {
        return ResponseEntity.ok(service.responses(id, userId, role));
    }

    @GetMapping("/{id}/history")
    public ResponseEntity<List<HistoriqueReclamation>> history(@PathVariable String id,
            @RequestHeader("X-User-Id") String userId,
            @RequestHeader(value = "X-User-Role", defaultValue = "ETUDIANT") String role) {
        return ResponseEntity.ok(service.history(id, userId, role));
    }

    @GetMapping("/stats")
    public ResponseEntity<Map<String, Object>> stats(
            @RequestHeader("X-User-Id") String userId,
            @RequestHeader(value = "X-User-Role", defaultValue = "ETUDIANT") String role) {
        return ResponseEntity.ok(service.stats(userId, role));
    }

    @GetMapping("/notifications")
    public ResponseEntity<List<NotificationReclamation>> notifications(
            @RequestHeader("X-User-Id") String userId) {
        return ResponseEntity.ok(service.notifications(userId));
    }

    @PatchMapping("/notifications/{notificationId}/read")
    public ResponseEntity<NotificationReclamation> readNotification(
            @PathVariable String notificationId,
            @RequestHeader("X-User-Id") String userId) {
        return ResponseEntity.ok(service.readNotification(notificationId, userId));
    }
}
