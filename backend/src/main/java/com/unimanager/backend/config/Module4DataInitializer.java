package com.unimanager.backend.config;

import com.unimanager.backend.model.AbsenceRecord;
import com.unimanager.backend.model.NoteRecord;
import com.unimanager.backend.repository.AbsenceMongoRepository;
import com.unimanager.backend.repository.NoteMongoRepository;
import org.springframework.boot.CommandLineRunner;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

import java.time.LocalDate;
import java.util.List;

@Configuration
public class Module4DataInitializer {

    @Bean
    CommandLineRunner initModule4Database(NoteMongoRepository noteRepo, AbsenceMongoRepository absenceRepo) {
        return args -> {
            if (noteRepo.count() == 0) {
                noteRepo.saveAll(List.of(
                        new NoteRecord("not_01", "std_01", "Yasmine Benali", "GL301", "Architecture Microservices & Spring", "L3-GL-A", 16.5, 3.0, "DS", "S1", "2025-2026", 3, LocalDate.now().minusDays(12), "Dr. Nadia Benjelloun"),
                        new NoteRecord("not_02", "std_01", "Yasmine Benali", "GL302", "Développement Mobile Flutter", "L3-GL-A", 15.8, 3.0, "TP", "S1", "2025-2026", 3, LocalDate.now().minusDays(8), "Pr. Youssef El Fassi"),
                        new NoteRecord("not_03", "std_02", "Karim El Amrani", "IAD401", "Machine Learning Avancé", "M1-DS", 15.5, 3.5, "Examen", "S1", "2025-2026", 1, LocalDate.now().minusDays(10), "Pr. Karim Idrissi"),
                        new NoteRecord("not_04", "std_03", "Salma Tazi", "SRI201", "Administration Systèmes Linux", "L2-SRI", 13.75, 2.5, "DS", "S1", "2025-2026", 2, LocalDate.now().minusDays(6), "Ing. Hicham Berrada"),
                        new NoteRecord("not_05", "std_05", "Mehdi Chraibi", "GL301", "Architecture Microservices & Spring", "L2-GL-B", 8.5, 3.0, "DS", "S1", "2025-2026", 2, LocalDate.now().minusDays(5), "Dr. Nadia Benjelloun"),
                        new NoteRecord("not_06", "std_06", "Amina Berrada", "MSI401", "Gouvernance & Urbanisation SI", "M1-MSI", 14.25, 2.0, "TP", "S1", "2025-2026", 1, LocalDate.now().minusDays(4), "Dr. Salma Alaoui")
                ));
            }
            if (!noteRepo.existsById("not_07")) {
                noteRepo.save(new NoteRecord("not_07", "std_01", "Yasmine Benali", "GL303", "Tests Logiciels & Qualité", "L3-GL-A", 16.0, 2.5, "Examen", "S1", "2025-2026", 3, LocalDate.now().minusDays(2), "Pr. Chaima Mansour"));
            }

            if (absenceRepo.count() == 0) {
                absenceRepo.saveAll(List.of(
                        new AbsenceRecord("abs_01", "std_01", "Yasmine Benali", "ses_01", "Architecture Microservices & Spring", "L3-GL-A", LocalDate.now().minusDays(7), "08:30 - 10:30", "justifiee", "Certificat médical validé", "Dr. Nadia Benjelloun"),
                        new AbsenceRecord("abs_02", "std_05", "Mehdi Chraibi", "ses_04", "Architecture Microservices & Spring", "L2-GL-B", LocalDate.now().minusDays(5), "14:00 - 16:00", "non_justifiee", null, "Dr. Nadia Benjelloun"),
                        new AbsenceRecord("abs_03", "std_05", "Mehdi Chraibi", "ses_02", "Développement Mobile Flutter", "L2-GL-B", LocalDate.now().minusDays(2), "10:45 - 12:45", "en_attente", "Justification transport déposée", "Pr. Youssef El Fassi"),
                        new AbsenceRecord("abs_04", "std_03", "Salma Tazi", "ses_05", "Administration Systèmes Linux", "L2-SRI", LocalDate.now().minusDays(3), "10:45 - 12:45", "non_justifiee", null, "Ing. Hicham Berrada")
                ));
            }
            if (!absenceRepo.existsById("abs_05")) {
                absenceRepo.save(new AbsenceRecord("abs_05", "std_01", "Yasmine Benali", "ses_08", "Tests Logiciels & Qualité", "L3-GL-A", LocalDate.now().minusDays(1), "10:45 - 12:45", "non_justifiee", null, "Pr. Chaima Mansour"));
            }
        };
    }
}
