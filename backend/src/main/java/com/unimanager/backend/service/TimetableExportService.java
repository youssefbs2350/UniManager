package com.unimanager.backend.service;

import com.lowagie.text.*;
import com.lowagie.text.Font;
import com.lowagie.text.pdf.PdfPCell;
import com.lowagie.text.pdf.PdfPTable;
import com.lowagie.text.pdf.PdfWriter;
import com.unimanager.backend.model.ScheduleSession;
import org.springframework.stereotype.Service;

import java.awt.Color;
import java.io.ByteArrayOutputStream;
import java.nio.charset.StandardCharsets;
import java.time.LocalDate;
import java.time.LocalTime;
import java.time.format.DateTimeFormatter;
import java.util.List;

@Service
public class TimetableExportService {

    private static final Color PRIMARY_BLUE = new Color(30, 58, 138);
    private static final Color HEADER_LIGHT = new Color(241, 245, 249);
    private static final Color BORDER_COLOR = new Color(203, 213, 225);

    public byte[] generatePdf(
            String scopeLabel,
            String targetName,
            LocalDate startDate,
            LocalDate endDate,
            List<ScheduleSession> sessions
    ) {
        try (ByteArrayOutputStream baos = new ByteArrayOutputStream()) {
            Document doc = new Document(PageSize.A4.rotate(), 28, 28, 28, 28);
            PdfWriter.getInstance(doc, baos);
            doc.open();

            Font titleFont = new Font(Font.HELVETICA, 16, Font.BOLD, Color.WHITE);
            Font subTitleFont = new Font(Font.HELVETICA, 10, Font.NORMAL, new Color(224, 242, 254));
            Font metaFont = new Font(Font.HELVETICA, 10, Font.BOLD, new Color(15, 23, 42));
            Font thFont = new Font(Font.HELVETICA, 9.5f, Font.BOLD, Color.WHITE);
            Font tdFont = new Font(Font.HELVETICA, 9, Font.NORMAL, new Color(15, 23, 42));
            Font tdBold = new Font(Font.HELVETICA, 9, Font.BOLD, new Color(30, 58, 138));

            PdfPTable banner = new PdfPTable(1);
            banner.setWidthPercentage(100);
            PdfPCell bannerCell = new PdfPCell();
            bannerCell.setBackgroundColor(PRIMARY_BLUE);
            bannerCell.setPadding(12);
            bannerCell.setBorder(Rectangle.NO_BORDER);
            bannerCell.addElement(new Paragraph("UniManager - Emploi du temps (" + scopeLabel + ")", titleFont));
            bannerCell.addElement(new Paragraph(
                    targetName + (startDate != null && endDate != null
                            ? "  |  Période : " + formatDate(startDate) + " au " + formatDate(endDate)
                            : "  |  Planning complet"),
                    subTitleFont
            ));
            banner.addCell(bannerCell);
            doc.add(banner);

            doc.add(new Paragraph(" "));

            double totalHours = sessions.stream()
                    .mapToDouble(this::computeDurationHours)
                    .sum();
            Paragraph stats = new Paragraph(
                    String.format("Nombre de séances : %d   |   Volume horaire total : %.1f h", sessions.size(), totalHours),
                    metaFont
            );
            stats.setSpacingAfter(8);
            doc.add(stats);

            if (sessions.isEmpty()) {
                doc.add(new Paragraph("Aucune séance programmée pour cette sélection.", tdFont));
            } else {
                PdfPTable table = new PdfPTable(new float[]{1.2f, 1.3f, 0.8f, 2.5f, 1.8f, 1.5f, 1.0f});
                table.setWidthPercentage(100);
                table.setHeaderRows(1);

                String[] headers = {"Date", "Horaires", "Type", "Matière", "Classe / Groupe", "Enseignant", "Salle"};
                for (String h : headers) {
                    PdfPCell cell = new PdfPCell(new Phrase(h, thFont));
                    cell.setBackgroundColor(PRIMARY_BLUE);
                    cell.setPadding(7);
                    cell.setBorderColor(BORDER_COLOR);
                    table.addCell(cell);
                }

                boolean alternate = false;
                for (ScheduleSession s : sessions) {
                    Color rowBg = alternate ? HEADER_LIGHT : Color.WHITE;
                    alternate = !alternate;

                    addCell(table, formatDate(s.getDate()), tdFont, rowBg);
                    addCell(table, s.getHeureDebut() + " - " + s.getHeureFin(), tdBold, rowBg);
                    addCell(table, s.getTypeSeance() != null ? s.getTypeSeance().name() : "CM", tdFont, rowBg);
                    String subjectLabel = (s.getMatiereCode() != null ? "[" + s.getMatiereCode() + "] " : "")
                            + (s.getMatiereLibelle() != null ? s.getMatiereLibelle() : s.getMatiereId());
                    addCell(table, subjectLabel, tdFont, rowBg);
                    addCell(table, s.getClasse() + " (" + s.getGroupe() + ")", tdFont, rowBg);
                    addCell(table, s.getEnseignantNom(), tdFont, rowBg);
                    addCell(table, s.getSalleNom() != null ? s.getSalleNom() : s.getSalleId(), tdFont, rowBg);
                }
                doc.add(table);
            }

            doc.close();
            return baos.toByteArray();
        } catch (Exception e) {
            throw new IllegalStateException("Erreur lors de la génération du PDF : " + e.getMessage(), e);
        }
    }

    public byte[] generateCsv(List<ScheduleSession> sessions) {
        StringBuilder sb = new StringBuilder("\uFEFF");
        sb.append("Date;HeureDebut;HeureFin;Type;CodeMatiere;Matiere;Classe;Groupe;Enseignant;Salle;Statut\n");
        for (ScheduleSession s : sessions) {
            sb.append(formatDate(s.getDate())).append(';')
                    .append(safe(s.getHeureDebut())).append(';')
                    .append(safe(s.getHeureFin())).append(';')
                    .append(s.getTypeSeance() != null ? s.getTypeSeance().name() : "CM").append(';')
                    .append(safe(s.getMatiereCode())).append(';')
                    .append(safe(s.getMatiereLibelle())).append(';')
                    .append(safe(s.getClasse())).append(';')
                    .append(safe(s.getGroupe())).append(';')
                    .append(safe(s.getEnseignantNom())).append(';')
                    .append(safe(s.getSalleNom())).append(';')
                    .append(s.getStatut() != null ? s.getStatut().name() : "planifiee")
                    .append('\n');
        }
        return sb.toString().getBytes(StandardCharsets.UTF_8);
    }

    private void addCell(PdfPTable table, String text, Font font, Color bg) {
        PdfPCell cell = new PdfPCell(new Phrase(text != null ? text : "", font));
        cell.setBackgroundColor(bg);
        cell.setPadding(6);
        cell.setBorderColor(BORDER_COLOR);
        table.addCell(cell);
    }

    private String formatDate(LocalDate d) {
        return d != null ? d.format(DateTimeFormatter.ofPattern("dd/MM/yyyy")) : "";
    }

    private String safe(String v) {
        return v == null ? "" : v.replace(";", ",");
    }

    private double computeDurationHours(ScheduleSession s) {
        try {
            LocalTime start = LocalTime.parse(s.getHeureDebut());
            LocalTime end = LocalTime.parse(s.getHeureFin());
            long mins = java.time.Duration.between(start, end).toMinutes();
            return Math.max(0, mins) / 60.0;
        } catch (Exception e) {
            return 0.0;
        }
    }
}
