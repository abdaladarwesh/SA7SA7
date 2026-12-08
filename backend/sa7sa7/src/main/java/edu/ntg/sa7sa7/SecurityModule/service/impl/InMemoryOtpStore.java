package edu.ntg.sa7sa7.SecurityModule.service.impl;

import edu.ntg.sa7sa7.SecurityModule.service.OtpStore;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.stereotype.Component;

import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.util.Objects;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.ConcurrentMap;

/**
 * In-memory {@link OtpStore} fallback active when {@code app.redis.enabled=false}.
 */
@Component
@ConditionalOnProperty(name = "app.redis.enabled", havingValue = "false")
public class InMemoryOtpStore implements OtpStore {

    private final Clock clock;
    private final ConcurrentMap<String, ExpiringValue<String>> otpEntries = new ConcurrentHashMap<>();
    private final ConcurrentMap<String, ExpiringValue<Long>> retryEntries = new ConcurrentHashMap<>();

    public InMemoryOtpStore() {
        this(Clock.systemUTC());
    }

    InMemoryOtpStore(Clock clock) {
        this.clock = Objects.requireNonNull(clock, "Clock must not be null");
    }

    @Override
    public void saveOtp(String email, String otp, Duration ttl) {
        otpEntries.put(email, new ExpiringValue<>(otp, clock.instant().plus(ttl)));
    }

    @Override
    public String getOtp(String email) {
        ExpiringValue<String> entry = otpEntries.get(email);
        if (entry == null) {
            return null;
        }
        if (isExpired(entry, clock.instant())) {
            otpEntries.remove(email, entry);
            return null;
        }
        return entry.value();
    }

    @Override
    public long incrementRetryCount(String email, Duration ttl) {
        ExpiringValue<Long> updated = retryEntries.compute(email, (key, current) -> {
            Instant now = clock.instant();
            if (current == null || isExpired(current, now)) {
                return new ExpiringValue<>(1L, now.plus(ttl));
            }
            return new ExpiringValue<>(current.value() + 1L, current.expiresAt());
        });
        return updated.value();
    }

    @Override
    public void clearOtpAndRetries(String email) {
        otpEntries.remove(email);
        retryEntries.remove(email);
    }

    private boolean isExpired(ExpiringValue<?> entry, Instant now) {
        return !now.isBefore(entry.expiresAt());
    }

    private record ExpiringValue<T>(T value, Instant expiresAt) {
    }
}
