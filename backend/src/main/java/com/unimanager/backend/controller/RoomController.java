package com.unimanager.backend.controller;

import com.unimanager.backend.config.ForbiddenActionException;
import com.unimanager.backend.model.Room;
import com.unimanager.backend.model.RoomType;
import com.unimanager.backend.model.UserRole;
import com.unimanager.backend.service.Module3AccessControl;
import com.unimanager.backend.service.RoomService;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/rooms")
@CrossOrigin(origins = "*")
public class RoomController {

    private final RoomService roomService;
    private final Module3AccessControl accessControl;

    public RoomController(RoomService roomService, Module3AccessControl accessControl) {
        this.roomService = roomService;
        this.accessControl = accessControl;
    }

    @GetMapping
    public ResponseEntity<List<Room>> getAllRooms(
            @RequestHeader(value = "X-User-Role", required = false) String userRole,
            @RequestParam(required = false) String query,
            @RequestParam(required = false) RoomType type,
            @RequestParam(required = false) String batiment,
            @RequestParam(required = false, defaultValue = "false") boolean includeArchived
    ) {
        UserRole role = accessControl.resolveRole(userRole);
        if (role == UserRole.ETUDIANT) {
            throw new ForbiddenActionException(
                    "Accès refusé (ETUDIANT) : consultation des salles non autorisée.");
        }
        return ResponseEntity.ok(roomService.getAllRooms(query, type, batiment, includeArchived));
    }

    @GetMapping("/{id}")
    public ResponseEntity<Room> getById(
            @RequestHeader(value = "X-User-Role", required = false) String userRole,
            @PathVariable String id
    ) {
        UserRole role = accessControl.resolveRole(userRole);
        if (role == UserRole.ETUDIANT) {
            throw new ForbiddenActionException(
                    "Accès refusé (ETUDIANT) : consultation d'une salle non autorisée.");
        }
        return ResponseEntity.ok(roomService.getById(id));
    }

    @PostMapping
    public ResponseEntity<Room> createRoom(
            @RequestHeader(value = "X-User-Role", required = false) String userRole,
            @Valid @RequestBody Room room
    ) {
        accessControl.requireAdmin(userRole, "créer une salle");
        return ResponseEntity.status(HttpStatus.CREATED).body(roomService.createRoom(room));
    }

    @PutMapping("/{id}")
    public ResponseEntity<Room> updateRoom(
            @RequestHeader(value = "X-User-Role", required = false) String userRole,
            @PathVariable String id,
            @Valid @RequestBody Room room
    ) {
        accessControl.requireAdmin(userRole, "modifier une salle");
        return ResponseEntity.ok(roomService.updateRoom(id, room));
    }

    @DeleteMapping("/{id}")
    public ResponseEntity<Void> deleteRoom(
            @RequestHeader(value = "X-User-Role", required = false) String userRole,
            @PathVariable String id
    ) {
        accessControl.requireAdmin(userRole, "supprimer une salle");
        roomService.deleteRoom(id);
        return ResponseEntity.noContent().build();
    }
}
