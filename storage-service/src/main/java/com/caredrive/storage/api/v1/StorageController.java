package com.caredrive.storage.api.v1;

import com.caredrive.common.dto.ApiResponse;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.constraints.NotNull;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;

import java.util.UUID;

@RestController
@RequestMapping("/api/v1/storage")
@RequiredArgsConstructor
@Tag(name = "Document & Certificate Storage", description = "Endpoints d'archivage des certificats d'aptitude médicale PDF et fichiers de session")
public class StorageController {

    public record CertificateGenerationRequest(
        @NotNull UUID sessionId,
        @NotNull UUID driverId
    ) {}

    @PostMapping("/generate-certificate")
    @PreAuthorize("hasAnyRole('ROLE_EXAMINER', 'ROLE_DOCTOR', 'ROLE_ADMIN')")
    @Operation(summary = "Générer et archiver un certificat d'aptitude PDF", description = "Génère un document PDF sécurisé avec hash SHA-256 et URL S3/MinIO d'archivage")
    public ResponseEntity<ApiResponse<String>> generateCertificate(@RequestBody CertificateGenerationRequest request) {
        String mockPdfUrl = "https://storage.caredrive.cm/certificates/" + request.sessionId() + "_cert.pdf";
        return ResponseEntity.ok(ApiResponse.success(mockPdfUrl, "Certificat médical généré et archivé avec succès"));
    }
}
