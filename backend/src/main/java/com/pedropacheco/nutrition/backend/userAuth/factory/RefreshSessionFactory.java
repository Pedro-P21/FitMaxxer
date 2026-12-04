package com.pedropacheco.nutrition.backend.userAuth.factory;

import com.pedropacheco.nutrition.backend.userAuth.domain.*;
import org.springframework.stereotype.Component;
import java.time.Instant;

@Component
public class RefreshSessionFactory {
    public RefreshCredential createCredential(RefreshTokenHash hash, Instant now, Instant expiry) {
        return new RefreshCredential(hash, now, expiry);
    }
    public RefreshSession create(UserId owner, RefreshTokenHash hash, Instant now, Instant expiry) {
        return new RefreshSession(owner, now, expiry, createCredential(hash, now, expiry));
    }
}
