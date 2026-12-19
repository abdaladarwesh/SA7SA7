package edu.ntg.sa7sa7.TicketEngine.Service;

import edu.ntg.sa7sa7.SecurityModule.service.JwtService;
import io.jsonwebtoken.Claims;
import io.jsonwebtoken.JwtException;
import io.jsonwebtoken.Jwts;
import io.jsonwebtoken.io.Decoders;
import io.jsonwebtoken.security.Keys;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

import javax.crypto.SecretKey;
import java.time.Instant;
import java.util.Date;
import java.util.HashMap;
import java.util.Map;

@Service
public class JwtServiceImpl implements JwtService {

    @Value("${jwt.secret}")
    private String secret;

    @Value("${jwt.issuer}")
    private String issuer;

    private SecretKey getSigningKey() {
        return Keys.hmacShaKeyFor(
                Decoders.BASE64.decode(secret)
        );
    }

    @Override
    public String generateAccessToken(Long sub, Map<String, Object> claims) {
        return generateToken(sub, claims, "ACCESS", 5 * 60 * 1000L);
    }

    @Override
    public String generateRefreshToken(Long sub, Map<String, Object> claims) {
        return generateToken(sub, claims, "REFRESH", 7 * 24 * 60 * 60 * 1000L);
    }

    private String generateToken(
            Long sub,
            Map<String, Object> claims,
            String type,
            long expiration
    ) {
        Instant now = Instant.now();

        Map<String, Object> tokenClaims = new HashMap<>();

        if (claims != null) {
            tokenClaims.putAll(claims);
        }

        tokenClaims.put("type", type);

        return Jwts.builder()
                .claims(tokenClaims)
                .subject(String.valueOf(sub))
                .issuer(issuer)
                .issuedAt(Date.from(now))
                .expiration(Date.from(now.plusMillis(expiration)))
                .signWith(getSigningKey())
                .compact();
    }

    @Override
    public String extractSubject(String token) {
        return (String) extractClaims(token).get("sub");
    }

    @Override
    public Map<String, Object> extractClaims(String token) {
        Claims claims = Jwts.parser()
                .verifyWith(getSigningKey())
                .requireIssuer(issuer)
                .build()
                .parseSignedClaims(token)
                .getPayload();

        return new HashMap<>(claims);
    }

    @Override
    public boolean isTokenValid(String token) {
        try {
            extractClaims(token);
            return true;
        } catch (JwtException | IllegalArgumentException e) {
            return false;
        }
    }

    @Override
    public boolean isAccessToken(String token) {
        if (!isTokenValid(token)) {
            return false;
        }

        return "ACCESS".equals(extractClaims(token).get("type"));
    }

    @Override
    public boolean isRefreshToken(String token) {
        if (!isTokenValid(token)) {
            return false;
        }

        return "REFRESH".equals(extractClaims(token).get("type"));
    }
}
