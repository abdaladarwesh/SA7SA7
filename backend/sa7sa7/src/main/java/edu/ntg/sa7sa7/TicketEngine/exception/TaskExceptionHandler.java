package edu.ntg.sa7sa7.TicketEngine.exception;

import edu.ntg.sa7sa7.SecurityModule.dto.response.APIErrorResponse;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.MethodArgumentNotValidException;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;

import java.time.LocalDateTime;
import java.util.LinkedHashMap;
import java.util.Map;

@RestControllerAdvice
public class TaskExceptionHandler {

    @ExceptionHandler(TaskValidationException.class)
    public ResponseEntity<APIErrorResponse> handleTaskValidation(
            TaskValidationException ex) {

        APIErrorResponse response = APIErrorResponse.builder()
                .success(false)
                .status(400)
                .message("Validation failed")
                .timestamp(LocalDateTime.now())
                .error(APIErrorResponse.ErrorDetails.builder()
                        .code("VALIDATION_ERROR")
                        .field_errors(ex.getFieldErrors())
                        .build())
                .build();

        return ResponseEntity.badRequest().body(response);
    }

    @ExceptionHandler(MethodArgumentNotValidException.class)
    public ResponseEntity<APIErrorResponse> handleMethodArgumentNotValid(
            MethodArgumentNotValidException ex) {

        Map<String, String> errors = new LinkedHashMap<>();

        ex.getBindingResult().getFieldErrors().forEach(error ->
                errors.put(error.getField(), error.getDefaultMessage())
        );

        APIErrorResponse response = APIErrorResponse.builder()
                .success(false)
                .status(400)
                .message("Validation failed")
                .timestamp(LocalDateTime.now())
                .error(APIErrorResponse.ErrorDetails.builder()
                        .code("VALIDATION_ERROR")
                        .field_errors(errors)
                        .build())
                .build();

        return ResponseEntity.badRequest().body(response);
    }

    @ExceptionHandler(DuplicateResourceException.class)
    public ResponseEntity<APIErrorResponse> handleDuplicateResource(
            DuplicateResourceException ex) {

        APIErrorResponse response = APIErrorResponse.builder()
                .success(false)
                .status(409)
                .message(ex.getMessage())
                .timestamp(LocalDateTime.now())
                .error(APIErrorResponse.ErrorDetails.builder()
                        .code("DUPLICATE_RESOURCE")
                        .field_errors(null)
                        .build())
                .build();

        return ResponseEntity.status(HttpStatus.CONFLICT).body(response);
    }
}
