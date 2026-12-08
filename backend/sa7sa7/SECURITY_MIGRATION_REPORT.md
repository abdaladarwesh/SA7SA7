# Security Module Migration & Bug-Fix Report

## 1. Migration Overview

- **Source Module:** `Security-Module-Spring-Security-JWT` (`com.abdullah.jwtImpl`)
- **Target Package:** `sa7sa7/src/main/java/edu/ntg/sa7sa7/SecurityModule` (`edu.ntg.sa7sa7.SecurityModule`)
- **Target Spring Boot Version:** `4.2.0` (Java 17)
- **Source Reference Status:** `Security-Module-Spring-Security-JWT/` was left untouched.

### Migrated Structure
All 27 functional classes were migrated (excluding `JwtImplApplication.java`, as `edu.ntg.sa7sa7.Sa7sa7Application` is the single application entry point):

- `config/`: `CachingConfig.java`, `SecurityConfig.java`
- `controller/`: `AuthenticationController.java`, `GlobalExceptionHandler.java`
- `dto/request/`: `LoginEmailAndPasswordRequest.java`, `LoginOTPRequest.java`, `SignUpRequest.java`, `ValidateOTPRequest.java`
- `dto/response/`: `AuthenticationResponse.java`, `ErrorResponse.java`, `OTPResponse.java`, `ResponseDto.java`, `TokenResponse.java`
- `entity/`: `User.java`
- `exception/`: `BadOTPException.java`, `RefreshTokenInvalidException.java`, `TooManyRequestsException.java`, `UserAlreadyExistsException.java`, `UserNotFoundException.java`
- `repository/`: `UserRepository.java`
- `security/`: `CustomUserDetails.java`, `CustomUserDetailsService.java`, `JwtAuthenticationFilter.java`
- `service/`: `AuthenticationService.java`, `JwtService.java`
- `service/impl/`: `AuthenticationServiceImpl.java`, `JwtServiceImpl.java`

---

## 2. Dependency & Configuration Changes

### `sa7sa7/pom.xml`
Added:
- `org.springframework.boot:spring-boot-starter-security`
- `org.springframework.boot:spring-boot-starter-data-redis`
- `io.jsonwebtoken:jjwt-api:0.12.6`
- `io.jsonwebtoken:jjwt-impl:0.12.6` (`runtime`)
- `io.jsonwebtoken:jjwt-jackson:0.12.6` (`runtime`)
- `org.springframework.boot:spring-boot-starter-security-test` (`test`)
- `org.springframework.boot:spring-boot-starter-data-redis-test` (`test`)

**Omitted:** `mapstruct` and `lombok-mapstruct-binding` (present in the source `pom.xml` but unused anywhere in the security module).

### Configuration & Infrastructure Files
- **`sa7sa7/src/main/resources/application.yaml`:** Configured `spring.config.import: optional:file:.env[.properties]`, PostgreSQL datasource + JPA (`ddl-auto: update`), Redis URL (`redis://:redis123@localhost:6379`), and `jwt.*` properties (`secret`, `issuer`, `refresh_token_value`, `cookie.secure`).
- **`sa7sa7/.gitignore`:** Added `.env` so JWT secrets are not committed.
- **`sa7sa7/.env.example`:** Added documented template with a valid 256-bit Base64 `SECRET_JWT_KEY` placeholder and local defaults.
- **`sa7sa7/docker-compose.yml`:** Added PostgreSQL (`postgres:16-alpine`) and Redis (`redis:7.4-alpine`) services with healthchecks for local development.

---

## 3. Problems Found & Fixes Applied

