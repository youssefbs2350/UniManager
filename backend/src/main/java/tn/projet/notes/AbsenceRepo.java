package tn.projet.notes;
public interface AbsenceRepo extends org.springframework.data.mongodb.repository.MongoRepository<Absence, String> {
  java.util.List<Absence> findByEtudiantId(String id);
}
