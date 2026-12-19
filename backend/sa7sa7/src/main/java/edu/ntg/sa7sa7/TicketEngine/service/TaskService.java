package edu.ntg.sa7sa7.TicketEngine.service;

import edu.ntg.sa7sa7.SecurityModule.entity.User;
import edu.ntg.sa7sa7.TicketEngine.dto.request.CreateSubtaskRequest;
import edu.ntg.sa7sa7.TicketEngine.dto.request.CreateTaskRequest;
import edu.ntg.sa7sa7.TicketEngine.dto.response.TaskPageResponse;
import edu.ntg.sa7sa7.TicketEngine.dto.response.TaskResponse;

import java.time.LocalDateTime;
import java.util.List;

public interface TaskService {
    TaskPageResponse listTasks(
            Long userId,
            Long statusId,
            Long priorityId,
            Long typeId,
            Long sourceId,
            LocalDateTime dueBefore,
            LocalDateTime updatedSince,
            boolean includeDeleted,
            int page,
            int size,
            String sortParam
    );

    TaskResponse getTask(Long taskId, Long userId);

    TaskResponse createTask(CreateTaskRequest request, User user);

    List<TaskResponse> getSubtasks(Long taskId, Long userId);

    TaskResponse createSubtask(Long taskId, CreateSubtaskRequest request, User user);

    void deleteTask(Long taskId, Long userId, boolean hard);
}
