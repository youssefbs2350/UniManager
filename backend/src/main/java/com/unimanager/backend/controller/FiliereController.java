package com.unimanager.backend.controller;

import com.unimanager.backend.model.Filiere;
import com.unimanager.backend.service.FiliereService;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/filieres")
@CrossOrigin(origins = "*")
public class FiliereController {

    private final FiliereService filiereService;

    public FiliereController(FiliereService filiereService) {
        this.filiereService = filiereService;
    }

    @GetMapping
    public ResponseEntity<List<Filiere>> getAllFilieres() {
        return ResponseEntity.ok(filiereService.getAllFilieres());
    }

    @PostMapping
    public ResponseEntity<Filiere> createFiliere(@Valid @RequestBody Filiere filiere, Authentication auth) {
        String actor = auth != null ? auth.getName() : "system";
        return ResponseEntity.status(HttpStatus.CREATED).body(filiereService.createFiliere(filiere, actor));
    }

    @PutMapping("/{id}")
    public ResponseEntity<Filiere> updateFiliere(
            @PathVariable String id,
            @Valid @RequestBody Filiere filiere,
            Authentication auth
    ) {
        String actor = auth != null ? auth.getName() : "system";
        return ResponseEntity.ok(filiereService.updateFiliere(id, filiere, actor));
    }

    @DeleteMapping("/{id}")
    public ResponseEntity<Void> deleteFiliere(@PathVariable String id, Authentication auth) {
        String actor = auth != null ? auth.getName() : "system";
        filiereService.deleteFiliere(id, actor);
        return ResponseEntity.noContent().build();
    }
}
