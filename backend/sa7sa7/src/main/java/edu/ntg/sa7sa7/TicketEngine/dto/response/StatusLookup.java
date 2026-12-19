package edu.ntg.sa7sa7.TicketEngine.dto.response;

import com.fasterxml.jackson.annotation.JsonProperty;

public record StatusLookup(
        @JsonProperty("status_id") Long statusId,
        String status
) {}
