package com.unimanager.backend.service;

import com.unimanager.backend.model.*;
import com.unimanager.backend.repository.*;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.time.LocalDate;
import java.util.List;
import java.util.Map;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class ScheduleSessionServiceTest {

    @Mock
    private ScheduleSessionMongoRepository sessionRepo;
    @Mock
    private SubjectMongoRepository subjectRepo;
    @Mock
    private RoomMongoRepository roomRepo;
    @Mock
    private CourseMongoRepository courseRepo;
    @Mock
    private StudentMongoRepository studentRepo;
    @Mock
    private TeacherMongoRepository teacherRepo;

    private ScheduleSessionService service;
    private Subject subject;
    private Room room;

    @BeforeEach
    void setUp() {
        service = new ScheduleSessionService(sessionRepo, subjectRepo, roomRepo, courseRepo, studentRepo, teacherRepo);

        subject = new Subject();
        subject.setId("sub_gl301");
        subject.setCode("GL301");
        subject.setLibelle("Architecture Microservices");
        subject.setFiliere("Génie Logiciel");

        room = new Room();
        room.setId("room_a101");
        room.setCode("A101");
        room.setNom("Salle A101");
        room.setBatiment("Bâtiment A");
        room.setCapacite(40);
        room.setDisponible(true);
    }

    @Test
    void shouldRejectWhenEndTimeNotAfterStartTime() {
        ScheduleSession session = new ScheduleSession();
        session.setMatiereId("sub_gl301");
        session.setSalleId("room_a101");
        session.setClasse("L3-GL-A");
        session.setEnseignantNom("Dr. Nadia Benjelloun");
        session.setDate(LocalDate.of(2026, 12, 16));
        session.setHeureDebut("10:30");
        session.setHeureFin("09:30");

        IllegalArgumentException ex = assertThrows(IllegalArgumentException.class, () -> service.createSession(session));
        assertTrue(ex.getMessage().contains("postérieure"));
    }

    @Test
    void shouldDetectRoomConflictOnSameDateAndOverlappingSlot() {
        LocalDate date = LocalDate.of(2026, 12, 16);

        ScheduleSession existing = new ScheduleSession();
        existing.setId("ses_1");
        existing.setMatiereId("sub_gl301");
        existing.setMatiereLibelle("Architecture Microservices");
        existing.setSalleId("room_a101");
        existing.setSalleNom("Salle A101");
        existing.setClasse("M1-DS");
        existing.setGroupe("Classe entière");
        existing.setEnseignantNom("Pr. Karim Idrissi");
        existing.setDate(date);
        existing.setHeureDebut("08:30");
        existing.setHeureFin("10:30");
        existing.setStatut(SessionStatus.confirmee);

        when(subjectRepo.findById("sub_gl301")).thenReturn(Optional.of(subject));
        when(roomRepo.findById("room_a101")).thenReturn(Optional.of(room));
        when(sessionRepo.findByDate(date)).thenReturn(List.of(existing));

        ScheduleSession candidate = new ScheduleSession();
        candidate.setMatiereId("sub_gl301");
        candidate.setSalleId("room_a101");
        candidate.setClasse("L3-GL-A");
        candidate.setGroupe("Classe entière");
        candidate.setEnseignantNom("Dr. Nadia Benjelloun");
        candidate.setDate(date);
        candidate.setHeureDebut("09:30");
        candidate.setHeureFin("11:30");

        IllegalArgumentException ex = assertThrows(IllegalArgumentException.class, () -> service.createSession(candidate));
        assertTrue(ex.getMessage().contains("Conflit de salle"));
    }

    @Test
    void shouldAllowDifferentGroupsInDifferentRoomsAtSameTime() {
        LocalDate date = LocalDate.of(2026, 12, 16);

        Room room2 = new Room();
        room2.setId("room_info1");
        room2.setCode("INFO-01");
        room2.setNom("Labo Info 01");
        room2.setDisponible(true);

        ScheduleSession existing = new ScheduleSession();
        existing.setId("ses_1");
        existing.setMatiereId("sub_gl301");
        existing.setSalleId("room_a101");
        existing.setSalleNom("Salle A101");
        existing.setClasse("L3-GL-A");
        existing.setGroupe("Groupe 1");
        existing.setEnseignantNom("Dr. Nadia Benjelloun");
        existing.setDate(date);
        existing.setHeureDebut("08:30");
        existing.setHeureFin("10:30");
        existing.setStatut(SessionStatus.confirmee);

        when(subjectRepo.findById("sub_gl301")).thenReturn(Optional.of(subject));
        when(roomRepo.findById("room_info1")).thenReturn(Optional.of(room2));
        when(sessionRepo.findByDate(date)).thenReturn(List.of(existing));
        when(sessionRepo.save(any(ScheduleSession.class))).thenAnswer(inv -> inv.getArgument(0));

        ScheduleSession candidate = new ScheduleSession();
        candidate.setMatiereId("sub_gl301");
        candidate.setSalleId("room_info1");
        candidate.setClasse("L3-GL-A");
        candidate.setGroupe("Groupe 2");
        candidate.setEnseignantNom("Pr. Youssef El Fassi");
        candidate.setDate(date);
        candidate.setHeureDebut("08:30");
        candidate.setHeureFin("10:30");

        ScheduleSession saved = service.createSession(candidate);
        assertNotNull(saved.getId());
        assertEquals("Labo Info 01", saved.getSalleNom());
    }

    @Test
    void shouldGenerateConflictFreeAssistedSchedule() {
        LocalDate start = LocalDate.of(2026, 12, 14);
        LocalDate end = LocalDate.of(2026, 12, 18);

        Course course = new Course();
        course.setId("crs_1");
        course.setMatiereId("sub_gl301");
        course.setMatiereCode("GL301");
        course.setMatiereLibelle("Architecture Microservices");
        course.setClasse("L3-GL-A");
        course.setGroupe("Classe entière");
        course.setEnseignantNom("Dr. Nadia Benjelloun");
        course.setStatut(CourseStatus.en_cours);

        when(courseRepo.findAll()).thenReturn(List.of(course));
        when(roomRepo.findAll()).thenReturn(List.of(room));
        when(sessionRepo.findByDateBetween(start, end)).thenReturn(List.of());

        Map<String, Object> result = service.generateAssistedSchedule(Map.of(
                "startDate", start.toString(),
                "endDate", end.toString(),
                "dryRun", true
        ));

        assertEquals(1, result.get("generatedCount"));
        assertEquals(0, result.get("unplacedCount"));
    }

    @Test
    void shouldComputeRoomsHourlyAvailabilityAndExportPdfAndCsv() {
        LocalDate date = LocalDate.of(2026, 12, 30);

        ScheduleSession occupied = new ScheduleSession();
        occupied.setId("ses_occ");
        occupied.setMatiereId("sub_gl301");
        occupied.setMatiereCode("GL301");
        occupied.setMatiereLibelle("Architecture Microservices");
        occupied.setSalleId("room_a101");
        occupied.setSalleNom("Salle A101");
        occupied.setClasse("L3-GL-A");
        occupied.setGroupe("Classe entière");
        occupied.setEnseignantNom("Dr. Nadia Benjelloun");
        occupied.setDate(date);
        occupied.setHeureDebut("08:30");
        occupied.setHeureFin("10:30");
        occupied.setStatut(SessionStatus.confirmee);

        when(roomRepo.findAll()).thenReturn(List.of(room));
        when(sessionRepo.findByDate(date)).thenReturn(List.of(occupied));

        Map<String, Object> availability = service.getRoomsHourlyAvailability(date, "08:30", "10:30");
        @SuppressWarnings("unchecked")
        List<Map<String, Object>> roomsList = (List<Map<String, Object>>) availability.get("rooms");
        assertEquals(1, roomsList.size());
        assertEquals("OCCUPEE", roomsList.get(0).get("selectedStatus"));

        TimetableExportService exportService = new TimetableExportService();
        byte[] pdfBytes = exportService.generatePdf("Classe", "L3-GL-A", date, date.plusDays(4), List.of(occupied));
        assertTrue(pdfBytes.length > 500);
        byte[] csvBytes = exportService.generateCsv(List.of(occupied));
        String csvText = new String(csvBytes);
        assertTrue(csvText.contains("GL301"));
        assertTrue(csvText.contains("L3-GL-A"));
    }

    @Test
    void shouldDetectTeacherUnavailabilityFromTeacherModule() {
        LocalDate friday = LocalDate.of(2026, 12, 18); // Friday -> Vendredi
        Teacher teacher = new Teacher();
        teacher.setId("tch_01");
        teacher.setMatricule("ENS_GL_PERM_0001");
        teacher.setPrenom("Nadia");
        teacher.setNom("Ben Salem");
        teacher.setStatut(TeacherStatus.actif);
        teacher.setAvailabilities(Map.of("Vendredi_14:00-16:00", AvailabilityState.indisponible));

        when(teacherRepo.findByArchivedFalse()).thenReturn(List.of(teacher));
        when(sessionRepo.findByDate(friday)).thenReturn(List.of());

        ScheduleSession candidate = new ScheduleSession();
        candidate.setMatiereId("sub_gl301");
        candidate.setSalleId("room_a101");
        candidate.setClasse("L3-GL-A");
        candidate.setEnseignantNom("Dr. Nadia Ben Salem");
        candidate.setDate(friday);
        candidate.setHeureDebut("14:00");
        candidate.setHeureFin("16:00");

        Map<String, Object> report = service.checkConflicts(candidate, null);
        assertTrue(Boolean.TRUE.equals(report.get("hasConflict")));
        @SuppressWarnings("unchecked")
        List<Map<String, Object>> teacherConflicts = (List<Map<String, Object>>) report.get("teacherConflicts");
        assertEquals(1, teacherConflicts.size());
        assertEquals("ENSEIGNANT_DISPONIBILITE", teacherConflicts.get(0).get("type"));
    }
}
