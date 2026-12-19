package edu.ntg.sa7sa7.SecurityModule.dto.response;


import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDateTime;
import java.util.List;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class APIErrorResponse {

    private boolean success;
    private int status;
    private String message;
    private LocalDateTime timestamp;
    private ErrorDetails error;

    @Data
    @Builder
    @NoArgsConstructor
    @AllArgsConstructor
    public static class ErrorDetails {

        private String code;
        private String path;
        private List<FieldErrorDetail> field_errors;
    }

    @Data
    @Builder
    @NoArgsConstructor
    @AllArgsConstructor
    public static class FieldErrorDetail {

        private String field;
        private String message;
    }
}
