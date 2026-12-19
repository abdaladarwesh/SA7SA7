package edu.ntg.sa7sa7.TicketEngine.dto.response;

import com.fasterxml.jackson.annotation.JsonProperty;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Getter;
import lombok.NoArgsConstructor;

@Getter
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class SourceLookup {

    @JsonProperty("source_id")
    private Long sourceId;

    private String source;
}