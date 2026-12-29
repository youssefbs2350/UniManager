package tn.projet.notes;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

import java.util.List;
import java.util.Optional;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;
import tn.projet.notes.auth.AuthInterceptor;
import tn.projet.notes.auth.AuthService;
import tn.projet.notes.auth.CurrentUser;
import tn.projet.notes.emploi.EmploiController;
import tn.projet.notes.emploi.Seance;
import tn.projet.notes.emploi.SeanceRepo;

class TeacherIsolationTests {
  private EtudiantRepo etudiants;
  private MatiereRepo matieres;
  private NoteRepo notes;
  private AbsenceRepo absences;
  private SeanceRepo seances;
  private AuthService authService;
  private MockMvc mvc;

  private final CurrentUser karim = new CurrentUser("p1", "Karim Ben Salem", "prof@ecole.tn", List.of("DSI 3.1", "DSI 3.2"));
  private final CurrentUser nadia = new CurrentUser("p2", "Nadia Mansouri", "nadia@ecole.tn", List.of("DSI 3.3"));

  private final Etudiant amine = new Etudiant("e31", "Amine Ben Ali", "DSI 3.1");
  private final Etudiant ines = new Etudiant("e33", "Ines Bouaziz", "DSI 3.3");

  @BeforeEach
  void setup() {
    etudiants = mock(EtudiantRepo.class);
    matieres = mock(MatiereRepo.class);
    notes = mock(NoteRepo.class);
    absences = mock(AbsenceRepo.class);
    seances = mock(SeanceRepo.class);
    authService = mock(AuthService.class);

    AccessControl access = new AccessControl(etudiants, matieres);

    mvc = MockMvcBuilders.standaloneSetup(
            new EtudiantController(etudiants, access),
            new MatiereController(matieres, access),
            new NoteController(notes, access),
            new AbsenceController(absences, access),
            new AiController(notes, absences, access),
            new EmploiController(seances, absences, access))
        .setControllerAdvice(new GlobalExceptionHandler())
        .addInterceptors(new AuthInterceptor(authService))
        .build();

    when(authService.resolveUser("tok-karim")).thenReturn(Optional.of(karim));
    when(authService.resolveUser("tok-nadia")).thenReturn(Optional.of(nadia));
    when(etudiants.findById("e31")).thenReturn(Optional.of(amine));
    when(etudiants.findById("e33")).thenReturn(Optional.of(ines));
    when(notes.save(any(Note.class))).thenAnswer(inv -> inv.getArgument(0));
    when(absences.save(any(Absence.class))).thenAnswer(inv -> inv.getArgument(0));
  }

  @Test
  void unauthenticatedRequestReturns401() throws Exception {
    mvc.perform(get("/api/classes"))
        .andExpect(status().isUnauthorized())
        .andExpect(jsonPath("$.message").exists());
  }

  @Test
  void karimCannotReadOtherTeachersClassOrMatieres() throws Exception {
    mvc.perform(get("/api/etudiants").param("classe", "DSI 3.3")
            .header("Authorization", "Bearer tok-karim"))
        .andExpect(status().isForbidden());

    mvc.perform(get("/api/matieres").param("classe", "DSI 3.3")
            .header("Authorization", "Bearer tok-karim"))
        .andExpect(status().isForbidden());
  }

  @Test
  void karimCannotAccessOtherTeachersStudentNotesAbsencesOrAi() throws Exception {
    mvc.perform(get("/api/notes").param("etudiantId", "e33")
            .header("Authorization", "Bearer tok-karim"))
        .andExpect(status().isForbidden());

    mvc.perform(post("/api/notes")
            .header("Authorization", "Bearer tok-karim")
            .contentType(MediaType.APPLICATION_JSON)
            .content("{\"etudiantId\":\"e33\",\"matiere\":\"Réseaux Informatiques\",\"valeur\":14,\"coefficient\":2}"))
        .andExpect(status().isForbidden());

    mvc.perform(post("/api/absences")
            .header("Authorization", "Bearer tok-karim")
            .contentType(MediaType.APPLICATION_JSON)
            .content("{\"etudiantId\":\"e33\",\"matiere\":\"Réseaux Informatiques\",\"date\":\"2026-12-29\",\"justifiee\":false}"))
        .andExpect(status().isForbidden());

    mvc.perform(get("/api/ia/analyse/e33")
            .header("Authorization", "Bearer tok-karim"))
        .andExpect(status().isForbidden());
  }