| # | Severity | Component | Problem in Source Module | Fix Applied in `sa7sa7` |
|---|----------|-----------|--------------------------|-------------------------|
| 1 | **Critical** | `CustomUserDetailsService` | `private UserRepository userRepository;` was not `final`, so Lombok's `@RequiredArgsConstructor` did not inject it (`NullPointerException` at runtime). Also threw `UserNotFoundException` instead of `UsernameNotFoundException`. | Made `userRepository` `private final`, threw `UsernameNotFoundException` in `loadUserByUsername(String email)`, and added `loadUserById(Long id)` for JWT subject lookups. |
| 2 | **Critical** | `JwtAuthenticationFilter` & `SecurityConfig` | **(A)** JWT `sub` stores numeric `user.getId()`, but the filter passed it to `loadUserByUsername(...)` which queried `findByEmail(...)`, breaking every JWT request. **(B)** Filter had both `@Component` and a `@Bean` method in `SecurityConfig`, causing duplicate bean / double filter execution. | Removed `@Component` and `@Bean`, instantiated `JwtAuthenticationFilter` directly in `SecurityConfig.securityFilterChain(...)`, parsed `Long.parseLong(subject)` and called `loadUserById(userId)`, checked `SecurityContextHolder.getContext().getAuthentication() == null`, and enforced access-token-only usage. |
| 3 | **Critical** | `CustomUserDetails` | `getUsername()` returned `user.getPassword()` (the password hash) instead of `user.getEmail()`. Field `user` was non-final. | Returned `user.getEmail()` in `getUsername()` and made `private final User user;`. |
| 4 | **Critical** | `AuthenticationController` (`/refresh`) | Built the cookie via `ResponseCookie.from("refresh_token")` without passing `tokens.getRefreshToken()`, sending an empty cookie and wiping the client's refresh token on every refresh. | Extracted `buildRefreshTokenCookie(String)` passing `tokens.getRefreshToken()` and a configurable `jwt.cookie.secure` flag (`false` for local dev, `true` in prod), shared across `/signup`, `/login`, `/otp/validate`, and `/refresh`. |
| 5 | **Critical** | `JwtServiceImpl`, `CachingConfig`, `AuthenticationServiceImpl` | **Compounding refresh-token cache bugs:** **(A)** `@CachePut(value = "refresh_key", ...)` used a different cache name than `CachingConfig`/`AuthenticationServiceImpl` (`refresh_token`). **(B)** `AuthenticationServiceImpl` compared `Cache.ValueWrapper` directly to `String` (`!cachedRefreshToken.equals(refreshToken)`), always failing. **(C)** `CachingConfig` created per-cache configs from `RedisCacheConfiguration.defaultCacheConfig()` instead of `redisCacheDefaults`, losing `StringRedisSerializer`. **(D)** Two refresh tokens issued within the same second had identical JWT payloads (`iat`/`exp` 1-second resolution), allowing reused tokens to match! | Removed `@CachePut` from `JwtServiceImpl`; added unique `jti` (`UUID.randomUUID().toString()`) per token; derived per-cache configs in `CachingConfig` from `redisCacheDefaults`; stored and rotated refresh tokens consistently in `AuthenticationServiceImpl` via `cache.put(userId.toString(), refreshToken)` and `cache.get(cacheKey, String.class)` across `signUp`, `login`, `loginWithOTP`, and `refreshToken`. |
| 6 | **High** | `JwtServiceImpl` | `isTokenValid()` did not catch `JwtException`/`IllegalArgumentException` (expired/invalid tokens triggered 500 instead of 401), parsed tokens multiple times, could NPE on missing `iss`, and decoded the signing key on every call. | Pre-computed `SecretKey` in constructor; added `parseClaims()` catching `JwtException | IllegalArgumentException` and enforcing `.requireIssuer(issuer)`; replaced raw `int` millisecond math with `Duration`. |
| 7 | **High** | `GlobalExceptionHandler` & `SecurityConfig` | **(A)** Imported `java.nio.file.AccessDeniedException` instead of `org.springframework.security.access.AccessDeniedException` and returned `401` instead of `403`. **(B)** Missing handlers for `BadCredentialsException`/`AuthenticationException` and `MissingRequestCookieException` (caused 500s). **(C)** Unchecked `(FieldError) error` cast could throw `ClassCastException` on class-level validation errors. **(D)** Filter chain returned empty 403 bodies for unauthenticated requests. | Fixed import to Spring Security's `AccessDeniedException` (403); added 401 handlers for `AuthenticationException` and `MissingRequestCookieException`; used `instanceof FieldError` check; added JSON `authenticationEntryPoint` (401) and `accessDeniedHandler` (403) in `SecurityConfig` (using Jackson 3 `tools.jackson.databind.ObjectMapper` for Spring Boot 4.2.0). |
| 8 | **High (Security)** | `JwtServiceImpl`, `JwtAuthenticationFilter`, `AuthenticationServiceImpl` | Access and refresh tokens had no type distinction (`ACCESS` vs `REFRESH`), allowing a 7-day refresh token to be used as a Bearer access token (and vice versa). Caller `claims` map could overwrite reserved claims (`sub`, `iss`, `exp`). | Added `"type"` claim (`ACCESS` / `REFRESH`), applied custom `claims` before reserved claims so reserved claims cannot be overwritten, enforced `isAccessToken()` in `JwtAuthenticationFilter` and `isRefreshToken()` in `AuthenticationServiceImpl.refreshToken()`. |
| 9 | **High (Security)** | `AuthenticationServiceImpl` & `AuthenticationController` | `generateOTP()` stored the OTP in Redis without any TTL (`redisTemplate.opsForValue().set(OTPKey, token)`), mixed `redisTemplate` and `stringRedisTemplate`, logged plaintext OTPs at `INFO` level, and did not handle `NumberFormatException` in `getUserFromToken()`. | Stored OTPs via `stringRedisTemplate` with `CachingConfig.OTP_TTL` (2 minutes); lowered OTP logging to `DEBUG`; caught `NumberFormatException` in `getUserFromToken()` and threw `RefreshTokenInvalidException`. |
| 10 | **Medium** | `User` entity | `@Column(nullable = false, unique = true)` on `password` forced password hashes to be unique across users. | Changed to `@Column(nullable = false)`. |
| 11 | **Medium** | `application.yaml` | Source `application.properties` used `redis://redis123@redis:6379` (Spring treats `redis123` as username instead of password). | Fixed URI syntax to `redis://:redis123@localhost:6379` (with leading colon) and `SPRING_DATA_REDIS_URL` override. |
| 12 | **Low** | `.env` & `.gitignore` | Source `.env` had an unpadded 43-char Base64 secret, and `sa7sa7/.gitignore` did not ignore `.env`. | Added `.env` to `sa7sa7/.gitignore` and added `.env.example` with a valid 44-char (256-bit) Base64 key example. |
| 13 | **Low** | `AuthenticationController` & `ValidateOTPRequest` | Inconsistent `@PostMapping("signup")` / `"login"` path style; `ValidateOTPRequest` field named uppercase `OTP` (Jackson maps standard JavaBean getter `getOTP()` to `"otp"`). | Normalized mappings to `"/signup"` and `"/login"`; renamed field to `otp` with `@JsonAlias("OTP")` so both `"otp"` and `"OTP"` JSON keys are accepted. |

