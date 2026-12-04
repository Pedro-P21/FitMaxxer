package com.pedropacheco.nutrition.backend.userAuth.dto;

import com.pedropacheco.nutrition.backend.userAuth.service.SessionCredentials;
import java.time.Instant;

public class LoginResponseDTO {
    private final String token;
    private final String refreshToken;
    private final Instant accessTokenExpiresAt;
    private final Instant refreshTokenExpiresAt;

    public LoginResponseDTO(SessionCredentials credentials) {
        token = credentials.getToken();
        refreshToken = credentials.getRefreshToken();
        accessTokenExpiresAt = credentials.getAccessTokenExpiresAt();
        refreshTokenExpiresAt = credentials.getRefreshTokenExpiresAt();
    }
    public String getToken() { return token; }
    public String getType() { return "Bearer"; }
    public String getRefreshToken() { return refreshToken; }
    public Instant getAccessTokenExpiresAt() { return accessTokenExpiresAt; }
    public Instant getRefreshTokenExpiresAt() { return refreshTokenExpiresAt; }
}
