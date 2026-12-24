package com.unimanager.backend.config;

import com.unimanager.backend.model.*;
import com.unimanager.backend.repository.FiliereMongoRepository;
import com.unimanager.backend.repository.StudentMongoRepository;
import com.unimanager.backend.repository.UserMongoRepository;
import org.springframework.boot.CommandLineRunner;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.security.crypto.password.PasswordEncoder;

import java.time.Instant;
import java.time.LocalDate;
import java.util.List;

@Configuration
public class DataInitializer {

    @Bean
    CommandLineRunner initDatabase(StudentMongoRepository repository) {
        return args -> {
            if (repository.findByMatriculeIgnoreCase("INIT_GL_F_0001").isPresent()) {
                return; // Déjà migré vers le format PARCOURS_SPÉCIALITÉ_GENRE_ID
            }
            repository.deleteAll();

            Student s1 = new Student();
            s1.setId("std_01");
            s1.setStudentType(StudentType.initial);
            s1.setMatricule("INIT_GL_F_0001");
            s1.setNom("Benali");
            s1.setPrenom("Yasmine");
            s1.setDateNaissance(LocalDate.of(2003, 4, 15));
            s1.setEmail("yasmine.benali@unimanager.edu");
            s1.setTelephone("+212 6 12 34 56 78");
            s1.setFiliere("Génie Logiciel");
            s1.setNiveau("Licence 3 (L3)");
            s1.setClasse("L3-GL-A");
            s1.setCurrentYear(3);
            s1.setProgramDurationYears(3);
            s1.setStatut(StudentStatus.en_cours);
            s1.setGenre("F");
            s1.setAdresse("Résidence Universitaire Al-Amal, Bâtiment C");
            s1.setDocuments(List.of(
                    new StudentDocument("doc_1", "Carte Nationale d'Identité (CNIE)", "Identité", "cnie_yasmine_benali.pdf", Instant.now(), true),
                    new StudentDocument("doc_2", "Attestation du Baccalauréat Scientifique", "Baccalauréat", "bac_scientifique_2022.pdf", Instant.now(), true)
            ));
            s1.setHistorique(List.of(
                    new AcademicRecord("2023-2024", 1, "Licence 1", "L1-INFO-C", 15.65, 3, 42, AnnualResult.admis, "Bien", "Admis en 2ème année",
                            List.of(
                                    new SubjectGrade("ALG101", "Algorithmique & C", 3.0, 16.5),
                                    new SubjectGrade("WEB102", "Développement Web", 2.0, 15.0),
                                    new SubjectGrade("MAT103", "Analyse & Algèbre", 2.0, 15.0)
                            )),
                    new AcademicRecord("2024-2025", 2, "Licence 2", "L2-INFO-A", 16.20, 1, 38, AnnualResult.admis, "Très Bien", "Admis en 3ème année (Major)",
                            List.of(
                                    new SubjectGrade("POO201", "Java Orienté Objet", 3.0, 17.0),
                                    new SubjectGrade("BDD202", "Bases de Données", 3.0, 16.0),
                                    new SubjectGrade("RES203", "Réseaux TCP/IP", 2.0, 15.3)
                            ))
            ));

            Student s2 = new Student();
            s2.setId("std_02");
            s2.setStudentType(StudentType.alternant);
            s2.setMatricule("ALT_IAD_M_0002");
            s2.setNom("El Amrani");
            s2.setPrenom("Karim");
            s2.setDateNaissance(LocalDate.of(2002, 11, 20));
            s2.setEmail("karim.elamrani@unimanager.edu");
            s2.setTelephone("+212 6 98 76 54 32");
            s2.setFiliere("Intelligence Artificielle & Data");
            s2.setNiveau("Mastère 1 (M1)");
            s2.setClasse("M1-DS");
            s2.setCurrentYear(1);
            s2.setProgramDurationYears(2);
            s2.setStatut(StudentStatus.en_cours);
            s2.setGenre("M");
            s2.setAdresse("12 Avenue des Nations Unies, Quartier Agdal");
            s2.setDocuments(List.of(
                    new StudentDocument("doc_4", "Licence Fondamentale en Informatique", "Attestation", "diplome_licence_info.pdf", Instant.now(), true)
            ));
            s2.setHistorique(List.of(
                    new AcademicRecord("2024-2025", 3, "Licence 3", "L3-INFO-B", 14.90, 4, 35, AnnualResult.admis, "Bien", "Admis en Mastère",
                            List.of(
                                    new SubjectGrade("ML301", "Machine Learning", 3.0, 15.5),
                                    new SubjectGrade("PYT302", "Python Data Science", 3.0, 14.3)
                            ))
            ));

            Student s3 = new Student();
            s3.setId("std_03");
            s3.setStudentType(StudentType.initial);
            s3.setMatricule("INIT_SRI_F_0003");
            s3.setNom("Tazi");
            s3.setPrenom("Salma");
            s3.setDateNaissance(LocalDate.of(2004, 2, 8));
            s3.setEmail("salma.tazi@unimanager.edu");
            s3.setTelephone("+212 6 55 44 33 22");
            s3.setFiliere("Systèmes & Réseaux Informatiques");
            s3.setNiveau("Licence 2 (L2)");
            s3.setClasse("L2-SRI");
            s3.setCurrentYear(2);
            s3.setProgramDurationYears(3);
            s3.setStatut(StudentStatus.en_cours);
            s3.setGenre("F");
            s3.setAdresse("45 Rue Ibn Battouta");
            s3.setHistorique(List.of(
                    new AcademicRecord("2024-2025", 1, "Licence 1", "L1-INFO-A", 13.50, 8, 40, AnnualResult.admis, "Assez Bien", "Admis en 2ème année",
                            List.of(
                                    new SubjectGrade("SYS101", "Systèmes Linux", 3.0, 14.0),
                                    new SubjectGrade("MAT102", "Mathématiques", 2.0, 12.75)
                            ))
            ));

            Student s4 = new Student();
            s4.setId("std_04");
            s4.setStudentType(StudentType.alternant);
            s4.setMatricule("ALT_CYBER_M_0004");
            s4.setNom("Mansouri");
            s4.setPrenom("Omar");
            s4.setDateNaissance(LocalDate.of(2001, 7, 30));
            s4.setEmail("omar.mansouri@unimanager.edu");
            s4.setTelephone("+212 6 22 11 00 99");
            s4.setFiliere("Cybersécurité");
            s4.setNiveau("Mastère 2 (M2)");
            s4.setClasse("M2-CYBER");
            s4.setCurrentYear(2);
            s4.setProgramDurationYears(2);
            s4.setStatut(StudentStatus.diplome);
            s4.setGenre("M");
            s4.setAdresse("88 Boulevard Hassan II");
            s4.setHistorique(List.of(
                    new AcademicRecord("2023-2024", 1, "Mastère 1", "M1-CYBER", 16.40, 2, 28, AnnualResult.admis, "Très Bien", "Admis en M2",
                            List.of(
                                    new SubjectGrade("NET401", "Sécurité Réseaux", 3.0, 16.8),
                                    new SubjectGrade("SYS402", "Systèmes & Kernel", 3.0, 16.0)
                            )),
                    new AcademicRecord("2024-2025", 2, "Mastère 2", "M2-CYBER", 17.10, 1, 26, AnnualResult.admis, "Très Bien", "Diplômé - Major de promotion",
                            List.of(
                                    new SubjectGrade("SEC501", "Pentesting & Audit", 4.0, 17.5),
                                    new SubjectGrade("CRY502", "Cryptographie Avancée", 3.0, 16.6)
                            ))
            ));

            Student s5 = new Student();
            s5.setId("std_05");
            s5.setStudentType(StudentType.initial);
            s5.setMatricule("INIT_GL_M_0005");
            s5.setNom("Chraibi");
            s5.setPrenom("Mehdi");
            s5.setDateNaissance(LocalDate.of(2003, 10, 12));
            s5.setEmail("mehdi.chraibi@unimanager.edu");
            s5.setTelephone("+212 6 77 88 99 00");
            s5.setFiliere("Génie Logiciel");
            s5.setNiveau("Licence 2 (L2)");
            s5.setClasse("L2-GL-B");
            s5.setCurrentYear(2);
            s5.setProgramDurationYears(3);
            s5.setStatut(StudentStatus.suspendu);
            s5.setSuspensionReason("Congé médical temporaire et redoublement L2");
            s5.setGenre("M");
            s5.setAdresse("Résidence Universitaire Al-Amal, Bâtiment B");
            s5.setHistorique(List.of(
                    new AcademicRecord("2023-2024", 1, "Licence 1", "L1-INFO-B", 11.20, 24, 40, AnnualResult.admis, "Passable", "Admis en L2",
                            List.of(
                                    new SubjectGrade("ALG101", "Algorithmique", 3.0, 11.5),
                                    new SubjectGrade("MAT102", "Mathématiques", 2.0, 10.8)
                            )),
                    new AcademicRecord("2024-2025", 2, "Licence 2", "L2-GL-B", 8.95, 36, 38, AnnualResult.redoublant, "Insuffisant", "Redoublant",
                            List.of(
                                    new SubjectGrade("POO201", "Java Orienté Objet", 3.0, 8.5),
                                    new SubjectGrade("BDD202", "Bases de Données", 3.0, 9.4)
                            ))
            ));

            Student s6 = new Student();
            s6.setId("std_06");
            s6.setStudentType(StudentType.alternant);
            s6.setMatricule("ALT_MSI_F_0006");
            s6.setNom("Berrada");
            s6.setPrenom("Amina");
            s6.setDateNaissance(LocalDate.of(2003, 5, 25));
            s6.setEmail("amina.berrada@unimanager.edu");
            s6.setTelephone("+212 6 43 21 87 65");
            s6.setFiliere("Management des SI");
            s6.setNiveau("Mastère 1 (M1)");
            s6.setClasse("M1-MSI");
            s6.setCurrentYear(1);
            s6.setProgramDurationYears(2);
            s6.setStatut(StudentStatus.en_cours);
            s6.setGenre("F");
            s6.setAdresse("33 Avenue Mohammed VI");

            repository.saveAll(List.of(s1, s2, s3, s4, s5, s6));
        };
    }

