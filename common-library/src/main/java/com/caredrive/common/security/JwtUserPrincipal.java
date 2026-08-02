package com.caredrive.common.security;

import java.util.List;

public record JwtUserPrincipal(
    String userId,
    String firstName,
    String lastName,
    List<String> roles,
    String email
) {
    public boolean hasRole(String role) {
        return roles != null && roles.contains(role);
    }
}
