package com.caredrive.notification.api.v1;

import com.caredrive.common.dto.ApiResponse;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.constraints.NotBlank;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/notifications")
@RequiredArgsConstructor
@Tag(name = "Notification Dispatcher", description = "Endpoints d'envoi et de traçabilité des notifications (SMS, Email, Push)")
public class NotificationController {

    public record SendNotificationRequest(
        @NotBlank String recipient,
        @NotBlank String channel, // SMS, EMAIL, PUSH
        String subject,
        @NotBlank String messageBody
    ) {}

    @PostMapping("/send")
    @PreAuthorize("hasAnyRole('ROLE_EXAMINER', 'ROLE_ADMIN')")
    @Operation(summary = "Envoyer une notification", description = "Dispatche une notification à un conducteur ou examinateur médical")
    public ResponseEntity<ApiResponse<String>> sendNotification(@RequestBody SendNotificationRequest request) {
        return ResponseEntity.ok(ApiResponse.success("Notification transmise avec succès via canal " + request.channel()));
    }
}
