package com.unimanager.backend.repository;

import com.unimanager.backend.model.Course;
import org.springframework.data.mongodb.repository.MongoRepository;
import org.springframework.stereotype.Repository;

import java.util.List;

@Repository
public interface CourseMongoRepository extends MongoRepository<Course, String> {
    List<Course> findByMatiereId(String matiereId);
    List<Course> findByClasseIgnoreCase(String classe);
    List<Course> findByEnseignantNomIgnoreCase(String enseignantNom);
}
