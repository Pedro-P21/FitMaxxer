package com.pedropacheco.nutrition.backend.userAuth.domain;

import jakarta.persistence.*;
import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "auth_refresh_credentials", indexes = @Index(name = "idx_refresh_credential_expiry", columnList = "expires_at"))
public class RefreshCredential {
    @Id private UUID id;
    @Embedded private RefreshTokenHash hash;
    @Column(nullable = false) private Instant issuedAt;
    @Column(name = "expires_at", nullable = false) private Instant expiresAt;
    private Instant consumedAt;
    protected RefreshCredential() {}
    public RefreshCredential(RefreshTokenHash hash, Instant issuedAt, Instant expiresAt) {
        if (hash == null || issuedAt == null || expiresAt == null || !expiresAt.isAfter(issuedAt))
            throw new IllegalArgumentException("Invalid refresh credential.");
        this.id = UUID.randomUUID(); this.hash = hash; this.issuedAt = issuedAt; this.expiresAt = expiresAt;
    }
    boolean matches(RefreshTokenHash candidate) { return hash.equals(candidate); }
    boolean isConsumed() { return consumedAt != null; }
    boolean isExpired(Instant now) { return !expiresAt.isAfter(now); }
    void consume(Instant now) { consumedAt = now; }
}
