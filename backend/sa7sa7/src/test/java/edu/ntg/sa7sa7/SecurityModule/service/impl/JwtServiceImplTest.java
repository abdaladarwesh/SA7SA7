package edu.ntg.sa7sa7.SecurityModule.service.impl;

import io.jsonwebtoken.Jwts;
import io.jsonwebtoken.io.Decoders;
import io.jsonwebtoken.security.Keys;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

import javax.crypto.SecretKey;
import java.util.Date;
import java.util.HashMap;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;

class JwtServiceImplTest {

    private static final String TEST_SECRET = "dGVzdC1zZWNyZXQta2V5LXRoYXQtaXMtYXQtbGVhc3QtMzItYnl0ZXMtbG9uZyE=";
    private static final String TEST_ISSUER = "sa7sa7-test";

    private JwtServiceImpl jwtService;
    private SecretKey signingKey;

    @BeforeEach
    void setUp() {
        jwtService = new JwtServiceImpl(TEST_SECRET, TEST_ISSUER);
        signingKey = Keys.hmacShaKeyFor(Decoders.BASE64.decode(TEST_SECRET));
    }

    @Test
    void generateAccessToken_producesValidAccessToken() {
        String token = jwtService.generateAccessToken(42L, Map.of("role", "USER"));

        assertTrue(jwtService.isTokenValid(token));
        assertTrue(jwtService.isAccessToken(token));
        assertFalse(jwtService.isRefreshToken(token));
        assertEquals("42", jwtService.extractSubject(token));
        assertEquals("USER", jwtService.extractClaims(token).get("role"));
    }

    @Test
    void generateRefreshToken_producesValidRefreshToken_andRejectsAsAccessToken() {
        String token = jwtService.generateRefreshToken(99L, new HashMap<>());

        assertTrue(jwtService.isTokenValid(token));
        assertTrue(jwtService.isRefreshToken(token));
        assertFalse(jwtService.isAccessToken(token));
        assertEquals("99", jwtService.extractSubject(token));
    }

    @Test
    void customClaims_cannotOverwriteReservedClaims() {
        Map<String, Object> maliciousClaims = Map.of(
                "sub", "1",
                "iss", "attacker",
                "type", "REFRESH"
        );
        String token = jwtService.generateAccessToken(42L, maliciousClaims);

        assertTrue(jwtService.isAccessToken(token));
        assertFalse(jwtService.isRefreshToken(token));
        assertEquals("42", jwtService.extractSubject(token));
    }

    @Test
    void invalidOrExpiredOrWrongIssuerTokens_returnFalseAndNullWithoutThrowing() {
        String expiredToken = Jwts.builder()
                .subject("1")
                .issuer(TEST_ISSUER)
                .claim("type", "ACCESS")
                .issuedAt(new Date(System.currentTimeMillis() - 120_000))
                .expiration(new Date(System.currentTimeMillis() - 60_000))
                .signWith(signingKey)
                .compact();

        String wrongIssuerToken = Jwts.builder()
                .subject("1")
                .issuer("other-service")
                .claim("type", "ACCESS")
                .issuedAt(new Date())
                .expiration(new Date(System.currentTimeMillis() + 60_000))
                .signWith(signingKey)
                .compact();

        assertFalse(jwtService.isTokenValid(expiredToken));
        assertFalse(jwtService.isAccessToken(expiredToken));
        assertNull(jwtService.extractSubject(expiredToken));

        assertFalse(jwtService.isTokenValid(wrongIssuerToken));
        assertNull(jwtService.extractClaims(wrongIssuerToken));

        assertFalse(jwtService.isTokenValid("not.a.jwt"));
        assertFalse(jwtService.isTokenValid(null));
        assertFalse(jwtService.isTokenValid(""));
    }
}
