package com.unimanager.backend.repository;

import com.unimanager.backend.model.Student;
import com.unimanager.backend.model.StudentStatus;
import com.unimanager.backend.model.StudentType;
import org.springframework.data.mongodb.repository.MongoRepository;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;

@Repository
public interface StudentMongoRepository extends MongoRepository<Student, String> {
    Optional<Student> findByMatriculeIgnoreCase(String matricule);
    boolean existsByMatriculeIgnoreCase(String matricule);
    boolean existsByMatriculeIgnoreCaseAndIdNot(String matricule, String id);

    boolean existsByEmailIgnoreCaseAndStatutNot(String email, StudentStatus excludedStatus);
    boolean existsByEmailIgnoreCaseAndStatutNotAndIdNot(String email, StudentStatus excludedStatus, String id);

    List<Student> findByStatut(StudentStatus statut);
    List<Student> findByStudentType(StudentType studentType);
    List<Student> findByArchivedFalse();
    List<Student> findByFiliere(String filiere);
    List<Student> findByClasse(String classe);

    long countByStatutAndArchivedFalse(StudentStatus statut);
    long countByArchivedFalse();
}
