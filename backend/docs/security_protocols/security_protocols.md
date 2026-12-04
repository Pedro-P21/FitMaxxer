# Security protocols

## Token flow diagram

[View the happy-path token flow](token_flow.svg) · [PlantUML source](token_flow.puml)

The diagram covers login, protected access, automatic credential rotation, and logout.

## Authentication model

The mobile client uses a 15-minute signed JWT access token and an opaque refresh token. Each successful login creates a separate, persisted device session. Refresh tokens have a **30-day sliding inactivity expiry**: successful renewal replaces both credentials and sets refresh expiry to 30 days after that renewal. There is no absolute session lifetime. A user who keeps renewing within this window can remain signed in indefinitely.

Spring Security remains stateless for protected HTTP requests: it validates the bearer JWT rather than creating an HTTP session or looking up the refresh session for every API call. Refresh-session persistence exists specifically for renewal, logout, expiry, and replay detection.

## Registration and passwords

`POST /api/auth/register` accepts `email`, `password`, and `userId` and returns `201 Created`. `UserAuthService.registerUser` hashes the password with BCrypt, constructs the account through `UserFactory`, checks uniqueness, and saves it. Invalid or duplicate account values return `400 Bad Request`.

BCrypt generates a salt and stores its salt and work factor within the hash. Login checks the submitted password with `PasswordEncoder.matches`; no password is decrypted. Raw passwords are never stored in refresh-session tables or token claims. The app automatically calls login after successful registration; registration itself does not create credentials.

## Login and credential response

`POST /api/auth/login` accepts `identifier` (email or user ID) and `password`. `UserAuthService.verifyCredentials` checks the account and password. `AuthSessionService.login` creates the session and issues credentials in one database transaction. Failed issuance rolls back session persistence. A wrong identifier or password returns `401 Unauthorized`.

Login and refresh return this JSON shape, with `Cache-Control: no-store`:

```json
{
  "token": "<signed access JWT>",
  "type": "Bearer",
  "refreshToken": "<opaque random refresh credential>",
  "accessTokenExpiresAt": "<UTC timestamp>",
  "refreshTokenExpiresAt": "<UTC timestamp>"
}
```

The existing `token` and `type` fields retain their meaning. Each login creates an independent session, allowing multiple devices to remain signed in. The optional CLI continues using `UserAuthService.authenticate` to obtain an access token; it does not create mobile refresh sessions.

## Access tokens and authorization

`JwtTokenService` signs HS256 JWTs using the configured application clock and `JWT_SECRET`. Access claims are:

- `iss` and `aud`: `fitmaxxer-api`;
- `sub`: the authenticated user's stable ID;
- `iat` and `exp`: issue and expiry times;
- `token_use`: `access`.

The client sends `Authorization: Bearer <token>` on protected requests. Spring Security validates the signature, issuer, audience, access-token type, subject, and timestamps using its configured JWT validators, including the framework's timestamp clock-skew allowance. Controllers derive ownership from the verified subject, rather than accepting a client-selected owner.

JWTs are signed, not encrypted. Claims must not contain passwords, refresh tokens, the signing secret, or sensitive profile information. Refresh credentials are never accepted as bearer JWTs.

`app.jwt.access-token-lifetime` defaults to `PT15M`. `JWT_SECRET`, supplied through `app.jwt.secret`, must contain at least 32 UTF-8 bytes. The server refuses to start without a sufficiently long key. Every instance using the same issuer must use the same signing key. A backend restart preserves sessions when its database and signing key are preserved. Replacing the signing key invalidates previously issued access tokens; existing refresh sessions can still obtain access tokens signed with the replacement key. Revoking those sessions requires a separate action.

## Refresh persistence and aggregate ownership

`RefreshSession` is the aggregate root. It owns a unidirectional collection of `RefreshCredential` entities; credentials do not hold a session object reference. The root controls consumption, replacement, revocation, and removal of expired credential history. `RefreshTokenHash` is an immutable value object. Factories construct fresh hashes, credentials, and sessions instead of modifying value objects.

