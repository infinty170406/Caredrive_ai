package com.caredrive.common.security;

import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.security.oauth2.jwt.Jwt;

import java.util.Collections;
import java.util.List;
import java.util.Map;

public class SecurityUtils {

    @SuppressWarnings("unchecked")
    public static JwtUserPrincipal getCurrentUser() {
        Authentication authentication = SecurityContextHolder.getContext().getAuthentication();
        if (authentication == null || !(authentication.getPrincipal() instanceof Jwt jwt)) {
            return new JwtUserPrincipal("anonymous", "Anonymous", "User", Collections.emptyList(), "");
        }

        String userId = jwt.getSubject();
        String firstName = jwt.getClaimAsString("given_name");
        String lastName = jwt.getClaimAsString("family_name");
        String email = jwt.getClaimAsString("email");

        Map<String, Object> realmAccess = jwt.getClaimAsMap("realm_access");
        List<String> roles = Collections.emptyList();
        if (realmAccess != null && realmAccess.containsKey("roles")) {
            roles = (List<String>) realmAccess.get("roles");
        }

        return new JwtUserPrincipal(userId, firstName != null ? firstName : "", lastName != null ? lastName : "", roles, email != null ? email : "");
    }
}
