package com.pedropacheco.nutrition.backend.userAuth.service;

import com.pedropacheco.nutrition.backend.userAuth.domain.*;
import com.pedropacheco.nutrition.backend.userAuth.exception.InvalidRefreshTokenException;
import com.pedropacheco.nutrition.backend.userAuth.factory.*;
import com.pedropacheco.nutrition.backend.userAuth.repository.RefreshSessionRepository;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.TransactionDefinition;
import org.springframework.transaction.support.TransactionTemplate;
import java.time.*;
import java.util.UUID;

@Service
public class AuthSessionService {
    private final UserAuthService users;
    private final JwtTokenService jwt;
    private final RefreshTokenFactory tokens;
    private final RefreshSessionFactory factory;
    private final RefreshSessionRepository repository;
    private final Clock clock;
    private final Duration inactivity;
    private final TransactionTemplate transaction;
    public AuthSessionService(UserAuthService users, JwtTokenService jwt, RefreshTokenFactory tokens,
            RefreshSessionFactory factory, RefreshSessionRepository repository, Clock clock,
            PlatformTransactionManager manager, @Value("${app.auth.refresh-inactivity:P30D}") Duration inactivity) {
        if (inactivity.isNegative() || inactivity.isZero()) throw new IllegalArgumentException("Refresh lifetime must be positive.");
        this.users = users; this.jwt = jwt; this.tokens = tokens; this.factory = factory;
        this.repository = repository; this.clock = clock; this.inactivity = inactivity;
        transaction = new TransactionTemplate(manager);
        // A rejection is translated to an exception only after this independent transaction commits.
        transaction.setPropagationBehavior(TransactionDefinition.PROPAGATION_REQUIRES_NEW);
    }
    public SessionCredentials login(String identifier, String password) {
        UserId owner = users.verifyCredentials(identifier, password);
        return transaction.execute(status -> {
            Instant now = clock.instant(); Instant expiry = now.plus(inactivity);
            var generated = tokens.generate();
            repository.save(factory.create(owner, generated.hash(), now, expiry));
            return issue(owner, generated.raw(), expiry);
        });
    }
    public SessionCredentials refresh(String raw) {
        var hash = tokens.hash(raw);
        SessionCredentials outcome = transaction.execute(status -> {
            UUID id = repository.findIdByTokenHash(hash.getValue()).orElse(null);
            if (id == null) return null;
            RefreshSession session = repository.findLockedById(id).orElse(null);
            if (session == null) return null;
            // Read time after acquiring the lock, so waiting never extends an expired session.
            Instant now = clock.instant(); Instant expiry = now.plus(inactivity);
            var generated = tokens.generate();
            if (!session.rotate(hash, factory.createCredential(generated.hash(), now, expiry), now, expiry)) return null;
            return issue(session.getOwner(), generated.raw(), expiry);
        });
        if (outcome == null) throw new InvalidRefreshTokenException();
        return outcome;
    }
    public void logout(String raw) {
        var hash = tokens.hash(raw);
        transaction.executeWithoutResult(status -> repository.findIdByTokenHash(hash.getValue())
                .flatMap(repository::findLockedById).ifPresent(session -> session.revoke(clock.instant())));
    }
    private SessionCredentials issue(UserId owner, String refresh, Instant expiry) {
        var access = jwt.issueAccessCredentials(owner.getValue());
        return new SessionCredentials(access.token(), refresh, access.expiresAt(), expiry);
    }
}