  @Test
  void karimCannotModifyOrDeleteNadiasNoteEvenInSharedClass() throws Exception {
    Note nadiaNote = new Note("n2", "e31", "Réseaux Informatiques", 15.0, 2.0, "p2", "DS", "2026-12-01", "S1");
    Matiere nadiaMatiere = new Matiere("m2", "Réseaux Informatiques", 2.0, "DSI 3.1", "p2");
    when(notes.findById("n2")).thenReturn(Optional.of(nadiaNote));
    when(matieres.findByClasseAndNomIgnoreCase("DSI 3.1", "Réseaux Informatiques"))
        .thenReturn(List.of(nadiaMatiere));

    mvc.perform(put("/api/notes/n2")
            .header("Authorization", "Bearer tok-karim")
            .contentType(MediaType.APPLICATION_JSON)
            .content("{\"etudiantId\":\"e31\",\"matiere\":\"Réseaux Informatiques\",\"valeur\":10,\"coefficient\":2}"))
        .andExpect(status().isForbidden());

    mvc.perform(delete("/api/notes/n2")
            .header("Authorization", "Bearer tok-karim"))
        .andExpect(status().isForbidden());
  }

  @Test
  void karimCannotTakeAttendanceOnNadiasSeance() throws Exception {
    Seance s = new Seance("s2", "MARDI", "08:30 - 10:00", "Labo Réseau", "DSI 3.3", "Sécurité Web", "p2");
    when(seances.findById("s2")).thenReturn(Optional.of(s));

    mvc.perform(post("/api/emploi/appel")
            .header("Authorization", "Bearer tok-karim")
            .contentType(MediaType.APPLICATION_JSON)
            .content("{\"seanceId\":\"s2\",\"date\":\"2026-12-29\",\"absents\":[\"e33\"],\"justifiee\":false}"))
        .andExpect(status().isForbidden());
  }

  @Test
  void karimCanStillViewAndEditLegacyNoteAndAbsenceInHisClass() throws Exception {
    Note legacyNote = new Note("old1", "e31", "info", 12.0, 1.0, null, null, null, null);
    Absence legacyAbs = new Absence("old2", "e31", "MATH", "2026-12-17", false, null);
    when(notes.findByEtudiantId("e31")).thenReturn(List.of(legacyNote));
    when(notes.findById("old1")).thenReturn(Optional.of(legacyNote));
    when(absences.findByEtudiantId("e31")).thenReturn(List.of(legacyAbs));
    when(absences.findById("old2")).thenReturn(Optional.of(legacyAbs));
    when(matieres.findByClasseAndNomIgnoreCase("DSI 3.1", "info")).thenReturn(List.of());
    when(matieres.findByClasseAndNomIgnoreCase("DSI 3.1", "MATH")).thenReturn(List.of());

    mvc.perform(get("/api/notes").param("etudiantId", "e31")
            .header("Authorization", "Bearer tok-karim"))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$[0].matiere").value("info"));

    mvc.perform(put("/api/notes/old1")
            .header("Authorization", "Bearer tok-karim")
            .contentType(MediaType.APPLICATION_JSON)
            .content("{\"etudiantId\":\"e31\",\"matiere\":\"info\",\"valeur\":13.5,\"coefficient\":1.0,\"type\":\"DS\",\"date\":\"2026-12-29\",\"semestre\":\"S1\"}"))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.valeur").value(13.5));

    mvc.perform(get("/api/absences").param("etudiantId", "e31")
            .header("Authorization", "Bearer tok-karim"))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$[0].matiere").value("MATH"));

    mvc.perform(put("/api/absences/old2")
            .header("Authorization", "Bearer tok-karim")
            .contentType(MediaType.APPLICATION_JSON)
            .content("{\"etudiantId\":\"e31\",\"matiere\":\"MATH\",\"date\":\"2026-12-17\",\"justifiee\":true}"))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.justifiee").value(true));
  }
}
