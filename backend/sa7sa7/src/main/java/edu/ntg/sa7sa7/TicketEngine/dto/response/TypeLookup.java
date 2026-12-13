package edu.ntg.sa7sa7.TicketEngine.dto.response;

import com.fasterxml.jackson.annotation.JsonProperty;

public record TypeLookup(
        @JsonProperty("type_id") Long typeId,
        String type
) {}