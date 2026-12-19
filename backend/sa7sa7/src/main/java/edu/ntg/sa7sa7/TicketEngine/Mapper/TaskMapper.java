package edu.ntg.sa7sa7.TicketEngine.Mapper;
import edu.ntg.sa7sa7.SecurityModule.dto.request.TaskCreateRequest;
import edu.ntg.sa7sa7.SecurityModule.dto.response.TaskResponse;
import edu.ntg.sa7sa7.TicketEngine.entity.Task;

public class TaskMapper {

    public static Task toEntity(TaskCreateRequest request) {

        Task task = new Task();

        task.setTitle(request.getTask_title());
        task.setDescription(request.getNotes());
        task.setStartTime(request.getStart_date());
        task.setDueTime(request.getDue_at());
        task.setExternalRef(request.getExternal_ref());

        return task;
    }

    public static TaskResponse toResponse(Task task) {

        return TaskResponse.builder()
                .task_id(task.getId())
                .task_title(task.getTitle())
                .notes(task.getDescription())
                .start_date(task.getStartTime())
                .due_at(task.getDueTime())
                .created_at(task.getCreatedAt())
                .updated_at(task.getUpdatedAt())
                .user_id(task.getUser().getId())
                .priority_id(task.getPriority().getId())
                .type_id(task.getType().getId())
                .status_id(task.getStatus().getId())
                .source_id(task.getSource().getId())
                .parent_id(
                        task.getParent() != null
                                ? task.getParent().getId()
                                : null
                )
                .external_ref(task.getExternalRef())
                .is_deleted(task.isDeleted())
                .version(task.getVersion())
                .build();
    }
}
