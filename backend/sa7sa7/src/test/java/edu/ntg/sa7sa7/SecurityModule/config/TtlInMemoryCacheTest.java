package edu.ntg.sa7sa7.SecurityModule.config;

import org.junit.jupiter.api.Test;
import org.springframework.cache.Cache;

import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.time.ZoneId;

import static org.junit.jupiter.api.Assertions.*;

class TtlInMemoryCacheTest {

    private static final Duration TTL = Duration.ofMinutes(2);

    @Test
    void putGetEvictAndExpire_behaveAsExpected() {
        MutableClock clock = new MutableClock(Instant.parse("2026-01-01T00:00:00Z"));
        TtlInMemoryCache cache = new TtlInMemoryCache("refresh_token", TTL, clock);

        cache.put("1", "token-a");
        assertEquals("token-a", cache.get("1", String.class));

        clock.advance(Duration.ofSeconds(119));
        assertEquals("token-a", cache.get("1", String.class));

        clock.advance(Duration.ofSeconds(1));
        assertNull(cache.get("1", String.class));

        cache.put("2", "token-b");
        cache.evict("2");
        assertNull(cache.get("2", String.class));
    }

    @Test
    void putIfAbsent_ignoresExpiredEntryAndPreservesActiveEntry() {
        MutableClock clock = new MutableClock(Instant.parse("2026-01-01T00:00:00Z"));
        TtlInMemoryCache cache = new TtlInMemoryCache("refresh_token", TTL, clock);

        assertNull(cache.putIfAbsent("1", "first"));
        Cache.ValueWrapper existing = cache.putIfAbsent("1", "second");
        assertNotNull(existing);
        assertEquals("first", existing.get());

        clock.advance(TTL);
        assertNull(cache.putIfAbsent("1", "third"));
        assertEquals("third", cache.get("1", String.class));
    }

    @Test
    void put_nullValue_throwsIllegalArgumentException() {
        TtlInMemoryCache cache = new TtlInMemoryCache("refresh_token", TTL);
        assertThrows(IllegalArgumentException.class, () -> cache.put("1", null));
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
