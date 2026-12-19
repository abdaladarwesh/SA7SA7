package edu.ntg.sa7sa7.SecurityModule.service;

import java.time.Duration;

/**
 * Abstraction for storing short-lived OTP codes and per-user verification retry counters.
 */
public interface OtpStore {

    void saveOtp(String email, String otp, Duration ttl);

    String getOtp(String email);

    long incrementRetryCount(String email, Duration ttl);

    void clearOtpAndRetries(String email);

    interface TaskFlowService {
    }
}
