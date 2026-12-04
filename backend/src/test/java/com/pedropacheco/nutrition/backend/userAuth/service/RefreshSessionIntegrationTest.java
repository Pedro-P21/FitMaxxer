package com.pedropacheco.nutrition.backend.userAuth.service;

import com.pedropacheco.nutrition.backend.userAuth.exception.InvalidRefreshTokenException;
import com.pedropacheco.nutrition.backend.userAuth.factory.RefreshTokenFactory;
import com.pedropacheco.nutrition.backend.userAuth.repository.RefreshSessionRepository;
import org.junit.jupiter.api.*;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.http.MediaType;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.security.authentication.BadCredentialsException;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.context.bean.override.mockito.MockitoSpyBean;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;
import tools.jackson.databind.ObjectMapper;
import java.time.*;
import java.util.*;
import java.util.concurrent.*;
import java.util.concurrent.atomic.AtomicReference;
import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.Mockito.*;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

@SpringBootTest
@AutoConfigureMockMvc
class RefreshSessionIntegrationTest {
    @Autowired AuthSessionService sessions;
    @Autowired UserAuthService users;
    @Autowired RefreshSessionRepository repository;
    @Autowired RefreshTokenFactory tokens;
    @Autowired RefreshSessionCleanupService cleanup;
    @Autowired JdbcTemplate jdbc;
    @Autowired PlatformTransactionManager manager;
    @Autowired MockMvc mvc;
    @Autowired ObjectMapper json;
    @MockitoBean Clock clock;
    @MockitoSpyBean JwtTokenService jwt;
    private final AtomicReference<Instant> now = new AtomicReference<>();
    private String owner;

    @BeforeEach void prepare() {
        repository.deleteAll();
        now.set(Instant.now().truncatedTo(java.time.temporal.ChronoUnit.SECONDS));
        when(clock.instant()).thenAnswer(invocation -> now.get());
        when(clock.getZone()).thenReturn(ZoneOffset.UTC);
        owner = "refresh" + UUID.randomUUID().toString().substring(0, 8);
        users.registerUser(owner + "@example.com", "Password123!", owner);
    }
    SessionCredentials login() { return sessions.login(owner, "Password123!"); }
    void advance(int days) { now.updateAndGet(value -> value.plus(Duration.ofDays(days))); }

