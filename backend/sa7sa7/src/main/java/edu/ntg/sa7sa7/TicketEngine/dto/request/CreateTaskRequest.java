package edu.ntg.sa7sa7.TicketEngine.dto.request;

import com.fasterxml.jackson.annotation.JsonProperty;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

import java.time.LocalDateTime;

public record CreateTaskRequest(
        @JsonProperty("task_title")
        @NotBlank(message = "must not be blank")
        @Size(max = 255, message = "must not exceed 255 characters")
        String taskTitle,

        String notes,

        @JsonProperty("priority_id")
        @NotNull(message = "must not be null")
        Long priorityId,

        @JsonProperty("start_date")
        LocalDateTime startDate,

        @JsonProperty("due_at")
        LocalDateTime dueAt,

        @JsonProperty("type_id")
        @NotNull(message = "must not be null")
        Long typeId,

        @JsonProperty("status_id")
        @NotNull(message = "must not be null")
        Long statusId,

        @JsonProperty("source_id")
        @NotNull(message = "must not be null")
        Long sourceId,

        @JsonProperty("parent_id")
        Long parentId,

        @JsonProperty("external_ref")
        @Size(max = 255, message = "must not exceed 255 characters")
        String externalRef
) {}
