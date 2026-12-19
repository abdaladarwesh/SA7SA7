package edu.ntg.sa7sa7.TicketEngine.dto.response;

import com.fasterxml.jackson.annotation.JsonProperty;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Map;

@Data
@AllArgsConstructor
@NoArgsConstructor
@Builder
public class APIErrorResponse {
    private boolean success;
    private int status;
    private String message;
    private LocalDateTime timestamp;
    private Error error;

    @Builder
    @Data
    @AllArgsConstructor
    @NoArgsConstructor
    public static class Error {
        private String code;
        private String path;
        @JsonProperty("field_errors")
        private List<Map<String, Object>> fieldsErrors;
    }

}
