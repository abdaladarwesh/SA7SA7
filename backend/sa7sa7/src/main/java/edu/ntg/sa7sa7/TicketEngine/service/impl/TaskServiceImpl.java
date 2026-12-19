package edu.ntg.sa7sa7.TicketEngine.service.impl;

import edu.ntg.sa7sa7.TicketEngine.entity.Task;
import edu.ntg.sa7sa7.TicketEngine.exception.ResourceNotFoundException;
import edu.ntg.sa7sa7.TicketEngine.repository.TaskRepository;
import edu.ntg.sa7sa7.TicketEngine.service.TaskService;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

@Service
@RequiredArgsConstructor
public class TaskServiceImpl implements TaskService {

    private final TaskRepository taskRepository;

    @Override
    @Transactional
    public void deleteTask(Long taskId, Long userId, boolean hard) {
        Task task = taskRepository.findByIdAndUser_Id(taskId, userId)
                .orElseThrow(() -> new ResourceNotFoundException("Task not found"));

        if (hard) {
            hardDeleteWithChildren(task, userId);
            return;
        }

        if (task.isDeleted()) {
            throw new ResourceNotFoundException("Task not found");
        }

        task.setDeleted(true);
        taskRepository.save(task);
    }

    private void hardDeleteWithChildren(Task task, Long userId) {
        List<Task> children = taskRepository.findByParent_IdAndUser_Id(task.getId(), userId);
        for (Task child : children) {
            hardDeleteWithChildren(child, userId);
        }
        taskRepository.delete(task);
    }
}
