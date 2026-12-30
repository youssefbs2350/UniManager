package com.unimanager.backend.repository;

import com.unimanager.backend.model.ScheduleSession;
import org.springframework.data.mongodb.repository.MongoRepository;
import org.springframework.stereotype.Repository;

import java.time.LocalDate;
import java.util.List;

@Repository
public interface ScheduleSessionMongoRepository extends MongoRepository<ScheduleSession, String> {
    List<ScheduleSession> findByDate(LocalDate date);
    List<ScheduleSession> findByDateBetween(LocalDate startDate, LocalDate endDate);
    List<ScheduleSession> findBySalleIdAndDate(String salleId, LocalDate date);
    List<ScheduleSession> findByClasseIgnoreCaseAndDate(String classe, LocalDate date);
    List<ScheduleSession> findByMatiereId(String matiereId);
    List<ScheduleSession> findBySalleId(String salleId);
}
