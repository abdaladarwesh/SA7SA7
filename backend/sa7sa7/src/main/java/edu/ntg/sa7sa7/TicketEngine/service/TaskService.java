package edu.ntg.sa7sa7.TicketEngine.service;

import edu.ntg.sa7sa7.SecurityModule.entity.User;
import edu.ntg.sa7sa7.TicketEngine.dto.request.BatchCreateTasksRequest;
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

    List<TaskResponse> batchCreateTasks(BatchCreateTasksRequest request, User user);

    void deleteTask(Long taskId, Long userId, boolean hard);
}
