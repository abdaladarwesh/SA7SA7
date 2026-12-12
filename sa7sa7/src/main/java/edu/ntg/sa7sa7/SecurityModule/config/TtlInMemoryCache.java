package edu.ntg.sa7sa7.SecurityModule.config;

import org.springframework.cache.support.AbstractValueAdaptingCache;

import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.util.Objects;
import java.util.concurrent.Callable;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.ConcurrentMap;

/**
 * Thread-safe in-memory {@link org.springframework.cache.Cache} with per-entry TTL expiration,
 * used as a local fallback when Redis caching is disabled.
 */
public class TtlInMemoryCache extends AbstractValueAdaptingCache {

    private final String name;
    private final Duration ttl;
    private final Clock clock;
    private final ConcurrentMap<Object, ExpiringEntry> store = new ConcurrentHashMap<>();

    public TtlInMemoryCache(String name, Duration ttl) {
        this(name, ttl, Clock.systemUTC());
    }

    public TtlInMemoryCache(String name, Duration ttl, Clock clock) {
        super(false);
        this.name = Objects.requireNonNull(name, "Cache name must not be null");
        this.ttl = Objects.requireNonNull(ttl, "TTL must not be null");
        this.clock = Objects.requireNonNull(clock, "Clock must not be null");
    }

    @Override
    public String getName() {
        return name;
    }

    @Override
    public Object getNativeCache() {
        return store;
    }

    @Override
    protected Object lookup(Object key) {
        ExpiringEntry entry = store.get(key);
        if (entry == null) {
            return null;
        }
        if (isExpired(entry, clock.instant())) {
            store.remove(key, entry);
            return null;
        }
        return entry.value();
    }

    @Override
    @SuppressWarnings("unchecked")
    public <T> T get(Object key, Callable<T> valueLoader) {
        Object existing = lookup(key);
        if (existing != null) {
            return (T) fromStoreValue(existing);
        }

        ExpiringEntry loaded = store.compute(key, (k, current) -> {
            Instant now = clock.instant();
            if (current != null && !isExpired(current, now)) {
                return current;
            }
            try {
                Object value = toStoreValue(valueLoader.call());
                return new ExpiringEntry(value, now.plus(ttl));
            } catch (RuntimeException ex) {
                throw new ValueRetrievalException(k, valueLoader, ex);
            } catch (Exception ex) {
                throw new ValueRetrievalException(k, valueLoader, ex);
            }
        });

        return (T) fromStoreValue(loaded.value());
    }

    @Override
    public void put(Object key, Object value) {
        Object storeValue = toStoreValue(value);
        store.put(key, new ExpiringEntry(storeValue, clock.instant().plus(ttl)));
    }

    @Override
    public ValueWrapper putIfAbsent(Object key, Object value) {
        Object storeValue = toStoreValue(value);
        final Object[] previousValue = new Object[1];

        store.compute(key, (k, current) -> {
            Instant now = clock.instant();
            if (current != null && !isExpired(current, now)) {
                previousValue[0] = current.value();
                return current;
            }
            return new ExpiringEntry(storeValue, now.plus(ttl));
        });

        return toValueWrapper(previousValue[0]);
    }

    @Override
    public void evict(Object key) {
        store.remove(key);
    }

    @Override
    public boolean evictIfPresent(Object key) {
        ExpiringEntry removed = store.remove(key);
        return removed != null && !isExpired(removed, clock.instant());
    }

    @Override
    public void clear() {
        store.clear();
    }

    private boolean isExpired(ExpiringEntry entry, Instant now) {
        return !now.isBefore(entry.expiresAt());
    }

    private record ExpiringEntry(Object value, Instant expiresAt) {
    }
}
