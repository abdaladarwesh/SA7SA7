package edu.ntg.sa7sa7.TicketEngine.dto.response;

import com.fasterxml.jackson.annotation.JsonProperty;

public record PriorityLookup(
        @JsonProperty("priority_id") Long priorityId,
        @JsonProperty("priority_name") String priorityName
) {}
