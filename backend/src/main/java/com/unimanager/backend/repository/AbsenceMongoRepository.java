package com.unimanager.backend.repository;

import com.unimanager.backend.model.AbsenceRecord;
import org.springframework.data.mongodb.repository.MongoRepository;
import org.springframework.stereotype.Repository;

import java.time.LocalDate;
import java.util.List;

@Repository
public interface AbsenceMongoRepository extends MongoRepository<AbsenceRecord, String> {
    List<AbsenceRecord> findByStudentId(String studentId);
    List<AbsenceRecord> findByClasse(String classe);
    boolean existsByStudentIdAndMatiereNomIgnoreCaseAndDate(String studentId, String matiereNom, LocalDate date);
}
