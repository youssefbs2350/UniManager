package tn.projet.notes;

import java.util.List;
import org.springframework.data.mongodb.repository.MongoRepository;

public interface MatiereRepo extends MongoRepository<Matiere, String> {
  List<Matiere> findByEnseignantIdAndClasseOrderByNomAsc(String enseignantId, String classe);
  List<Matiere> findByEnseignantIdOrderByClasseAscNomAsc(String enseignantId);
  List<Matiere> findByClasseAndNomIgnoreCase(String classe, String nom);
}
