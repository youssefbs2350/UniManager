package tn.projet.notes;
public interface NoteRepo extends org.springframework.data.mongodb.repository.MongoRepository<Note, String> {
  java.util.List<Note> findByEtudiantId(String id);
}
