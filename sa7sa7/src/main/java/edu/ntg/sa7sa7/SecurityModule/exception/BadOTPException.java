package edu.ntg.sa7sa7.SecurityModule.exception;

public class BadOTPException extends RuntimeException {
    public BadOTPException() {
        super("Invalid or expired OTP");
    }
}
