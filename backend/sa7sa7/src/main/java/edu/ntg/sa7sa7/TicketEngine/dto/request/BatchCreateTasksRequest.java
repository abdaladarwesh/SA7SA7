package edu.ntg.sa7sa7.TicketEngine.dto.request;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

import java.util.List;

public record BatchCreateTasksRequest(
        @NotNull(message = "must not be null")
        @Size(min = 1, max = 50, message = "must contain between 1 and 50 tasks")
        @Valid
        List<CreateTaskRequest> tasks
) {}
