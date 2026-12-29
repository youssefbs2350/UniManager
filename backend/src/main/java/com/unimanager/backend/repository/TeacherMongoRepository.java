package com.unimanager.backend.repository;

import com.unimanager.backend.model.Teacher;
import com.unimanager.backend.model.TeacherContractType;
import com.unimanager.backend.model.TeacherStatus;
import org.springframework.data.mongodb.repository.MongoRepository;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;

@Repository
public interface TeacherMongoRepository extends MongoRepository<Teacher, String> {
    Optional<Teacher> findByMatriculeIgnoreCase(String matricule);
    boolean existsByMatriculeIgnoreCase(String matricule);
    boolean existsByMatriculeIgnoreCaseAndIdNot(String matricule, String id);

    boolean existsByEmailIgnoreCaseAndStatutNot(String email, TeacherStatus excludedStatus);
    boolean existsByEmailIgnoreCaseAndStatutNotAndIdNot(String email, TeacherStatus excludedStatus, String id);

    List<Teacher> findByArchivedFalse();
    List<Teacher> findByStatut(TeacherStatus statut);
    List<Teacher> findByContractType(TeacherContractType contractType);
    List<Teacher> findByDepartement(String departement);

    long countByArchivedFalse();
    long countByStatutAndArchivedFalse(TeacherStatus statut);
}
