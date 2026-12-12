package edu.ntg.sa7sa7.SecurityModule.service.impl;

import edu.ntg.sa7sa7.SecurityModule.service.OtpStore;
import lombok.RequiredArgsConstructor;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.data.redis.core.StringRedisTemplate;
import org.springframework.stereotype.Component;

import java.time.Duration;
import java.util.List;

/**
 * Redis-backed {@link OtpStore} active when {@code app.redis.enabled=true} (default).
 */
@Component
@RequiredArgsConstructor
@ConditionalOnProperty(name = "app.redis.enabled", havingValue = "true", matchIfMissing = true)
public class RedisOtpStore implements OtpStore {

    private static final String OTP_PREFIX = "OTP::";
    private static final String RETRY_PREFIX = "number_of_try:";

    private final StringRedisTemplate stringRedisTemplate;

    @Override
    public void saveOtp(String email, String otp, Duration ttl) {
        stringRedisTemplate.opsForValue().set(OTP_PREFIX + email, otp, ttl);
    }

    @Override
    public String getOtp(String email) {
        return stringRedisTemplate.opsForValue().get(OTP_PREFIX + email);
    }

    @Override
    public long incrementRetryCount(String email, Duration ttl) {
        String retryKey = RETRY_PREFIX + email;
        Long numberOfTry = stringRedisTemplate.opsForValue().increment(retryKey);
        if (numberOfTry == null) {
            throw new IllegalStateException("Unable to update OTP retry counter");
        }
        if (numberOfTry == 1L) {
            stringRedisTemplate.expire(retryKey, ttl);
        }
        return numberOfTry;
    }

    @Override
    public void clearOtpAndRetries(String email) {
        stringRedisTemplate.delete(List.of(RETRY_PREFIX + email, OTP_PREFIX + email));
    }
}
