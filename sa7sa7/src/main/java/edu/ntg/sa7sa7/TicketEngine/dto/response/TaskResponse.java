package edu.ntg.sa7sa7.TicketEngine.dto.response;

import com.fasterxml.jackson.annotation.JsonProperty;
import edu.ntg.sa7sa7.TicketEngine.entity.Task;
import lombok.AllArgsConstructor;
import lombok.Getter;

import java.time.LocalDateTime;
// 60% of the second edit

@Getter
@AllArgsConstructor
public class TaskResponse {

    private Long id;

    @JsonProperty("task_title")
    private String title;

    private String description;

    @JsonProperty("start_date")
    private LocalDateTime startTime;

    @JsonProperty("due_at")
    private LocalDateTime dueTime;

    @JsonProperty("created_at")
    private LocalDateTime createdAt;

    @JsonProperty("updated_at")
    private LocalDateTime updatedAt;

    @JsonProperty("type_id")
    private Long typeId;

    @JsonProperty("status_id")
    private Long statusId;

    @JsonProperty("source_id")
    private Long sourceId;

    @JsonProperty("priority_id")
    private Long priorityId;

    @JsonProperty("parent_task_id")
    private Long parentTaskId;

    @JsonProperty("is_deleted")
    private boolean deleted;

    @JsonProperty("external_ref")
    private String externalRef;

    private int version;

    public static TaskResponse from(Task task) {
        return new TaskResponse(
                task.getId(),
                task.getTitle(),
                task.getDescription(),
                task.getStartTime(),
                task.getDueTime(),
                task.getCreatedAt(),
                task.getUpdatedAt(),
                task.getType().getId(),
                task.getStatus().getId(),
                task.getSource().getId(),
                task.getPriority().getId(),
                task.getParent() != null ? task.getParent().getId() : null,
                task.isDeleted(),
                task.getExternalRef(),
                task.getVersion()
        );
    }
}