package com.unimanager.backend.repository;

import com.unimanager.backend.model.NoteRecord;
import org.springframework.data.mongodb.repository.MongoRepository;
import org.springframework.stereotype.Repository;

import java.util.List;

@Repository
public interface NoteMongoRepository extends MongoRepository<NoteRecord, String> {
    List<NoteRecord> findByStudentId(String studentId);
    List<NoteRecord> findByClasse(String classe);
}
