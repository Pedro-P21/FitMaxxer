package com.pedropacheco.nutrition.backend.userAuth.domain;

import jakarta.persistence.*;
import java.time.Instant;
import java.util.*;

@Entity
@Table(name = "auth_refresh_sessions", indexes = @Index(name = "idx_refresh_session_expiry", columnList = "expires_at"))
public class RefreshSession {
    @Id private UUID id;
    @Embedded @AttributeOverride(name = "userID", column = @Column(name = "owner_id", nullable = false))
    private UserId owner;
    @Column(nullable = false) private Instant createdAt;
    @Column(name = "expires_at", nullable = false) private Instant expiresAt;
    private Instant revokedAt;
    @OneToMany(cascade = CascadeType.ALL, orphanRemoval = true)
    @JoinColumn(name = "session_id", nullable = false)
    private List<RefreshCredential> credentials = new ArrayList<>();
    protected RefreshSession() {}
    public RefreshSession(UserId owner, Instant now, Instant expiresAt, RefreshCredential credential) {
        if (owner == null || credential == null || now == null || expiresAt == null || !expiresAt.isAfter(now))
            throw new IllegalArgumentException("Invalid refresh session.");
        this.id = UUID.randomUUID(); this.owner = owner; this.createdAt = now;
        this.expiresAt = expiresAt; credentials.add(credential);
    }
    public UUID getId() { return id; }
    public UserId getOwner() { return owner; }
    public boolean isRevoked() { return revokedAt != null; }
    public boolean isExpired(Instant now) { return !expiresAt.isAfter(now); }
    public void revoke(Instant now) { if (revokedAt == null) revokedAt = now; }
    public boolean rotate(RefreshTokenHash previous, RefreshCredential replacement, Instant now, Instant newExpiry) {
        if (isRevoked() || isExpired(now)) return false;
        RefreshCredential credential = credentials.stream().filter(c -> c.matches(previous)).findFirst().orElse(null);
        if (credential == null || credential.isExpired(now)) return false;
        if (credential.isConsumed()) { revoke(now); return false; }
        credential.consume(now);
        credentials.add(replacement);
        expiresAt = newExpiry;
        removeExpiredCredentials(now);
        return true;
    }
    public void removeExpiredCredentials(Instant now) { credentials.removeIf(c -> c.isExpired(now)); }
}
