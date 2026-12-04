package com.pedropacheco.nutrition.backend.userAuth.service;

import com.pedropacheco.nutrition.backend.userAuth.repository.RefreshSessionRepository;
import org.springframework.data.domain.PageRequest;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;
import java.time.Clock;

@Service
public class RefreshSessionCleanupService {
    private final RefreshSessionRepository repository;
    private final Clock clock;
    private final TransactionTemplate transaction;
    public RefreshSessionCleanupService(RefreshSessionRepository repository, Clock clock, PlatformTransactionManager manager) {
        this.repository = repository; this.clock = clock; transaction = new TransactionTemplate(manager);
    }
    @Scheduled(fixedDelayString = "${app.auth.cleanup-delay:PT1H}", initialDelayString = "${app.auth.cleanup-delay:PT1H}")
    public void cleanup() {
        // Bounded batches, with one short lock/transaction per session.
        var ids = repository.findCleanupCandidates(clock.instant(), PageRequest.of(0, 100));
        for (var id : ids) transaction.executeWithoutResult(status -> repository.findLockedById(id).ifPresent(session -> {
            var now = clock.instant();
            if (session.isExpired(now)) repository.delete(session);
            else session.removeExpiredCredentials(now);
        }));
    }
}
