package edu.ntg.sa7sa7.SecurityModule.service.impl;

import edu.ntg.sa7sa7.SecurityModule.service.JwtService;
import io.jsonwebtoken.Claims;
import io.jsonwebtoken.JwtBuilder;
import io.jsonwebtoken.JwtException;
import io.jsonwebtoken.Jwts;
import io.jsonwebtoken.io.Decoders;
import io.jsonwebtoken.security.Keys;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

import javax.crypto.SecretKey;
import java.time.Duration;
import java.util.Date;
import java.util.Map;
import java.util.UUID;

@Service
public class JwtServiceImpl implements JwtService {

    public static final String TOKEN_TYPE_CLAIM = "type";
    public static final String TOKEN_TYPE_ACCESS = "ACCESS";
    public static final String TOKEN_TYPE_REFRESH = "REFRESH";

    private static final long ACCESS_TOKEN_TTL_MS = Duration.ofMinutes(5).toMillis();
    private static final long REFRESH_TOKEN_TTL_MS = Duration.ofDays(7).toMillis();

    private final SecretKey signingKey;
    private final String issuer;

    public JwtServiceImpl(
            @Value("${jwt.secret}") String jwtSecret,
            @Value("${jwt.issuer}") String issuer
    ) {
        byte[] bytes = Decoders.BASE64.decode(jwtSecret);
        this.signingKey = Keys.hmacShaKeyFor(bytes);
        this.issuer = issuer;
    }

    @Override
    public String generateAccessToken(Long sub, Map<String, Object> claims) {
        return buildToken(sub, claims, TOKEN_TYPE_ACCESS, ACCESS_TOKEN_TTL_MS);
    }

    @Override
    public String generateRefreshToken(Long sub, Map<String, Object> claims) {
        return buildToken(sub, claims, TOKEN_TYPE_REFRESH, REFRESH_TOKEN_TTL_MS);
    }

    private String buildToken(Long sub, Map<String, Object> claims, String tokenType, long ttlMs) {
        long now = System.currentTimeMillis();
        JwtBuilder builder = Jwts.builder();
        if (claims != null && !claims.isEmpty()) {
            builder.claims(claims);
        }
        return builder
                .id(UUID.randomUUID().toString())
                .claim(TOKEN_TYPE_CLAIM, tokenType)
                .subject(sub.toString())
                .issuer(issuer)
                .issuedAt(new Date(now))
                .expiration(new Date(now + ttlMs))
                .signWith(signingKey)
                .compact();
    }

    private Claims parseClaims(String token) {
        if (token == null || token.isBlank()) {
            return null;
        }
        try {
            return Jwts.parser()
                    .verifyWith(signingKey)
                    .requireIssuer(issuer)
                    .build()
                    .parseSignedClaims(token)
                    .getPayload();
        } catch (JwtException | IllegalArgumentException ex) {
            return null;
        }
    }

    @Override
    public String extractSubject(String token) {
        Claims claims = parseClaims(token);
        return claims != null ? claims.getSubject() : null;
    }

    @Override
    public Map<String, Object> extractClaims(String token) {
        return parseClaims(token);
    }

    @Override
    public boolean isTokenValid(String token) {
        return parseClaims(token) != null;
    }

    @Override
    public boolean isAccessToken(String token) {
        Claims claims = parseClaims(token);
        return claims != null && TOKEN_TYPE_ACCESS.equals(claims.get(TOKEN_TYPE_CLAIM, String.class));
    }

    @Override
    public boolean isRefreshToken(String token) {
        Claims claims = parseClaims(token);
        return claims != null && TOKEN_TYPE_REFRESH.equals(claims.get(TOKEN_TYPE_CLAIM, String.class));
    }
}