| Table | Stored data |
| --- | --- |
| `auth_refresh_sessions` | Session ID, owner ID, creation time, current inactivity expiry, optional revocation time |
| `auth_refresh_credentials` | Credential ID, owning session join column, unique SHA-256 hash, issue time, original expiry, optional consumption time |

`RefreshTokenFactory` creates 32 cryptographically random bytes encoded as unpadded Base64URL. The raw credential is returned only to the client. The database stores its SHA-256 hash. Unlike human-chosen passwords, these credentials have sufficient random entropy for a fast cryptographic hash; BCrypt remains the password hashing mechanism. Expiry indexes support cleanup and the unique hash supports credential lookup.

These are additive tables. The development database does not need to be dropped. The existing development `ddl-auto=update` configuration creates the mappings on startup.

## Renewal and replay detection

`POST /api/auth/refresh` accepts `{ "refreshToken": "<current refresh token>" }`. It does not require an access token and the client sends no Authorization header. Expired access tokens cannot be used in place of refresh credentials.

1. Hash the submitted credential, start an independent transaction, and look up its session ID.
2. Acquire a short pessimistic write lock on that session row. Other device sessions remain independent. Read the current time after acquiring the lock.
3. Reject unknown, expired, or revoked sessions and expired credentials.
4. For an unused credential, mark it consumed, create a replacement credential, extend inactivity expiry by 30 days, and issue a new access JWT. Commit these changes together.
5. If an unexpired consumed credential is reused, revoke the session and return a rejection outcome from the transaction. **Commit the revocation first, then throw the authentication error outside the transaction.** An outer caller's rollback must not undo replay revocation.
6. Return `401 Unauthorized` for definitive credential rejection. Database or signing failures roll back the transaction; transient lock contention returns `409 Conflict` and does not consume a credential.

`AuthSessionService` uses `TransactionTemplate` with `REQUIRES_NEW` to keep this boundary explicit. It is an application service, not an HTTP session manager. Session-row locks serialize competing renewals and logout on the same device session. They do not lock the whole database. If two requests submit the same refresh token, one may rotate it and the next detects reuse, revoking that session. The client prevents ordinary concurrent requests from producing duplicate renewals.

Consumed credentials remain until their **original expiry**, so reuse can be detected after rotation. An already expired old credential is rejected without requiring retained history. There is no grace period or idempotent recovery for consumed credentials. If rotation commits but its response is lost, the client may need to sign in again: retrying the consumed credential revokes that session.

## Mobile storage and request coordination

