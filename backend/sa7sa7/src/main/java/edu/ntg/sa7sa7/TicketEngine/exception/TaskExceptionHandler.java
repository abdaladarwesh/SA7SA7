package edu.ntg.sa7sa7.TicketEngine.exception;

import edu.ntg.sa7sa7.SecurityModule.dto.response.APIErrorResponse;
import jakarta.servlet.http.HttpServletRequest;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.MethodArgumentNotValidException;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;

import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;

@RestControllerAdvice
public class TaskExceptionHandler {

    @ExceptionHandler(TaskValidationException.class)
    public ResponseEntity<APIErrorResponse> handleTaskValidation(
            TaskValidationException ex,
            HttpServletRequest request) {

        List<APIErrorResponse.FieldErrorDetail> errors =
                new ArrayList<>();

        for (Map.Entry<String, String> entry :
                ex.getFieldErrors().entrySet()) {

            errors.add(APIErrorResponse.FieldErrorDetail.builder()
                    .field(entry.getKey())
                    .message(entry.getValue())
                    .build());
        }

        APIErrorResponse response = APIErrorResponse.builder()
                .success(false)
                .status(400)
                .message("Validation failed")
                .timestamp(LocalDateTime.now())
                .error(APIErrorResponse.ErrorDetails.builder()
                        .code("VALIDATION_ERROR")
                        .path(request.getRequestURI())
                        .field_errors(errors)
                        .build())
                .build();

        return ResponseEntity.badRequest().body(response);
    }

    @ExceptionHandler(MethodArgumentNotValidException.class)
    public ResponseEntity<APIErrorResponse> handleMethodArgumentNotValid(
            MethodArgumentNotValidException ex,
            HttpServletRequest request) {

        List<APIErrorResponse.FieldErrorDetail> errors =
                new ArrayList<>();

        ex.getBindingResult().getFieldErrors().forEach(error ->
                errors.add(APIErrorResponse.FieldErrorDetail.builder()
                        .field(error.getField())
                        .message(error.getDefaultMessage())
                        .build())
        );

        APIErrorResponse response = APIErrorResponse.builder()
                .success(false)
                .status(400)
                .message("Validation failed")
                .timestamp(LocalDateTime.now())
                .error(APIErrorResponse.ErrorDetails.builder()
                        .code("VALIDATION_ERROR")
                        .path(request.getRequestURI())
                        .field_errors(errors)
                        .build())
                .build();

        return ResponseEntity.badRequest().body(response);
    }

    @ExceptionHandler(DuplicateResourceException.class)
    public ResponseEntity<APIErrorResponse> handleDuplicateResource(
            DuplicateResourceException ex,
            HttpServletRequest request) {

        APIErrorResponse response = APIErrorResponse.builder()
                .success(false)
                .status(409)
                .message(ex.getMessage())
                .timestamp(LocalDateTime.now())
                .error(APIErrorResponse.ErrorDetails.builder()
                        .code("DUPLICATE_RESOURCE")
                        .path(request.getRequestURI())
                        .field_errors(null)
                        .build())
                .build();

        return ResponseEntity.status(HttpStatus.CONFLICT).body(response);
    }
}
