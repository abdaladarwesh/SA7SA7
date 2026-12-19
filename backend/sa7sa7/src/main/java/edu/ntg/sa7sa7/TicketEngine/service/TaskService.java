package edu.ntg.sa7sa7.TicketEngine.service;

import edu.ntg.sa7sa7.TicketEngine.dto.response.TaskPageResponse;

import java.time.LocalDateTime;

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

    void deleteTask(Long taskId, Long userId, boolean hard);
}
