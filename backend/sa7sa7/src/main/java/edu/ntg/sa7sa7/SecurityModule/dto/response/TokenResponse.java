package edu.ntg.sa7sa7.SecurityModule.dto.response;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Getter;
import lombok.NoArgsConstructor;

import java.time.OffsetDateTime;

@AllArgsConstructor
@NoArgsConstructor
@Getter
@Builder
public class TokenResponse {
    private String accessToken;
    private String refreshToken;

    public static class TaskSuccessEnvelope<T> {

        private boolean success;
        private int status;
        private String message;
        private OffsetDateTime timestamp;
        private T data;

        public TaskSuccessEnvelope(
                boolean success,
                int status,
                String message,
                OffsetDateTime timestamp,
                T data
        ) {
            this.success = success;
            this.status = status;
            this.message = message;
            this.timestamp = timestamp;
            this.data = data;
        }

        public boolean isSuccess() {
            return success;
        }

        public int getStatus() {
            return status;
        }

        public String getMessage() {
            return message;
        }

        public OffsetDateTime getTimestamp() {
            return timestamp;
        }

        public T getData() {
            return data;
        }

        public static <T> TaskSuccessEnvelope<T> ok(
                int status,
                String message,
                T data
        ) {
            return new TaskSuccessEnvelope<>(
                    true,
                    status,
                    message,
                    OffsetDateTime.now(),
                    data
            );
        }
    }
}
