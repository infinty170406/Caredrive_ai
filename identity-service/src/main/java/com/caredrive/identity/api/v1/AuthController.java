package com.caredrive.identity.api.v1;

import com.caredrive.common.dto.ApiResponse;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.constraints.NotBlank;
import lombok.RequiredArgsConstructor;
import org.springframework.data.redis.core.StringRedisTemplate;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.time.Duration;

@RestController
@RequestMapping("/api/v1/auth")
@RequiredArgsConstructor
@Tag(name = "Authentication & Identity", description = "Endpoints de gestion d'accès Keycloak, rafraîchissement de jeton et révocation")
public class AuthController {

    private final StringRedisTemplate redisTemplate;

    public record TokenRevocationRequest(
        @NotBlank String jwtTokenId,
        long expiresInSeconds
    ) {}

    @PostMapping("/revoke-token")
    @Operation(summary = "Révoquer un jeton JWT", description = "Blackliste un jeton révoqué dans le cache Redis jusqu'à son expiration")
    public ResponseEntity<ApiResponse<String>> revokeToken(@RequestBody TokenRevocationRequest request) {
        String key = "auth:blacklist:" + request.jwtTokenId();
        redisTemplate.opsForValue().set(key, "revoked", Duration.ofSeconds(request.expiresInSeconds()));
        return ResponseEntity.ok(ApiResponse.success("Jeton révoqué et blacklisté avec succès"));
    }

    @GetMapping("/verify-token/{tokenId}")
    @Operation(summary = "Vérifier le statut de révocation", description = "Vérifie si un JTI est révoqué dans le cache Redis")
    public ResponseEntity<ApiResponse<Boolean>> isTokenRevoked(@PathVariable String tokenId) {
        Boolean isBlacklisted = redisTemplate.hasKey("auth:blacklist:" + tokenId);
        return ResponseEntity.ok(ApiResponse.success(isBlacklisted != null && isBlacklisted));
    }
}