---

## 4. Setup & Running Locally

1. **Create `.env` in `sa7sa7/`:**
   ```bash
   cd sa7sa7
   cp .env.example .env
   # Replace SECRET_JWT_KEY with a fresh 256-bit Base64 secret:
   # openssl rand -base64 32
   ```
2. **Start PostgreSQL and Redis:**
   ```bash
   docker compose up -d
   ```
3. **Run the application:**
   ```bash
   ./mvnw spring-boot:run
   ```

### Auth Endpoints (`/api/v1/auth`)
- `POST /api/v1/auth/signup` — Register user, returns `accessToken` + sets `HttpOnly` `refresh_token` cookie
- `POST /api/v1/auth/login` — Email/password login, returns `accessToken` + sets `refresh_token` cookie
- `POST /api/v1/auth/otp/login` — Generates 5-digit OTP (2-minute Redis TTL)
- `POST /api/v1/auth/otp/validate` — Validates OTP (max 5 tries per 2 minutes), returns `accessToken` + sets `refresh_token` cookie
- `POST /api/v1/auth/refresh` — Validates & rotates `refresh_token` cookie, returns new `accessToken` + new `refresh_token` cookie

---

## 5. Verification Results

Executed `./sa7sa7/mvnw -f sa7sa7/pom.xml test` after the final edits:
- `edu.ntg.sa7sa7.Sa7sa7ApplicationTests`: **1 passed, 0 failed, 0 errors, 0 skipped**
- `edu.ntg.sa7sa7.SecurityModule.controller.AuthenticationControllerTest`: **6 passed, 0 failed, 0 errors, 0 skipped**
- `edu.ntg.sa7sa7.SecurityModule.security.JwtAuthenticationFilterTest`: **3 passed, 0 failed, 0 errors, 0 skipped**
- `edu.ntg.sa7sa7.SecurityModule.service.impl.AuthenticationServiceImplTest`: **9 passed, 0 failed, 0 errors, 0 skipped**
- `edu.ntg.sa7sa7.SecurityModule.service.impl.JwtServiceImplTest`: **4 passed, 0 failed, 0 errors, 0 skipped**

**Total:** **23 tests run, 0 failures, 0 errors, 0 skipped (`BUILD SUCCESS`)**.
*(Note: `Sa7sa7ApplicationTests` and `AuthenticationControllerTest` exclude live DataSource/JPA/Redis auto-configurations and use mocked repositories/Redis beans so unit and slice tests run without external Docker containers.)*
