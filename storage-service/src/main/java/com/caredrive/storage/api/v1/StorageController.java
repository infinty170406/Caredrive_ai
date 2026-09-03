package com.caredrive.storage.api.v1;

import com.caredrive.common.dto.ApiResponse;
import com.caredrive.common.security.SecurityUtils;
import com.caredrive.storage.service.StorageService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.constraints.NotNull;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;

import java.util.UUID;

@RestController
@RequiredArgsConstructor
@Tag(name = "Document & Certificate Storage", description = "Endpoints d'archivage des certificats d'aptitude médicale PDF et vérification d'authenticité")
public class StorageController {

    private final StorageService storageService;

    public record CertificateGenerationRequest(
        @NotNull UUID sessionId,
        @NotNull UUID driverId
    ) {}

    @PostMapping("/api/v1/storage/generate-certificate")
    @PreAuthorize("hasAnyRole('ROLE_EXAMINER', 'ROLE_DOCTOR', 'ROLE_ADMIN')")
    @Operation(summary = "Générer et archiver un certificat d'aptitude PDF", description = "Génère un document PDF réel sécurisé avec SHA-256 et URL signée temporaire")
    public ResponseEntity<ApiResponse<StorageService.CertificateResponse>> generateCertificate(@RequestBody CertificateGenerationRequest request) {
        String issuedBy = SecurityUtils.getAuthenticatedExaminerId();
        if (issuedBy == null || issuedBy.isBlank()) {
            issuedBy = "SYSTEM_EXAMINER";
        }
        StorageService.CertificateResponse response = storageService.generateAndStoreCertificate(request.sessionId(), request.driverId(), issuedBy);
        return ResponseEntity.ok(ApiResponse.success(response, "Certificat médical PDF généré et archivé avec succès"));
    }

    @GetMapping("/api/v1/certificates/verify/{certificateId}")
    @Operation(summary = "Vérification publique limitée d'un certificat", description = "Vérifie l'authenticité et le hash SHA-256 d'un certificat sans exposer de données médicales privées")
    public ResponseEntity<ApiResponse<StorageService.CertificateVerificationResult>> verifyCertificate(@PathVariable UUID certificateId) {
        StorageService.CertificateVerificationResult result = storageService.verifyCertificate(certificateId);
        if (!result.isValid()) {
            return ResponseEntity.status(404).body(ApiResponse.error("Certificat inexistant ou invalide"));
        }
        return ResponseEntity.ok(ApiResponse.success(result, "Certificat authentique vérifié"));
    }
}