    @Test void loginReturnsPairAndProtectedEndpointsStillAcceptAccessJwt() throws Exception {
        String body = mvc.perform(post("/api/auth/login").contentType(MediaType.APPLICATION_JSON)
                .content(json.writeValueAsString(Map.of("identifier", owner, "password", "Password123!"))))
                .andExpect(status().isOk()).andExpect(header().string("Cache-Control", "no-store"))
                .andExpect(jsonPath("$.type").value("Bearer"))
                .andExpect(jsonPath("$.refreshToken").isString())
                .andExpect(jsonPath("$.accessTokenExpiresAt").isString())
                .andExpect(jsonPath("$.refreshTokenExpiresAt").isString())
                .andReturn().getResponse().getContentAsString();
        var data = json.readTree(body);
        mvc.perform(get("/api/profiles").header("Authorization", "Bearer " + data.get("token").asText()))
                .andExpect(status().isNotFound());
        String refresh = data.get("refreshToken").asText();
        mvc.perform(post("/api/auth/refresh").contentType(MediaType.APPLICATION_JSON)
                .content(json.writeValueAsString(Map.of("refreshToken", refresh))))
                .andExpect(status().isOk()).andExpect(header().string("Cache-Control", "no-store"));
        mvc.perform(post("/api/auth/refresh").contentType(MediaType.APPLICATION_JSON)
                .content(json.writeValueAsString(Map.of("refreshToken", refresh))))
                .andExpect(status().isUnauthorized()).andExpect(content().contentTypeCompatibleWith(MediaType.APPLICATION_PROBLEM_JSON));
    }
    @Test void onlyHashesAreStoredAndRotationExtendsSlidingExpiry() {
        var first = login();
        assertEquals(now.get().plusSeconds(900), first.getAccessTokenExpiresAt());
        assertEquals(now.get().plus(Duration.ofDays(30)), first.getRefreshTokenExpiresAt());
        String hash = jdbc.queryForObject("select token_hash from auth_refresh_credentials", String.class);
        assertEquals(tokens.hash(first.getRefreshToken()).getValue(), hash);
        assertNotEquals(first.getRefreshToken(), hash);
        advance(29);
        var next = sessions.refresh(first.getRefreshToken());
        assertNotEquals(first.getRefreshToken(), next.getRefreshToken());
        assertEquals(now.get().plus(Duration.ofDays(30)), next.getRefreshTokenExpiresAt());
        advance(29);
        var third = sessions.refresh(next.getRefreshToken());
        advance(29);
        assertDoesNotThrow(() -> sessions.refresh(third.getRefreshToken()));
        assertEquals(1, repository.count());
    }
    @Test void replayRevocationCommitsEvenWhenAnOuterCallerRollsBack() {
        var first = login(); var replacement = sessions.refresh(first.getRefreshToken());
        new TransactionTemplate(manager).executeWithoutResult(status -> {
            assertThrows(InvalidRefreshTokenException.class, () -> sessions.refresh(first.getRefreshToken()));
            status.setRollbackOnly();
        });
        assertEquals(1, jdbc.queryForObject("select count(*) from auth_refresh_sessions where revoked_at is not null", Integer.class));
        assertThrows(InvalidRefreshTokenException.class, () -> sessions.refresh(replacement.getRefreshToken()));
    }
    @Test void logoutRevokesOnlyOneDeviceAndIsIdempotentEvenWithConsumedCredential() {
        var phone = login(); var other = login();
        var rotatedPhone = sessions.refresh(phone.getRefreshToken());
        sessions.logout(phone.getRefreshToken());
        assertDoesNotThrow(() -> sessions.logout(phone.getRefreshToken()));
        assertThrows(InvalidRefreshTokenException.class, () -> sessions.refresh(rotatedPhone.getRefreshToken()));
        assertDoesNotThrow(() -> sessions.refresh(other.getRefreshToken()));
    }
    @Test void rejectsExpiredUnknownMalformedAndWrongPasswordWithoutCreatingSessions() throws Exception {
        assertThrows(BadCredentialsException.class, () -> sessions.login(owner, "wrong"));
        assertEquals(0, repository.count());
        var first = login(); advance(30);
        assertThrows(InvalidRefreshTokenException.class, () -> sessions.refresh(first.getRefreshToken()));
        assertThrows(InvalidRefreshTokenException.class, () -> sessions.refresh(tokens.generate().raw()));
        assertThrows(InvalidRefreshTokenException.class, () -> sessions.refresh(null));
        mvc.perform(post("/api/auth/refresh").contentType(MediaType.APPLICATION_JSON).content("{}"))
                .andExpect(status().isUnauthorized());
        mvc.perform(post("/api/auth/logout").contentType(MediaType.APPLICATION_JSON)
                .content(json.writeValueAsString(Map.of("refreshToken", tokens.generate().raw()))))
                .andExpect(status().isNoContent());
    }
    @Test void issuanceFailureRollsBackCredentialConsumptionAndReplacement() {
        var first = login();
        doThrow(new IllegalStateException("Issuance unavailable")).when(jwt).issueAccessCredentials(anyString());
        try {
            assertThrows(IllegalStateException.class, () -> sessions.refresh(first.getRefreshToken()));
            assertEquals(1, jdbc.queryForObject("select count(*) from auth_refresh_credentials", Integer.class));
            assertEquals(0, jdbc.queryForObject("select count(*) from auth_refresh_credentials where consumed_at is not null", Integer.class));
        } finally { doCallRealMethod().when(jwt).issueAccessCredentials(anyString()); }
        assertDoesNotThrow(() -> sessions.refresh(first.getRefreshToken()));
    }
    @Test void concurrentReuseAllowsOneRotationThenRevokesItsSession() throws Exception {
        var first = login();
        var start = new CountDownLatch(1);
        try (var executor = Executors.newFixedThreadPool(2)) {
            Callable<SessionCredentials> call = () -> {
                assertTrue(start.await(5, TimeUnit.SECONDS));
                try { return sessions.refresh(first.getRefreshToken()); }
                catch (InvalidRefreshTokenException rejected) { return null; }
            };
            var a = executor.submit(call); var b = executor.submit(call); start.countDown();
            var resultA = a.get(10, TimeUnit.SECONDS); var resultB = b.get(10, TimeUnit.SECONDS);
            assertTrue((resultA == null) != (resultB == null));
            var winner = resultA == null ? resultB : resultA;
            assertThrows(InvalidRefreshTokenException.class, () -> sessions.refresh(winner.getRefreshToken()));
        }
    }
    @Test void cleanupKeepsUnexpiredReplayHistoryAndDeletesExpiredSessions() {
        var first = login(); advance(10); var next = sessions.refresh(first.getRefreshToken());
        cleanup.cleanup();
        assertEquals(2, jdbc.queryForObject("select count(*) from auth_refresh_credentials", Integer.class));
        advance(20); cleanup.cleanup();
        assertEquals(1, repository.count());
        assertEquals(1, jdbc.queryForObject("select count(*) from auth_refresh_credentials", Integer.class));
        advance(10); cleanup.cleanup();
        assertEquals(0, repository.count());
        assertEquals(0, jdbc.queryForObject("select count(*) from auth_refresh_credentials", Integer.class));
        assertThrows(InvalidRefreshTokenException.class, () -> sessions.refresh(next.getRefreshToken()));
    }
}
