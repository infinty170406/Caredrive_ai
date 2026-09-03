package com.caredrive.storage.service;

import com.lowagie.text.*;
import com.lowagie.text.pdf.PdfWriter;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;

import java.io.ByteArrayOutputStream;
import java.awt.Color;
import java.time.ZoneId;
import java.time.format.DateTimeFormatter;
import java.util.UUID;

@Slf4j
@Service
public class PdfCertificateGeneratorService {

    public byte[] generateMedicalCertificatePdf(
            UUID certificateId,
            UUID sessionId,
            UUID driverId,
            String issuedBy,
            String ruleVersion,
            java.time.Instant issuedAt
    ) {
        try (ByteArrayOutputStream out = new ByteArrayOutputStream()) {
            Document document = new Document(PageSize.A4, 36, 36, 36, 36);
            PdfWriter.getInstance(document, out);
            document.open();

            Font headerFont = FontFactory.getFont(FontFactory.HELVETICA_BOLD, 12, Color.DARK_GRAY);
            Font titleFont = FontFactory.getFont(FontFactory.HELVETICA_BOLD, 16, new Color(21, 101, 192));
            Font bodyFont = FontFactory.getFont(FontFactory.HELVETICA, 10, Color.BLACK);
            Font boldFont = FontFactory.getFont(FontFactory.HELVETICA_BOLD, 10, Color.BLACK);

            Paragraph pHeader = new Paragraph("RÉPUBLIQUE DU CAMEROUN\nPaix - Travail - Patrie\nMINISTÈRE DES TRANSPORTS / MINSANTE\nCAREDRIVE AI - SYSTÈME NATIONAL DE DÉPISTAGE", headerFont);
            pHeader.setAlignment(Element.ALIGN_CENTER);
            document.add(pHeader);

            document.add(new Paragraph(" "));

            Paragraph pTitle = new Paragraph("CERTIFICAT OFFICIEL D'APTITUDE MÉDICALE À LA CONDUITE", titleFont);
            pTitle.setAlignment(Element.ALIGN_CENTER);
            document.add(pTitle);

            document.add(new Paragraph(" "));

            String dateStr = DateTimeFormatter.ofPattern("dd/MM/yyyy HH:mm:ss")
                    .withZone(ZoneId.of("UTC"))
                    .format(issuedAt);

            Paragraph pDetails = new Paragraph();
            pDetails.add(new Chunk("Identifiant du Certificat: ", boldFont));
            pDetails.add(new Chunk(certificateId.toString() + "\n", bodyFont));
            pDetails.add(new Chunk("Session d'Examen ID: ", boldFont));
            pDetails.add(new Chunk(sessionId.toString() + "\n", bodyFont));
            pDetails.add(new Chunk("Conducteur ID: ", boldFont));
            pDetails.add(new Chunk(driverId.toString() + "\n", bodyFont));
            pDetails.add(new Chunk("Émis par (Agent Examinateur / IAM): ", boldFont));
            pDetails.add(new Chunk(issuedBy + "\n", bodyFont));
            pDetails.add(new Chunk("Version des Règles Médicales: ", boldFont));
            pDetails.add(new Chunk(ruleVersion + "\n", bodyFont));
            pDetails.add(new Chunk("Date & Heure d'Émission: ", boldFont));
            pDetails.add(new Chunk(dateStr + " UTC\n", bodyFont));

            document.add(pDetails);

            document.add(new Paragraph(" "));
            Paragraph pLegal = new Paragraph(
                    "Ce document atteste du passage du contrôle visuel réglementaire conformément aux critères de l'Arrêté N° 001/MINT/MINSANTE. " +
                    "La validité de ce certificat est vérifiable publiquement par signature électronique SHA-256.",
                    bodyFont
            );
            document.add(pLegal);

            document.close();
            return out.toByteArray();
        } catch (Exception e) {
            log.error("Erreur lors de la génération du PDF de certificat", e);
            throw new RuntimeException("Échec de la génération PDF du certificat", e);
        }
    }
}
