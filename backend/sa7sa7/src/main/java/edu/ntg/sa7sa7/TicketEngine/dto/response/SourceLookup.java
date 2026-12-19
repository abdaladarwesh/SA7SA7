package edu.ntg.sa7sa7.TicketEngine.dto.response;

import com.fasterxml.jackson.annotation.JsonProperty;

public record SourceLookup(
        @JsonProperty("source_id") Long sourceId,
        String source
) {}
