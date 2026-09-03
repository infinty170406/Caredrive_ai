package com.caredrive.storage.service;

import com.caredrive.storage.domain.model.CertificateJpaEntity;
import com.caredrive.storage.domain.repository.CertificateRepository;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.io.File;
import java.io.FileOutputStream;
import java.io.IOException;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.time.Instant;
import java.util.HexFormat;
import java.util.Optional;
import java.util.UUID;

@Slf4j
@Service
@RequiredArgsConstructor
public class StorageService {

    private final PdfCertificateGeneratorService pdfGenerator;
    private final CertificateRepository certificateRepository;

    @Value("${caredrive.storage.path:/tmp/caredrive-storage}")
    private String storageBasePath;

    @Transactional
    public CertificateResponse generateAndStoreCertificate(UUID sessionId, UUID driverId, String issuedBy) {
        UUID certId = UUID.randomUUID();
        Instant now = Instant.now();
        String ruleVersion = "CM-2026.1";

        byte[] pdfBytes = pdfGenerator.generateMedicalCertificatePdf(certId, sessionId, driverId, issuedBy, ruleVersion, now);
        String documentHash = calculateSha256(pdfBytes);

        String storageKey = "certificates/" + sessionId + "_" + certId.toString().substring(0, 8) + ".pdf";
        saveToDisk(storageKey, pdfBytes);

        String signatureToken = UUID.randomUUID().toString().replace("-", "");

        CertificateJpaEntity entity = CertificateJpaEntity.builder()
                .id(certId)
                .sessionId(sessionId)
                .driverId(driverId)
                .issuedAt(now)
                .issuedBy(issuedBy)
                .ruleVersion(ruleVersion)
                .documentHash(documentHash)
                .storageKey(storageKey)
                .status("ISSUED")
                .signatureToken(signatureToken)
                .build();

        certificateRepository.save(entity);

        String secureUrl = "/api/v1/storage/documents/download/" + certId + "?token=" + signatureToken;

        return new CertificateResponse(certId, sessionId, driverId, now, issuedBy, ruleVersion, documentHash, secureUrl, "ISSUED");
    }

    @Transactional(readOnly = true)
    public CertificateVerificationResult verifyCertificate(UUID certificateId) {
        Optional<CertificateJpaEntity> optionalCert = certificateRepository.findById(certificateId);

        if (optionalCert.isEmpty()) {
            return new CertificateVerificationResult(false, certificateId, null, null, null, null, "NOT_FOUND");
        }

        CertificateJpaEntity cert = optionalCert.get();
        return new CertificateVerificationResult(
                true,
                cert.getId(),
                cert.getIssuedAt(),
                cert.getIssuedBy(),
                cert.getRuleVersion(),
                cert.getDocumentHash(),
                cert.getStatus()
        );
    }

    private String calculateSha256(byte[] data) {
        try {
            MessageDigest digest = MessageDigest.getInstance("SHA-256");
            byte[] hash = digest.digest(data);
            return HexFormat.of().formatHex(hash);
        } catch (NoSuchAlgorithmException e) {
            throw new RuntimeException("SHA-256 indisponible", e);
        }
    }

    private void saveToDisk(String relativePath, byte[] data) {
        File targetFile = new File(storageBasePath, relativePath);
        File parent = targetFile.getParentFile();
        if (parent != null && !parent.exists()) {
            parent.mkdirs();
        }

        try (FileOutputStream fos = new FileOutputStream(targetFile)) {
            fos.write(data);
        } catch (IOException e) {
            log.error("Erreur lors de l'écriture du fichier dans le stockage physique", e);
            throw new RuntimeException("Échec de la sauvegarde du document dans le stockage", e);
        }
    }

    public record CertificateResponse(
            UUID certificateId,
            UUID sessionId,
            UUID driverId,
            Instant issuedAt,
            String issuedBy,
            String ruleVersion,
            String documentHash,
            String secureAccessUrl,
            String status
    ) {}

    public record CertificateVerificationResult(
            boolean isValid,
            UUID certificateId,
            Instant issuedAt,
            String issuedBy,
            String ruleVersion,
            String documentHash,
            String status
    ) {}
}
