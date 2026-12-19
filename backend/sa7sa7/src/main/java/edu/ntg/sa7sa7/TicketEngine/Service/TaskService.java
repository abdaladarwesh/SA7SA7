
package edu.ntg.sa7sa7.TicketEngine.Service;

import edu.ntg.sa7sa7.SecurityModule.dto.request.TaskCreateRequest;
import edu.ntg.sa7sa7.SecurityModule.dto.request.CreateSubtaskRequest;
import edu.ntg.sa7sa7.SecurityModule.dto.response.TaskResponse;
import edu.ntg.sa7sa7.SecurityModule.entity.User;

import java.util.List;

public interface TaskService {

    // Existing method
    TaskResponse createTask(TaskCreateRequest request, User user);

    // Get all subtasks
    List<TaskResponse> getSubtasks(Long taskId, User user);

    // Create subtask
    TaskResponse createSubtask(
            Long taskId,
            CreateSubtaskRequest request,
            User user
    );
}