    @Bean
    CommandLineRunner initUsers(UserMongoRepository userRepository, PasswordEncoder passwordEncoder) {
        return args -> {
            if (userRepository.count() > 0) {
                // Migration : s'assurer que les 4 comptes démo initiaux sont marqués comme vérifiés
                List.of(
                        "admin@unimanager.edu",
                        "prof.chaima@unimanager.edu",
                        "scolarite@unimanager.edu",
                        "yasmine.benali@unimanager.edu"
                ).forEach(email -> userRepository.findByEmailIgnoreCase(email).ifPresent(u -> {
                    if (!u.isEmailVerified()) {
                        u.setEmailVerified(true);
                        userRepository.save(u);
                    }
                }));
                return;
            }

            User admin = new User();
            admin.setId("usr_01");
            admin.setNom("Admin");
            admin.setPrenom("Amani");
            admin.setEmail("admin@unimanager.edu");
            admin.setPassword(passwordEncoder.encode("Admin@2026"));
            admin.setRole(UserRole.ADMIN);
            admin.setTelephone("+212 6 00 11 22 33");
            admin.setDepartement("Direction Générale & SI");
            admin.setActive(true);
            admin.setEmailVerified(true);

            User teacher = new User();
            teacher.setId("usr_02");
            teacher.setNom("Mansour");
            teacher.setPrenom("Chaima");
            teacher.setEmail("prof.chaima@unimanager.edu");
            teacher.setPassword(passwordEncoder.encode("Prof@2026"));
            teacher.setRole(UserRole.ENSEIGNANT);
            teacher.setTelephone("+212 6 11 22 33 44");
            teacher.setDepartement("Génie Logiciel");
            teacher.setActive(true);
            teacher.setEmailVerified(true);

            User scolarite = new User();
            scolarite.setId("usr_03");
            scolarite.setNom("Haddad");
            scolarite.setPrenom("Sami");
            scolarite.setEmail("scolarite@unimanager.edu");
            scolarite.setPassword(passwordEncoder.encode("Scol@2026"));
            scolarite.setRole(UserRole.SCOLARITE);
            scolarite.setTelephone("+212 6 22 33 44 55");
            scolarite.setDepartement("Service Scolarité");
            scolarite.setActive(true);
            scolarite.setEmailVerified(true);

            User student = new User();
            student.setId("usr_04");
            student.setNom("Benali");
            student.setPrenom("Yasmine");
            student.setEmail("yasmine.benali@unimanager.edu");
            student.setPassword(passwordEncoder.encode("Etud@2026"));
            student.setRole(UserRole.ETUDIANT);
            student.setTelephone("+212 6 12 34 56 78");
            student.setDepartement("Génie Logiciel");
            student.setMatricule("INIT_GL_F_0001");
            student.setActive(true);
            student.setEmailVerified(true);

            userRepository.saveAll(List.of(admin, teacher, scolarite, student));
        };
    }

    @Bean
    CommandLineRunner initFilieres(FiliereMongoRepository filiereRepository) {
        return args -> {
            if (filiereRepository.count() > 0) {
                return;
            }
            filiereRepository.saveAll(List.of(
                    new Filiere("fil_01", "GL", "Génie Logiciel", "Informatique & Génie Logiciel", 3, "Pr. Chaima Mansour"),
                    new Filiere("fil_02", "IAD", "Intelligence Artificielle & Data", "Data Science & IA", 2, "Pr. Karim Alami"),
                    new Filiere("fil_03", "SRI", "Systèmes & Réseaux Informatiques", "Réseaux & Télécoms", 3, "Pr. Nadia Bennani"),
                    new Filiere("fil_04", "CYBER", "Cybersécurité", "Sécurité des Systèmes", 2, "Pr. Omar Mansouri"),
                    new Filiere("fil_05", "MSI", "Management des SI", "Management & SI", 2, "Pr. Amina Berrada")
            ));
        };
    }
}
