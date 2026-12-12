package edu.ntg.sa7sa7.SecurityModule.service.impl;

import org.junit.jupiter.api.Test;

import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.time.ZoneId;

import static org.junit.jupiter.api.Assertions.*;

class InMemoryOtpStoreTest {

    private static final Duration TTL = Duration.ofMinutes(2);

    @Test
    void saveAndGetOtp_expiresAfterTtl() {
        MutableClock clock = new MutableClock(Instant.parse("2026-01-01T00:00:00Z"));
        InMemoryOtpStore store = new InMemoryOtpStore(clock);

        store.saveOtp("alice@example.com", "12345", TTL);
        assertEquals("12345", store.getOtp("alice@example.com"));

        clock.advance(Duration.ofSeconds(119));
        assertEquals("12345", store.getOtp("alice@example.com"));

        clock.advance(Duration.ofSeconds(1));
        assertNull(store.getOtp("alice@example.com"));
    }

    @Test
    void incrementRetryCount_keepsInitialWindowAndResetsAfterTtl() {
        MutableClock clock = new MutableClock(Instant.parse("2026-01-01T00:00:00Z"));
        InMemoryOtpStore store = new InMemoryOtpStore(clock);

        assertEquals(1L, store.incrementRetryCount("alice@example.com", TTL));
        clock.advance(Duration.ofSeconds(90));
        assertEquals(2L, store.incrementRetryCount("alice@example.com", TTL));

        // Window started at t=0, so advancing 30s (total 120s) expires the counter
        clock.advance(Duration.ofSeconds(30));
        assertEquals(1L, store.incrementRetryCount("alice@example.com", TTL));
    }

    @Test
    void clearOtpAndRetries_removesBothOtpAndCounter() {
        MutableClock clock = new MutableClock(Instant.parse("2026-01-01T00:00:00Z"));
        InMemoryOtpStore store = new InMemoryOtpStore(clock);

        store.saveOtp("alice@example.com", "12345", TTL);
        store.incrementRetryCount("alice@example.com", TTL);
        store.clearOtpAndRetries("alice@example.com");

        assertNull(store.getOtp("alice@example.com"));
        assertEquals(1L, store.incrementRetryCount("alice@example.com", TTL));
    }

    private static final class MutableClock extends Clock {
        private Instant current;

        private MutableClock(Instant initial) {
            this.current = initial;
        }

        private void advance(Duration duration) {
            this.current = this.current.plus(duration);
        }

        @Override
        public ZoneId getZone() {
            return ZoneId.of("UTC");
        }

        @Override
        public Clock withZone(ZoneId zone) {
            return this;
        }

        @Override
        public Instant instant() {
            return current;
        }
    }
}
