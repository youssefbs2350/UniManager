package tn.projet.notes;
public interface EtudiantRepo extends org.springframework.data.mongodb.repository.MongoRepository<Etudiant, String> {
  java.util.List<Etudiant> findByClasse(String classe);
}
