package edu.ntg.sa7sa7.TicketEngine.exception;

import lombok.Getter;

import java.util.List;
import java.util.Map;

@Getter
public class TaskValidationException extends RuntimeException {
    private final List<Map<String, Object>> fieldErrors;

    public TaskValidationException(List<Map<String, Object>> fieldErrors) {
        super("Validation failed");
        this.fieldErrors = fieldErrors;
    }
}
