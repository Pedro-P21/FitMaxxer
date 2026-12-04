package com.pedropacheco.nutrition.backend.userAuth.domain;

import jakarta.persistence.*;
import java.util.Objects;

@Embeddable
public class RefreshTokenHash {
    @Column(name = "token_hash", nullable = false, unique = true, length = 64)
    private String value;
    protected RefreshTokenHash() {}
    public RefreshTokenHash(String value) {
        if (value == null || !value.matches("[a-f0-9]{64}"))
            throw new IllegalArgumentException("Invalid refresh credential hash.");
        this.value = value;
    }
    public String getValue() { return value; }
    @Override public boolean equals(Object other) {
        return other instanceof RefreshTokenHash hash && Objects.equals(value, hash.value);
    }
    @Override public int hashCode() { return Objects.hash(value); }
}
