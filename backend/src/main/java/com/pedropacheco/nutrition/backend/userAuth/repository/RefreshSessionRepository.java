package com.pedropacheco.nutrition.backend.userAuth.repository;

import com.pedropacheco.nutrition.backend.userAuth.domain.RefreshSession;
import jakarta.persistence.LockModeType;
import jakarta.persistence.QueryHint;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.*;
import org.springframework.data.repository.query.Param;
import java.time.Instant;
import java.util.*;

public interface RefreshSessionRepository extends JpaRepository<RefreshSession, UUID> {
    @Query("select s.id from RefreshSession s join s.credentials c where c.hash.value = :hash")
    Optional<UUID> findIdByTokenHash(@Param("hash") String hash);
    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @QueryHints(@QueryHint(name = "jakarta.persistence.lock.timeout", value = "2000"))
    @Query("select s from RefreshSession s where s.id = :id")
    Optional<RefreshSession> findLockedById(@Param("id") UUID id);
    @Query("select distinct s.id from RefreshSession s join s.credentials c where s.expiresAt <= :now or c.expiresAt <= :now")
    List<UUID> findCleanupCandidates(@Param("now") Instant now, Pageable pageable);
}