`SessionCredentials` represents the complete credential pair and expiry timestamps. `SecureTokenStore` serializes the pair into one JSON secure-storage value, `fitmaxxer.sessionCredentials`, using `flutter_secure_storage` and platform-protected storage (iOS Keychain and Android's secure storage implementation). The access token is also held in memory by `ApiClient`. Neither credential nor the password is stored in ordinary preferences or application logs.

The previous `fitmaxxer.accessToken` entry is removed. An existing access-only installation requires one login to obtain its first refresh credential.

`SessionProvider` coordinates renewal:

- On startup, restore the pair. If access has expired but refresh is still valid, renew before loading the profile.
- Before protected requests, ensure a locally unexpired access token is available. Access expiry alone does not clear the session. Renewal is driven by requests rather than a background expiry/logout timer.
- Concurrent requests await the same in-flight renewal and then continue as separate requests. Store the replacement pair before sending subsequent protected requests.
- If a protected request returns `401`, renew (or use a token already renewed by another request) and retry that request once. A second `401` ends the session; refresh requests cannot recursively trigger refresh.
- Do not renew for `403`, server failures, or connection failures. Do not automatically retry a write whose response was lost to a timeout or connection failure.
- A definitive refresh `401` or expired refresh credential clears the pair and opens the existing session-expired flow. Offline/transient renewal failure retains credentials and shows a retry/connection error.
- Session-generation guards prevent a late response from restoring a logged-out session, overwriting a newer login, or retrying an old request under another account. Secure-storage writes and deletion are serialized so logout cannot be undone by an in-flight write.

Profile screens compare session identity rather than access-token strings, so normal credential rotation does not discard valid profile loads or saves. Existing loading, error, and onboarding flows remain in use; there is no new session-management screen.

## Logout

`POST /api/auth/logout` accepts `{ "refreshToken": "<refresh token>" }` without an access bearer token. It locks and revokes the matching session and returns `204 No Content`. Repeated logout of a revoked or unknown well-formed credential is harmless. A retained consumed credential can identify the same session for logout, including logout during an in-flight rotation.

The mobile app invalidates late responses, clears the secure credential pair, clears its in-memory session, and attempts remote revocation. A secure-storage deletion failure is reported as a logout failure so the app does not silently claim the persisted session was removed. If offline, it stays signed out locally. Remote revocation is unconfirmed in that case; the server session remains subject to its inactivity expiry. Signing in again creates a new session.

Revocation prevents renewal. **An already issued access JWT remains usable until its timestamp validators reject it** (normally its 15-minute lifetime, with the framework's clock-skew allowance). There is no access-token blacklist or per-request refresh-session lookup. Logging out one device does not revoke other devices.

## Cleanup

`RefreshSessionCleanupService.cleanup` runs hourly by default. It selects at most 100 candidate sessions per run, locks each in a separate short transaction, deletes expired sessions with their credentials, and removes expired credential history from active sessions. It preserves all unexpired consumed credentials needed for replay detection. A large backlog is processed over successive runs. Rotation also prunes expired history from the active session.

Configuration:

```properties
app.jwt.access-token-lifetime=PT15M
app.auth.refresh-inactivity=P30D
app.auth.cleanup-delay=PT1H
```

## Transport, secrets, and logging

Production traffic uses HTTPS to protect passwords and both bearer credentials in transit. Local mobile development can use its existing HTTP development configuration. Signing does not replace HTTPS. Refresh tokens belong in JSON request bodies, never URLs or query strings.

Supply `JWT_SECRET` through the process environment or a secret manager. A local ignored `.env` may be loaded before startup; Spring Boot does not load it automatically. Never commit or log the secret. Device-specific API configuration remains in the ignored `development.local.json` file.

`ApiActivityLoggingFilter` logs operation names, status, and duration for login, renewal, and logout without request bodies, response bodies, or Authorization headers. Credential data objects avoid generated string representations containing raw tokens. API errors use sanitized Problem Details.

## Implementation and verification

| Responsibility | Implementation |
| --- | --- |
| Public authentication endpoints and response mapping | `UserAuthController`, request DTOs, `UserAuthMapper`, `LoginResponseDTO` |
| Password verification and optional CLI login | `UserAuthService` |
| Session transaction boundaries and renewal outcomes | `AuthSessionService` |
| Aggregate invariants and credential ownership | `RefreshSession`, `RefreshCredential`, `RefreshTokenHash` |
| Random credentials and fresh domain objects | `RefreshTokenFactory`, `RefreshSessionFactory` |
| Session lookup and row locking | `RefreshSessionRepository` |
| Scheduled expiry cleanup | `RefreshSessionCleanupService`, `RefreshSessionConfiguration` |
| JWT signing and validation | `JwtTokenService`, `JwtConfiguration`, `SecurityConfig` |
| Sanitized HTTP errors and activity logging | `GlobalExceptionHandler`, `ApiActivityLoggingFilter` |
| Client storage and automatic renewal | `SessionCredentials`, `SecureTokenStore`, `SessionProvider`, `AuthService`, `ApiClient` |

Backend integration tests exercise real persistence, token responses and protected access, rotation, sliding expiry beyond 30 days, replay revocation committed independently of an outer rollback, device-specific/idempotent logout, issuance rollback, concurrent reuse, and cleanup. Flutter tests cover pair storage, restoration, shared renewal, retry limits, transient failures, offline logout, session races, and the existing application flows.

This implements credential renewal for the first-party mobile client, not a full OAuth authorization server. Refresh rotation and replay handling follow the public-client guidance in [RFC 9700, section 4.14](https://www.rfc-editor.org/rfc/rfc9700.html#section-4.14).
