package edu.ntg.sa7sa7.SecurityModule.service.impl;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.data.redis.core.StringRedisTemplate;
import org.springframework.data.redis.core.ValueOperations;

import java.time.Duration;
import java.util.List;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class RedisOtpStoreTest {

    private static final Duration TTL = Duration.ofMinutes(2);

    @Mock
    private StringRedisTemplate stringRedisTemplate;
    @Mock
    private ValueOperations<String, String> valueOperations;

    private RedisOtpStore redisOtpStore;

    @BeforeEach
    void setUp() {
        redisOtpStore = new RedisOtpStore(stringRedisTemplate);
    }

    @Test
    void saveAndGetOtp_usesExpectedRedisKey() {
        when(stringRedisTemplate.opsForValue()).thenReturn(valueOperations);
        when(valueOperations.get("OTP::alice@example.com")).thenReturn("12345");

        redisOtpStore.saveOtp("alice@example.com", "12345", TTL);
        String otp = redisOtpStore.getOtp("alice@example.com");

        verify(valueOperations).set("OTP::alice@example.com", "12345", TTL);
        assertEquals("12345", otp);
    }

    @Test
    void incrementRetryCount_setsExpireOnlyOnFirstAttempt() {
        when(stringRedisTemplate.opsForValue()).thenReturn(valueOperations);
        when(valueOperations.increment("number_of_try:alice@example.com")).thenReturn(1L, 2L);

        long first = redisOtpStore.incrementRetryCount("alice@example.com", TTL);
        long second = redisOtpStore.incrementRetryCount("alice@example.com", TTL);

        assertEquals(1L, first);
        assertEquals(2L, second);
        verify(stringRedisTemplate, times(1)).expire("number_of_try:alice@example.com", TTL);
    }

    @Test
    void incrementRetryCount_nullIncrement_throwsIllegalStateException() {
        when(stringRedisTemplate.opsForValue()).thenReturn(valueOperations);
        when(valueOperations.increment("number_of_try:alice@example.com")).thenReturn(null);

        assertThrows(IllegalStateException.class,
                () -> redisOtpStore.incrementRetryCount("alice@example.com", TTL));
    }

    @Test
    void clearOtpAndRetries_deletesBothKeys() {
        redisOtpStore.clearOtpAndRetries("alice@example.com");

        verify(stringRedisTemplate).delete(List.of("number_of_try:alice@example.com", "OTP::alice@example.com"));
    }
}
