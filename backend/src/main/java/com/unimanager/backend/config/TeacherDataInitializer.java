package com.unimanager.backend.config;

import com.unimanager.backend.model.*;
import com.unimanager.backend.repository.TeacherMongoRepository;
import org.springframework.boot.CommandLineRunner;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.Map;

@Configuration
public class TeacherDataInitializer {

    @Bean
    CommandLineRunner initTeachersDatabase(TeacherMongoRepository repository) {
        return args -> {
            if (repository.count() > 0) {
                return; // Collection déjà initialisée
            }

            Teacher t1 = new Teacher();
            t1.setId("tch_01");
            t1.setMatricule("ENS_GL_PERM_0001");
            t1.setNom("Ben Salem");
            t1.setPrenom("Nadia");
            t1.setGenre("F");
            t1.setDateNaissance(LocalDate.of(1981, 3, 12));
            t1.setDateEmbauche(LocalDate.of(2014, 9, 1));
            t1.setEmail("nadia.bensalem@unimanager.edu");
            t1.setTelephone("+216 22 410 890");
            t1.setDepartement("Génie Logiciel");
            t1.setGrade(TeacherGrade.professeur);
            t1.setContractType(TeacherContractType.permanent);
            t1.setStatut(TeacherStatus.actif);
            t1.setSpecialites(List.of("Architecture Logicielle", "Spring Boot & Microservices", "Bases de Données"));
            t1.setBureau("Bât. A - Bureau 204");
            t1.setPermanence("Mar 10:00 - 12:00 • Jeu 14:00 - 16:00");
            t1.setMaxWeeklyHours(12.0);
            t1.setAvailabilities(Map.of(
                    "Lundi_08:30-10:00", AvailabilityState.prefere,
                    "Mardi_10:15-11:45", AvailabilityState.prefere,
                    "Vendredi_15:15-16:45", AvailabilityState.indisponible,
                    "Samedi_08:30-10:00", AvailabilityState.indisponible
            ));
            t1.setAssignments(List.of(
                    new TeacherCourseAssignment("asg_101", "GL301", "Architecture Microservices", CourseSessionType.cm, "Génie Logiciel", "L3-GL-A", "Lundi", "08:30-10:00", "Amphi A", 3.0, "S1 2026-2027"),
                    new TeacherCourseAssignment("asg_102", "GL402", "Spring Boot Avancé", CourseSessionType.tp, "Génie Logiciel", "M1-GL", "Mardi", "10:15-11:45", "Labo GL-1", 3.0, "S1 2026-2027"),
                    new TeacherCourseAssignment("asg_103", "BDD305", "NoSQL & MongoDB", CourseSessionType.cm, "Génie Logiciel", "ING2-GL", "Jeudi", "13:30-15:00", "Salle B12", 3.0, "S1 2026-2027")
            ));
            t1.setDocuments(List.of(
                    new TeacherDocument("tdoc_1", "Doctorat en Informatique", "Diplôme", "doctorat_nadia_bensalem.pdf", Instant.now(), true),
                    new TeacherDocument("tdoc_2", "CV Académique 2026", "CV", "cv_nadia_2026.pdf", Instant.now(), true)
            ));

            Teacher t2 = new Teacher();
            t2.setId("tch_02");
            t2.setMatricule("ENS_IAD_PERM_0002");
            t2.setNom("Khelifi");
            t2.setPrenom("Mehdi");
            t2.setGenre("M");
            t2.setDateNaissance(LocalDate.of(1984, 7, 24));
            t2.setDateEmbauche(LocalDate.of(2017, 9, 15));
            t2.setEmail("mehdi.khelifi@unimanager.edu");
            t2.setTelephone("+216 54 128 334");
            t2.setDepartement("Intelligence Artificielle & Data");
            t2.setGrade(TeacherGrade.maitre_conferences);
            t2.setContractType(TeacherContractType.permanent);
            t2.setStatut(TeacherStatus.actif);
            t2.setSpecialites(List.of("Machine Learning", "Deep Learning & NLP", "Python Data Science"));
            t2.setBureau("Bât. B - Labo IA-1");
            t2.setPermanence("Mer 09:00 - 11:00");
            t2.setMaxWeeklyHours(14.0);
            t2.setAvailabilities(Map.of(
                    "Lundi_10:15-11:45", AvailabilityState.prefere,
                    "Mercredi_13:30-15:00", AvailabilityState.indisponible
            ));
            t2.setAssignments(List.of(
                    new TeacherCourseAssignment("asg_201", "IA401", "Machine Learning", CourseSessionType.cm, "Intelligence Artificielle & Data", "M1-DS", "Lundi", "10:15-11:45", "Amphi B", 4.5, "S1 2026-2027"),
                    new TeacherCourseAssignment("asg_202", "IA502", "Deep Learning & NLP", CourseSessionType.tp, "Intelligence Artificielle & Data", "M2-IA", "Mercredi", "13:30-15:00", "Labo IA-2", 4.5, "S1 2026-2027"),
                    new TeacherCourseAssignment("asg_203", "DS303", "Python Data Science", CourseSessionType.tp, "Intelligence Artificielle & Data", "L3-IA-A", "Jeudi", "08:30-10:00", "Labo IA-2", 4.5, "S1 2026-2027"),
                    new TeacherCourseAssignment("asg_204", "IA509", "Vision par Ordinateur", CourseSessionType.td, "Intelligence Artificielle & Data", "ING3-IA", "Vendredi", "10:15-11:45", "Salle C04", 3.0, "S1 2026-2027")
            ));
            t2.setDocuments(List.of(
                    new TeacherDocument("tdoc_3", "Arrêté de nomination MCF", "Nomination", "arrete_mcf_khelifi.pdf", Instant.now(), true)
            ));

            Teacher t3 = new Teacher();
            t3.setId("tch_03");
            t3.setMatricule("ENS_SRI_PERM_0003");
            t3.setNom("Gharbi");
            t3.setPrenom("Sonia");
            t3.setGenre("F");
            t3.setDateNaissance(LocalDate.of(1988, 1, 19));
            t3.setDateEmbauche(LocalDate.of(2019, 9, 1));
            t3.setEmail("sonia.gharbi@unimanager.edu");
            t3.setTelephone("+216 98 765 112");
            t3.setDepartement("Systèmes & Réseaux Informatiques");
            t3.setGrade(TeacherGrade.maitre_assistant);
            t3.setContractType(TeacherContractType.permanent);
            t3.setStatut(TeacherStatus.actif);
            t3.setSpecialites(List.of("Réseaux TCP/IP", "Administration Linux", "Cloud & DevOps"));
            t3.setBureau("Bât. C - Bureau 112");
            t3.setPermanence("Lun 14:00 - 16:00");
            t3.setMaxWeeklyHours(16.0);
            t3.setAvailabilities(Map.of(
                    "Mardi_08:30-10:00", AvailabilityState.prefere,
                    "Jeudi_13:30-15:00", AvailabilityState.prefere
            ));
            t3.setAssignments(List.of(
                    new TeacherCourseAssignment("asg_301", "SRI201", "Réseaux TCP/IP", CourseSessionType.cm, "Systèmes & Réseaux Informatiques", "L2-SRI", "Mardi", "08:30-10:00", "Labo Réseaux-3", 3.0, "S1 2026-2027"),
                    new TeacherCourseAssignment("asg_302", "DEV402", "Docker & Kubernetes", CourseSessionType.tp, "Systèmes & Réseaux Informatiques", "M1-SRI", "Jeudi", "13:30-15:00", "Salle B12", 3.0, "S1 2026-2027")
            ));

            Teacher t4 = new Teacher();
            t4.setId("tch_04");
            t4.setMatricule("ENS_CYB_VAC_0004");
            t4.setNom("Trabelsi");
            t4.setPrenom("Yassine");
            t4.setGenre("M");
            t4.setDateNaissance(LocalDate.of(1990, 9, 5));
            t4.setDateEmbauche(LocalDate.of(2023, 2, 1));
            t4.setEmail("yassine.trabelsi@unimanager.edu");
            t4.setTelephone("+216 29 551 774");
            t4.setDepartement("Cybersécurité");
            t4.setGrade(TeacherGrade.ingenieur_pedagogique);
            t4.setContractType(TeacherContractType.vacataire);
            t4.setStatut(TeacherStatus.actif);
            t4.setSpecialites(List.of("Pentesting & Audit", "Cryptographie", "Cloud & DevOps"));
            t4.setBureau("Espace Vacataires - Bât. D");
            t4.setPermanence("Ven 13:00 - 15:00");
            t4.setMaxWeeklyHours(10.0);
            t4.setAvailabilities(Map.of(
                    "Lundi_08:30-10:00", AvailabilityState.indisponible,
                    "Mardi_13:30-15:00", AvailabilityState.prefere,
                    "Vendredi_13:30-15:00", AvailabilityState.prefere
            ));
            t4.setAssignments(List.of(
                    new TeacherCourseAssignment("asg_401", "SEC501", "Pentesting & Audit", CourseSessionType.tp, "Cybersécurité", "M2-CYBER", "Mardi", "13:30-15:00", "Labo Cyber-1", 3.0, "S1 2026-2027"),
                    new TeacherCourseAssignment("asg_402", "CRY502", "Cryptographie Appliquée", CourseSessionType.cm, "Cybersécurité", "M1-CYBER", "Vendredi", "13:30-15:00", "Salle D21", 3.0, "S1 2026-2027")
            ));
            t4.setDocuments(List.of(
                    new TeacherDocument("tdoc_4", "Contrat de vacation S1 2026", "Contrat", "contrat_vacation_trabelsi.pdf", Instant.now(), true)
            ));

            Teacher t5 = new Teacher();
            t5.setId("tch_05");
            t5.setMatricule("ENS_GL_CONT_0005");
            t5.setNom("Haddad");
            t5.setPrenom("Ines");
            t5.setGenre("F");
            t5.setDateNaissance(LocalDate.of(1993, 6, 17));
            t5.setDateEmbauche(LocalDate.of(2024, 9, 1));
            t5.setEmail("ines.haddad@unimanager.edu");
            t5.setTelephone("+216 51 890 442");
            t5.setDepartement("Génie Logiciel");
            t5.setGrade(TeacherGrade.assistant);
            t5.setContractType(TeacherContractType.contractuel);
            t5.setStatut(TeacherStatus.actif);
            t5.setSpecialites(List.of("Développement Mobile (Flutter)", "Architecture Logicielle", "Bases de Données"));
            t5.setBureau("Bât. A - Bureau 118");
            t5.setPermanence("Mer 10:00 - 12:00");
            t5.setMaxWeeklyHours(18.0);
            t5.setAvailabilities(Map.of(
                    "Lundi_13:30-15:00", AvailabilityState.prefere,
                    "Mercredi_08:30-10:00", AvailabilityState.prefere,
                    "Jeudi_10:15-11:45", AvailabilityState.prefere
            ));
            t5.setAssignments(List.of(
                    new TeacherCourseAssignment("asg_501", "MOB304", "Développement Flutter", CourseSessionType.tp, "Génie Logiciel", "L3-GL-B", "Lundi", "13:30-15:00", "Labo GL-1", 3.0, "S1 2026-2027"),
                    new TeacherCourseAssignment("asg_502", "GL302", "UML & Design Patterns", CourseSessionType.td, "Génie Logiciel", "L3-GL-A", "Mercredi", "08:30-10:00", "Salle C04", 3.0, "S1 2026-2027")
            ));

            Teacher t6 = new Teacher();
            t6.setId("tch_06");
            t6.setMatricule("ENS_MSI_PERM_0006");
            t6.setNom("Bouazizi");
            t6.setPrenom("Rami");
            t6.setGenre("M");
            t6.setDateNaissance(LocalDate.of(1979, 12, 3));
            t6.setDateEmbauche(LocalDate.of(2012, 9, 1));
            t6.setEmail("rami.bouazizi@unimanager.edu");
            t6.setTelephone("+216 97 320 651");
            t6.setDepartement("Management des SI");
            t6.setGrade(TeacherGrade.professeur);
            t6.setContractType(TeacherContractType.permanent);
            t6.setStatut(TeacherStatus.en_conge);
            t6.setStatusReason("Congé sabbatique recherche (Semestre 1)");
            t6.setSpecialites(List.of("Gouvernance IT", "ERP & BI"));
            t6.setBureau("Bât. E - Bureau 301");
            t6.setPermanence("Sur rendez-vous");
            t6.setMaxWeeklyHours(12.0);
            t6.setDocuments(List.of(
                    new TeacherDocument("tdoc_5", "Décision de congé sabbatique", "Attestation", "decision_conge_bouazizi.pdf", Instant.now(), true)
            ));

            repository.saveAll(List.of(t1, t2, t3, t4, t5, t6));
        };
    }
}
