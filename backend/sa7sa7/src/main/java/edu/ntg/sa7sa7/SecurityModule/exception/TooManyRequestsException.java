package edu.ntg.sa7sa7.SecurityModule.exception;

public class TooManyRequestsException extends RuntimeException {
    public TooManyRequestsException() {
        super("Too many requests please try again later");
    }
}
