package com.pedropacheco.nutrition.backend.userAuth.factory;

import com.pedropacheco.nutrition.backend.userAuth.domain.RefreshTokenHash;
import com.pedropacheco.nutrition.backend.userAuth.exception.InvalidRefreshTokenException;
import org.springframework.stereotype.Component;
import java.nio.charset.StandardCharsets;
import java.security.*;
import java.util.*;

@Component
public class RefreshTokenFactory {
    private final SecureRandom random = new SecureRandom();
    // Deliberately not a record: its generated toString must never reveal a raw token.
    public static final class GeneratedToken {
        private final String raw;
        private final RefreshTokenHash hash;
        private GeneratedToken(String raw, RefreshTokenHash hash) { this.raw = raw; this.hash = hash; }
        public String raw() { return raw; }
        public RefreshTokenHash hash() { return hash; }
    }
    public GeneratedToken generate() {
        byte[] bytes = new byte[32]; random.nextBytes(bytes);
        String raw = Base64.getUrlEncoder().withoutPadding().encodeToString(bytes);
        return new GeneratedToken(raw, hash(raw));
    }
    public RefreshTokenHash hash(String raw) {
        if (raw == null || !raw.matches("[A-Za-z0-9_-]{43}"))
            throw new InvalidRefreshTokenException();
        try {
            return new RefreshTokenHash(HexFormat.of().formatHex(MessageDigest.getInstance("SHA-256")
                    .digest(raw.getBytes(StandardCharsets.UTF_8))));
        } catch (NoSuchAlgorithmException impossible) { throw new IllegalStateException(impossible); }
    }
}
