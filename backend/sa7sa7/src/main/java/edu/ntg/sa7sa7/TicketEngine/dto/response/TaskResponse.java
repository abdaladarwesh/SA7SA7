package edu.ntg.sa7sa7.TicketEngine.dto.response;

import com.fasterxml.jackson.annotation.JsonProperty;
import edu.ntg.sa7sa7.TicketEngine.entity.Task;

import java.time.LocalDateTime;

public record TaskResponse(
        @JsonProperty("task_id") Long taskId,
        @JsonProperty("task_title") String taskTitle,
        String notes,
        @JsonProperty("priority_id") Long priorityId,
        @JsonProperty("start_date") LocalDateTime startDate,
        @JsonProperty("due_at") LocalDateTime dueAt,
        @JsonProperty("created_at") LocalDateTime createdAt,
        @JsonProperty("user_id") Long userId,
        @JsonProperty("type_id") Long typeId,
        @JsonProperty("status_id") Long statusId,
        @JsonProperty("source_id") Long sourceId,
        @JsonProperty("is_deleted") boolean isDeleted,
        @JsonProperty("parent_id") Long parentId,
        @JsonProperty("external_ref") String externalRef,
        @JsonProperty("updated_at") LocalDateTime updatedAt,
        int version
) {
    public static TaskResponse from(Task task) {
        return new TaskResponse(
                task.getId(),
                task.getTitle(),
                task.getDescription(),
                task.getPriority() != null ? task.getPriority().getId() : null,
                task.getStartTime(),
                task.getDueTime(),
                task.getCreatedAt(),
                task.getUser() != null ? task.getUser().getId() : null,
                task.getType() != null ? task.getType().getId() : null,
                task.getStatus() != null ? task.getStatus().getId() : null,
                task.getSource() != null ? task.getSource().getId() : null,
                task.isDeleted(),
                task.getParent() != null ? task.getParent().getId() : null,
                task.getExternalRef(),
                task.getUpdatedAt(),
                task.getVersion()
        );
    }
}
