package com.pedropacheco.nutrition.backend.userAuth.service;

import java.time.Instant;

/** Transient response data; never persisted or logged. */
public final class SessionCredentials {
    private final String token;
    private final String refreshToken;
    private final Instant accessTokenExpiresAt;
    private final Instant refreshTokenExpiresAt;
    public SessionCredentials(String token, String refreshToken, Instant accessExpiry, Instant refreshExpiry) {
        this.token = token; this.refreshToken = refreshToken;
        this.accessTokenExpiresAt = accessExpiry; this.refreshTokenExpiresAt = refreshExpiry;
    }
    public String getToken() { return token; }
    public String getRefreshToken() { return refreshToken; }
    public Instant getAccessTokenExpiresAt() { return accessTokenExpiresAt; }
    public Instant getRefreshTokenExpiresAt() { return refreshTokenExpiresAt; }
}
