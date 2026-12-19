package edu.ntg.sa7sa7.TicketEngine.exception;
import java.util.Map;

public class TaskValidationException extends RuntimeException {

    private final Map<String, String> fieldErrors;

    public TaskValidationException(Map<String, String> fieldErrors) {
        super("Validation failed");
        this.fieldErrors = fieldErrors;
    }

    public Map<String, String> getFieldErrors() {
        return fieldErrors;
    }
}
