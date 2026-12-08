package edu.ntg.sa7sa7.TicketEngine.exception;

import edu.ntg.sa7sa7.TicketEngine.dto.response.APIError;
import org.hibernate.dialect.lock.OptimisticEntityLockException;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;

import java.time.LocalDateTime;

@RestControllerAdvice
public class GlobalExceptionHandler {

//    @ExceptionHandler(OptimisticEntityLockException.class)
//    public APIError handleOptimisticEntityLockException(OptimisticEntityLockException ex) {
//
//    }

    private APIError buildErrorResponse(HttpStatus status, String message) {
        return APIError.builder()
                .success(false)
                .status(status.value())
                .message(message)
                .timestamp(LocalDateTime.now())
                .error(null)
                .build();
    }
}
