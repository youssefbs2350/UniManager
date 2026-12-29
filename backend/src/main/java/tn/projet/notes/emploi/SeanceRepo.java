package tn.projet.notes.emploi;

import java.util.List;
import org.springframework.data.mongodb.repository.MongoRepository;

public interface SeanceRepo extends MongoRepository<Seance, String> {
  List<Seance> findByEnseignantIdAndJourOrderByHeureAsc(String enseignantId, String jour);
  List<Seance> findByEnseignantIdOrderByJourAscHeureAsc(String enseignantId);
  long countByEnseignantId(String enseignantId);
}
