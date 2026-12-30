package com.unimanager.backend.service;

import com.unimanager.backend.model.Room;
import com.unimanager.backend.model.RoomType;
import com.unimanager.backend.model.ScheduleSession;
import com.unimanager.backend.model.SessionStatus;
import com.unimanager.backend.repository.RoomMongoRepository;
import com.unimanager.backend.repository.ScheduleSessionMongoRepository;
import org.springframework.stereotype.Service;

import java.time.Instant;
import java.time.LocalDate;
import java.util.Comparator;
import java.util.List;
import java.util.UUID;

@Service
public class RoomService {

    private final RoomMongoRepository repository;
    private final ScheduleSessionMongoRepository sessionRepository;

    public RoomService(RoomMongoRepository repository, ScheduleSessionMongoRepository sessionRepository) {
        this.repository = repository;
        this.sessionRepository = sessionRepository;
    }

    public List<Room> getAllRooms(String query, RoomType type, String batiment, boolean includeArchived) {
        List<Room> rooms = repository.findAll();

        if (!includeArchived) {
            rooms = rooms.stream().filter(r -> !r.isArchived()).toList();
        }

        if (query != null && !query.isBlank()) {
            String q = query.trim().toLowerCase();
            rooms = rooms.stream().filter(r ->
                    (r.getCode() != null && r.getCode().toLowerCase().contains(q)) ||
                    (r.getNom() != null && r.getNom().toLowerCase().contains(q)) ||
                    (r.getBatiment() != null && r.getBatiment().toLowerCase().contains(q))
            ).toList();
        }

        if (type != null) {
            rooms = rooms.stream().filter(r -> r.getType() == type).toList();
        }

        if (batiment != null && !batiment.isBlank() && !"Tous".equalsIgnoreCase(batiment)) {
            rooms = rooms.stream().filter(r -> batiment.equalsIgnoreCase(r.getBatiment())).toList();
        }

        return rooms.stream()
                .sorted(Comparator.comparing(Room::getCode, String.CASE_INSENSITIVE_ORDER))
                .toList();
    }

    public Room getById(String id) {
        return repository.findById(id)
                .orElseThrow(() -> new IllegalArgumentException("Salle introuvable avec l'id : " + id));
    }

    public Room createRoom(Room room) {
        String cleanCode = room.getCode().trim().toUpperCase();
        if (repository.existsByCodeIgnoreCase(cleanCode)) {
            throw new IllegalArgumentException("Le code salle " + cleanCode + " existe déjà.");
        }
        if (room.getCapacite() <= 0) {
            throw new IllegalArgumentException("La capacité d'une salle doit être supérieure à 0.");
        }

        if (room.getId() == null || room.getId().isBlank()) {
            room.setId("room_" + UUID.randomUUID().toString().substring(0, 8));
        }
        room.setCode(cleanCode);
        room.setNom(room.getNom().trim());
        room.setBatiment(room.getBatiment().trim());
        if (room.getDateCreation() == null) {
            room.setDateCreation(Instant.now());
        }
        return repository.save(room);
    }

    public Room updateRoom(String id, Room updated) {
        Room existing = getById(id);
        String cleanCode = updated.getCode().trim().toUpperCase();
        if (repository.existsByCodeIgnoreCaseAndIdNot(cleanCode, id)) {
            throw new IllegalArgumentException("Le code salle " + cleanCode + " est déjà utilisé.");
        }
        if (updated.getCapacite() <= 0) {
            throw new IllegalArgumentException("La capacité d'une salle doit être supérieure à 0.");
        }

        List<ScheduleSession> linkedSessions = sessionRepository.findBySalleId(id);
        if (!updated.isDisponible()) {
            LocalDate today = LocalDate.now();
            long activeUpcoming = linkedSessions.stream()
                    .filter(s -> s.getStatut() != SessionStatus.annulee)
                    .filter(s -> s.getDate() != null && !s.getDate().isBefore(today))
                    .count();
            if (activeUpcoming > 0) {
                throw new IllegalArgumentException(
                        "Impossible de marquer la salle indisponible : " + activeUpcoming +
                        " séance(s) active(s) y sont planifiées. Annulez ou déplacez ces séances au préalable.");
            }
        }

        existing.setCode(cleanCode);
        existing.setNom(updated.getNom().trim());
        existing.setBatiment(updated.getBatiment().trim());
        existing.setType(updated.getType());
        existing.setCapacite(updated.getCapacite());
        existing.setEquipements(updated.getEquipements());
        existing.setDisponible(updated.isDisponible());
        existing.setArchived(updated.isArchived());

        Room saved = repository.save(existing);

        if (!linkedSessions.isEmpty()) {
            linkedSessions.forEach(s -> s.setSalleNom(saved.getNom()));
            sessionRepository.saveAll(linkedSessions);
        }

        return saved;
    }

    public void deleteRoom(String id) {
        if (!repository.existsById(id)) {
            throw new IllegalArgumentException("Salle introuvable avec l'id : " + id);
        }
        if (!sessionRepository.findBySalleId(id).isEmpty()) {
            throw new IllegalArgumentException("Impossible de supprimer cette salle : des séances y sont déjà planifiées.");
        }
        repository.deleteById(id);
    }
}
