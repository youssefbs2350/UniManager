package com.unimanager.backend.config;

import com.unimanager.backend.model.*;
import com.unimanager.backend.repository.CourseMongoRepository;
import com.unimanager.backend.repository.RoomMongoRepository;
import com.unimanager.backend.repository.ScheduleSessionMongoRepository;
import com.unimanager.backend.repository.SubjectMongoRepository;
import org.springframework.boot.CommandLineRunner;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

import java.time.DayOfWeek;
import java.time.LocalDate;
import java.util.List;

@Configuration
public class Module3DataInitializer {

    @Bean
    CommandLineRunner initModule3Database(
            SubjectMongoRepository subjectRepo,
            RoomMongoRepository roomRepo,
            CourseMongoRepository courseRepo,
            ScheduleSessionMongoRepository sessionRepo
    ) {
        return args -> {
            if (!subjectRepo.existsById("sub_gl303")) {
                Subject sub7 = new Subject();
                sub7.setId("sub_gl303");
                sub7.setCode("GL303");
                sub7.setLibelle("Tests Logiciels & Qualité");
                sub7.setVolumeHoraire(32);
                sub7.setCoefficient(2.5);
                sub7.setFiliere("Génie Logiciel");
                sub7.setNiveau("Licence 3 (L3)");
                sub7.setSemestre("S1");
                sub7.setDescription("Tests unitaires, intégration continue, couverture et audit qualité.");
                subjectRepo.save(sub7);
            }
            if (subjectRepo.count() == 1) {
                // Au cas où seul sub_gl303 aurait été inséré
                Subject sub1 = new Subject();
                sub1.setId("sub_gl301");
                sub1.setCode("GL301");
                sub1.setLibelle("Architecture Microservices & Spring");
                sub1.setVolumeHoraire(42);
                sub1.setCoefficient(3.0);
                sub1.setFiliere("Génie Logiciel");
                sub1.setNiveau("Licence 3 (L3)");
                sub1.setSemestre("S1");
                sub1.setDescription("Conception d'APIs RESTful, Spring Boot, MongoDB et conteneurisation.");

                Subject sub2 = new Subject();
                sub2.setId("sub_gl302");
                sub2.setCode("GL302");
                sub2.setLibelle("Développement Mobile Flutter");
                sub2.setVolumeHoraire(36);
                sub2.setCoefficient(3.0);
                sub2.setFiliere("Génie Logiciel");
                sub2.setNiveau("Licence 3 (L3)");
                sub2.setSemestre("S1");
                sub2.setDescription("Interfaces réactives Material 3, gestion d'état et intégration REST.");

                Subject sub3 = new Subject();
                sub3.setId("sub_iad401");
                sub3.setCode("IAD401");
                sub3.setLibelle("Machine Learning Avancé");
                sub3.setVolumeHoraire(48);
                sub3.setCoefficient(3.5);
                sub3.setFiliere("Intelligence Artificielle & Data");
                sub3.setNiveau("Mastère 1 (M1)");
                sub3.setSemestre("S1");
                sub3.setDescription("Apprentissage supervisé, réseaux neuronaux et évaluation de modèles.");

                Subject sub4 = new Subject();
                sub4.setId("sub_sri201");
                sub4.setCode("SRI201");
                sub4.setLibelle("Administration Systèmes Linux");
                sub4.setVolumeHoraire(30);
                sub4.setCoefficient(2.5);
                sub4.setFiliere("Systèmes & Réseaux Informatiques");
                sub4.setNiveau("Licence 2 (L2)");
                sub4.setSemestre("S1");
                sub4.setDescription("Services réseau, scripts Bash, virtualisation et sécurité système.");

                Subject sub5 = new Subject();
                sub5.setId("sub_cyb501");
                sub5.setCode("CYB501");
                sub5.setLibelle("Audit de Sécurité & Pentesting");
                sub5.setVolumeHoraire(40);
                sub5.setCoefficient(4.0);
                sub5.setFiliere("Cybersécurité");
                sub5.setNiveau("Mastère 2 (M2)");
                sub5.setSemestre("S1");
                sub5.setDescription("Tests d'intrusion, durcissement applicatif et conformité ISO 27001.");

                Subject sub6 = new Subject();
                sub6.setId("sub_msi401");
                sub6.setCode("MSI401");
                sub6.setLibelle("Gouvernance & Urbanisation SI");
                sub6.setVolumeHoraire(28);
                sub6.setCoefficient(2.0);
                sub6.setFiliere("Management des SI");
                sub6.setNiveau("Mastère 1 (M1)");
                sub6.setSemestre("S1");
                sub6.setDescription("Alignement stratégique IT, COBIT, ITIL et gestion de portefeuille projets.");

                subjectRepo.saveAll(List.of(sub1, sub2, sub3, sub4, sub5, sub6));
            }

            if (roomRepo.count() == 0) {
                Room r1 = new Room();
                r1.setId("room_a101");
                r1.setCode("A101");
                r1.setNom("Salle A101");
                r1.setBatiment("Bâtiment A");
                r1.setType(RoomType.salle_cours);
                r1.setCapacite(45);
                r1.setEquipements(List.of("Vidéoprojecteur", "Tableau Blanc", "Climatisation"));
                r1.setDisponible(true);

                Room r2 = new Room();
                r2.setId("room_info1");
                r2.setCode("INFO-01");
                r2.setNom("Labo Info 01");
                r2.setBatiment("Bloc Informatique");
                r2.setType(RoomType.labo_info);
                r2.setCapacite(30);
                r2.setEquipements(List.of("30 Postes Linux/Win", "Vidéoprojecteur", "Fibre 1Gbps"));
                r2.setDisponible(true);

                Room r3 = new Room();
                r3.setId("room_info2");
                r3.setCode("INFO-02");
                r3.setNom("Labo Réseaux & Sécurité");
                r3.setBatiment("Bloc Informatique");
                r3.setType(RoomType.labo_info);
                r3.setCapacite(25);
                r3.setEquipements(List.of("25 Postes", "Baie Cisco", "Switchs L3"));
                r3.setDisponible(true);

                Room r4 = new Room();
                r4.setId("room_amphi1");
                r4.setCode("AMPHI-A");
                r4.setNom("Amphithéâtre Ibn Khaldoun");
                r4.setBatiment("Bâtiment Central");
                r4.setType(RoomType.amphi);
                r4.setCapacite(180);
                r4.setEquipements(List.of("Double Écran", "Sonorisation", "Captation Vidéo"));
                r4.setDisponible(true);

                Room r5 = new Room();
                r5.setId("room_td204");
                r5.setCode("TD-204");
                r5.setNom("Salle TD 204");
                r5.setBatiment("Bâtiment B");
                r5.setType(RoomType.salle_td);
                r5.setCapacite(35);
                r5.setEquipements(List.of("Écran Interactif", "Tableau"));
                r5.setDisponible(true);

                roomRepo.saveAll(List.of(r1, r2, r3, r4, r5));
            }
            List<Room> extraRooms = List.of(
                    buildRoom("room_amphi2", "AMPHI-B", "Amphithéâtre Al-Khwarizmi", "Bâtiment Central", RoomType.amphi, 140, List.of("Double Écran", "Sonorisation")),
                    buildRoom("room_c01", "C01", "Salle Conférences C01", "Bâtiment Central", RoomType.salle_cours, 60, List.of("Vidéoprojecteur", "Visioconférence")),
                    buildRoom("room_a102", "A102", "Salle A102", "Bâtiment A", RoomType.salle_cours, 40, List.of("Vidéoprojecteur", "Tableau Blanc")),
                    buildRoom("room_a201", "A201", "Salle A201", "Bâtiment A", RoomType.salle_cours, 40, List.of("Écran Interactif", "Climatisation")),
                    buildRoom("room_td201", "TD-201", "Salle TD 201", "Bâtiment B", RoomType.salle_td, 35, List.of("Tableau Blanc", "Vidéoprojecteur")),
                    buildRoom("room_td202", "TD-202", "Salle TD 202", "Bâtiment B", RoomType.salle_td, 30, List.of("Tableau Blanc")),
                    buildRoom("room_info3", "INFO-03", "Labo IA & Big Data", "Bloc Informatique", RoomType.labo_info, 28, List.of("28 Postes GPU", "Fibre 1Gbps"))
            );
            for (Room er : extraRooms) {
                if (!roomRepo.existsById(er.getId())) {
                    roomRepo.save(er);
                }
            }

            if (courseRepo.count() == 0) {
                Course c1 = new Course();
                c1.setId("crs_01");
                c1.setMatiereId("sub_gl301");
                c1.setMatiereCode("GL301");
                c1.setMatiereLibelle("Architecture Microservices & Spring");
                c1.setClasse("L3-GL-A");
                c1.setGroupe("Classe entière");
                c1.setEnseignantId("ens_01");
                c1.setEnseignantNom("Dr. Nadia Benjelloun");
                c1.setFiliere("Génie Logiciel");
                c1.setAnneeUniversitaire("2026-2027");
                c1.setSemestre("S1");
                c1.setVolumeHorairePrevu(42);
                c1.setStatut(CourseStatus.en_cours);

                Course c2 = new Course();
                c2.setId("crs_02");
                c2.setMatiereId("sub_gl302");
                c2.setMatiereCode("GL302");
                c2.setMatiereLibelle("Développement Mobile Flutter");
                c2.setClasse("L3-GL-A");
                c2.setGroupe("Groupe 1");
                c2.setEnseignantId("ens_02");
                c2.setEnseignantNom("Pr. Youssef El Fassi");
                c2.setFiliere("Génie Logiciel");
                c2.setAnneeUniversitaire("2026-2027");
                c2.setSemestre("S1");
                c2.setVolumeHorairePrevu(36);
                c2.setStatut(CourseStatus.en_cours);

                Course c3 = new Course();
                c3.setId("crs_03");
                c3.setMatiereId("sub_iad401");
                c3.setMatiereCode("IAD401");
                c3.setMatiereLibelle("Machine Learning Avancé");
                c3.setClasse("M1-DS");
                c3.setGroupe("Classe entière");
                c3.setEnseignantId("ens_03");
                c3.setEnseignantNom("Pr. Karim Idrissi");
                c3.setFiliere("Intelligence Artificielle & Data");
                c3.setAnneeUniversitaire("2026-2027");
                c3.setSemestre("S1");
                c3.setVolumeHorairePrevu(48);
                c3.setStatut(CourseStatus.en_cours);

                Course c4 = new Course();
                c4.setId("crs_04");
                c4.setMatiereId("sub_sri201");
                c4.setMatiereCode("SRI201");
                c4.setMatiereLibelle("Administration Systèmes Linux");
                c4.setClasse("L2-SRI");
                c4.setGroupe("Classe entière");
                c4.setEnseignantId("ens_04");
                c4.setEnseignantNom("Ing. Hicham Berrada");
                c4.setFiliere("Systèmes & Réseaux Informatiques");
                c4.setAnneeUniversitaire("2026-2027");
                c4.setSemestre("S1");
                c4.setVolumeHorairePrevu(30);
                c4.setStatut(CourseStatus.en_cours);

                Course c5 = new Course();
                c5.setId("crs_05");
                c5.setMatiereId("sub_msi401");
                c5.setMatiereCode("MSI401");
                c5.setMatiereLibelle("Gouvernance & Urbanisation SI");
                c5.setClasse("M1-MSI");
                c5.setGroupe("Classe entière");
                c5.setEnseignantId("ens_05");
                c5.setEnseignantNom("Dr. Salma Alaoui");
                c5.setFiliere("Management des SI");
                c5.setAnneeUniversitaire("2026-2027");
                c5.setSemestre("S1");
                c5.setVolumeHorairePrevu(28);
                c5.setStatut(CourseStatus.planifie);

                courseRepo.saveAll(List.of(c1, c2, c3, c4, c5));
            }
            if (!courseRepo.existsById("crs_06")) {
                Course c6 = new Course();
                c6.setId("crs_06");
                c6.setMatiereId("sub_gl303");
                c6.setMatiereCode("GL303");
                c6.setMatiereLibelle("Tests Logiciels & Qualité");
                c6.setClasse("L3-GL-A");
                c6.setGroupe("Classe entière");
                c6.setEnseignantId("usr_02");
                c6.setEnseignantNom("Pr. Chaima Mansour");
                c6.setFiliere("Génie Logiciel");
                c6.setAnneeUniversitaire("2026-2027");
                c6.setSemestre("S1");
                c6.setVolumeHorairePrevu(32);
                c6.setStatut(CourseStatus.en_cours);
                courseRepo.save(c6);
            }

            if (sessionRepo.count() == 0) {
                LocalDate monday = LocalDate.now().with(DayOfWeek.MONDAY);

                ScheduleSession se1 = buildSession(
                        "ses_01", "crs_01", "sub_gl301", "GL301", "Architecture Microservices & Spring",
                        "L3-GL-A", "Classe entière", "ens_01", "Dr. Nadia Benjelloun",
                        "room_amphi1", "Amphithéâtre Ibn Khaldoun",
                        monday, "08:30", "10:30", SessionType.CM, SessionStatus.confirmee,
                        "Chapitre 1 : Pattern API Gateway & Discovery"
                );
                ScheduleSession se2 = buildSession(
                        "ses_02", "crs_02", "sub_gl302", "GL302", "Développement Mobile Flutter",
                        "L3-GL-A", "Groupe 1", "ens_02", "Pr. Youssef El Fassi",
                        "room_info1", "Labo Info 01",
                        monday, "10:45", "12:45", SessionType.TP, SessionStatus.confirmee,
                        "TP3 : Consommation d'API REST Spring Boot"
                );
                ScheduleSession se3 = buildSession(
                        "ses_03", "crs_03", "sub_iad401", "IAD401", "Machine Learning Avancé",
                        "M1-DS", "Classe entière", "ens_03", "Pr. Karim Idrissi",
                        "room_a101", "Salle A101",
                        monday.plusDays(1), "08:30", "10:30", SessionType.CM, SessionStatus.confirmee,
                        "Régression logistique & SVM"
                );
                ScheduleSession se4 = buildSession(
                        "ses_04", "crs_01", "sub_gl301", "GL301", "Architecture Microservices & Spring",
                        "L3-GL-A", "Classe entière", "ens_01", "Dr. Nadia Benjelloun",
                        "room_info1", "Labo Info 01",
                        monday.plusDays(2), "14:00", "16:00", SessionType.TP, SessionStatus.planifiee,
                        "Atelier Spring Data MongoDB"
                );
                ScheduleSession se5 = buildSession(
                        "ses_05", "crs_04", "sub_sri201", "SRI201", "Administration Systèmes Linux",
                        "L2-SRI", "Classe entière", "ens_04", "Ing. Hicham Berrada",
                        "room_info2", "Labo Réseaux & Sécurité",
                        monday.plusDays(3), "10:45", "12:45", SessionType.TP, SessionStatus.confirmee,
                        "Configuration pare-feu & VLAN"
                );
                ScheduleSession se6 = buildSession(
                        "ses_06", "crs_05", "sub_msi401", "MSI401", "Gouvernance & Urbanisation SI",
                        "M1-MSI", "Classe entière", "ens_05", "Dr. Salma Alaoui",
                        "room_td204", "Salle TD 204",
                        monday.plusDays(4), "08:30", "10:30", SessionType.TD, SessionStatus.planifiee,
                        "Étude de cas : Cartographie applicative"
                );
                ScheduleSession se7 = buildSession(
                        "ses_07", "crs_02", "sub_gl302", "GL302", "Développement Mobile Flutter",
                        "L3-GL-A", "Classe entière", "ens_02", "Pr. Youssef El Fassi",
                        "room_a101", "Salle A101",
                        monday.plusDays(4), "14:00", "16:00", SessionType.CM, SessionStatus.planifiee,
                        "State Management & Tests Widget"
                );

                sessionRepo.saveAll(List.of(se1, se2, se3, se4, se5, se6, se7));
            }
            if (!sessionRepo.existsById("ses_08")) {
                LocalDate monday = LocalDate.now().with(DayOfWeek.MONDAY);
                ScheduleSession se8 = buildSession(
                        "ses_08", "crs_06", "sub_gl303", "GL303", "Tests Logiciels & Qualité",
                        "L3-GL-A", "Classe entière", "usr_02", "Pr. Chaima Mansour",
                        "room_a101", "Salle A101",
                        monday.plusDays(1), "10:45", "12:45", SessionType.Examen, SessionStatus.confirmee,
                        "Examen surveillé : JUnit 5, Mockito & Flutter Widget Tests"
                );
                sessionRepo.save(se8);
            }
        };
    }

