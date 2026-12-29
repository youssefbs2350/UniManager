package tn.projet.notes;
import org.springframework.boot.*;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.context.annotation.Bean;

@SpringBootApplication
public class NotesApplication {
  public static void main(String[] args) { SpringApplication.run(NotesApplication.class, args); }

  // Données de démo, à remplacer par le module "étudiants" de l'équipe
  @Bean CommandLineRunner seed(EtudiantRepo repo) {
    return a -> {
      if (repo.count() > 0) return;
      for (String n : new String[]{"Amine Ben Ali", "Sarra Trabelsi", "Youssef Gharbi"}) repo.save(new Etudiant(null, n, "DSI 3.1"));
      for (String n : new String[]{"Mariem Jaziri", "Omar Khelifi"}) repo.save(new Etudiant(null, n, "DSI 3.2"));
    };
  }
}