    private ScheduleSession buildSession(
            String id, String coursId, String matiereId, String matiereCode, String matiereLibelle,
            String classe, String groupe, String enseignantId, String enseignantNom,
            String salleId, String salleNom, LocalDate date, String debut, String fin,
            SessionType type, SessionStatus statut, String notes
    ) {
        ScheduleSession s = new ScheduleSession();
        s.setId(id);
        s.setCoursId(coursId);
        s.setMatiereId(matiereId);
        s.setMatiereCode(matiereCode);
        s.setMatiereLibelle(matiereLibelle);
        s.setClasse(classe);
        s.setGroupe(groupe);
        s.setEnseignantId(enseignantId);
        s.setEnseignantNom(enseignantNom);
        s.setSalleId(salleId);
        s.setSalleNom(salleNom);
        s.setDate(date);
        s.setHeureDebut(debut);
        s.setHeureFin(fin);
        s.setTypeSeance(type);
        s.setStatut(statut);
        s.setNotes(notes);
        return s;
    }

    private Room buildRoom(
            String id, String code, String nom, String batiment,
            RoomType type, int capacite, List<String> equipements
    ) {
        Room r = new Room();
        r.setId(id);
        r.setCode(code);
        r.setNom(nom);
        r.setBatiment(batiment);
        r.setType(type);
        r.setCapacite(capacite);
        r.setEquipements(equipements);
        r.setDisponible(true);
        return r;
    }
}
