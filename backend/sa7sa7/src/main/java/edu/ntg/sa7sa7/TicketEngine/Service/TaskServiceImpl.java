package edu.ntg.sa7sa7.TicketEngine.Service;

import edu.ntg.sa7sa7.TicketEngine.Service.TaskService;

import edu.ntg.sa7sa7.SecurityModule.dto.request.TaskCreateRequest;
import edu.ntg.sa7sa7.SecurityModule.dto.request.CreateSubtaskRequest;
import edu.ntg.sa7sa7.SecurityModule.dto.response.TaskResponse;
import edu.ntg.sa7sa7.SecurityModule.entity.User;

import edu.ntg.sa7sa7.TicketEngine.Mapper.TaskMapper;
import edu.ntg.sa7sa7.TicketEngine.entity.Task;
import edu.ntg.sa7sa7.TicketEngine.entity.TaskPriority;
import edu.ntg.sa7sa7.TicketEngine.entity.TaskType;
import edu.ntg.sa7sa7.TicketEngine.entity.TaskStatus;
import edu.ntg.sa7sa7.TicketEngine.entity.TaskSource;

import edu.ntg.sa7sa7.TicketEngine.exception.TaskValidationException;
import edu.ntg.sa7sa7.TicketEngine.exception.DuplicateResourceException;

import edu.ntg.sa7sa7.TicketEngine.repository.TaskRepository;
import edu.ntg.sa7sa7.TicketEngine.repository.TaskPriorityRepository;
import edu.ntg.sa7sa7.TicketEngine.repository.TaskTypeRepository;
import edu.ntg.sa7sa7.TicketEngine.repository.TaskStatusRepository;
import edu.ntg.sa7sa7.TicketEngine.repository.TaskSourceRepository;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.http.HttpStatus;
import org.springframework.web.server.ResponseStatusException;

import java.util.HashMap;
import java.util.Map;
import java.util.List;
import java.util.stream.Collectors;

@Service
public class TaskServiceImpl implements TaskService {

    private final TaskRepository taskRepository;
    private final TaskPriorityRepository priorityRepository;
    private final TaskTypeRepository typeRepository;
    private final TaskStatusRepository statusRepository;
    private final TaskSourceRepository sourceRepository;

    public TaskServiceImpl(
            TaskRepository taskRepository,
            TaskPriorityRepository priorityRepository,
            TaskTypeRepository typeRepository,
            TaskStatusRepository statusRepository,
            TaskSourceRepository sourceRepository
    ) {
        this.taskRepository = taskRepository;
        this.priorityRepository = priorityRepository;
        this.typeRepository = typeRepository;
        this.statusRepository = statusRepository;
        this.sourceRepository = sourceRepository;
    }

    // CREATE TASK - Existing method
    @Override
    @Transactional
    public TaskResponse createTask(TaskCreateRequest request, User user) {

        Map<String, String> errors = new HashMap<>();

        if (user == null) {
            throw new TaskValidationException(
                    Map.of("user", "Authenticated user is required")
            );
        }

        TaskPriority priority = priorityRepository
                .findById(request.getPriority_id())
                .orElse(null);

        if (priority == null) {
            errors.put("priority_id", "Invalid priority_id");
        }

        TaskType type = typeRepository
                .findById(request.getType_id())
                .orElse(null);

        if (type == null) {
            errors.put("type_id", "Invalid type_id");
        }

        TaskStatus status = statusRepository
                .findById(request.getStatus_id())
                .orElse(null);

        if (status == null) {
            errors.put("status_id", "Invalid status_id");
        }

        TaskSource source = sourceRepository
                .findById(request.getSource_id())
                .orElse(null);

        if (source == null) {
            errors.put("source_id", "Invalid source_id");
        }

        if (request.getExternal_ref() != null
                && !request.getExternal_ref().isBlank()
                && taskRepository.existsByUser_IdAndExternalRef(
                user.getId(),
                request.getExternal_ref()
        )) {
            throw new DuplicateResourceException(
                    "Task with this external_ref already exists"
            );
        }

        Task parent = null;

        if (request.getParent_id() != null) {

            parent = taskRepository.findById(request.getParent_id())
                    .orElse(null);

            if (parent == null
                    || parent.isDeleted()
                    || parent.getUser() == null
                    || !parent.getUser().getId().equals(user.getId())) {

                errors.put(
                        "parent_id",
                        "Parent task does not exist or is not accessible"
                );
            }
        }

        if (!errors.isEmpty()) {
            throw new TaskValidationException(errors);
        }

        Task task = TaskMapper.toEntity(request);

        task.setUser(user);
        task.setPriority(priority);
        task.setType(type);
        task.setStatus(status);
        task.setSource(source);
        task.setParent(parent);

        Task savedTask = taskRepository.save(task);

        return TaskMapper.toResponse(savedTask);
    }

    // GET SUBTASKS
    @Override
    @Transactional(readOnly = true)
    public List<TaskResponse> getSubtasks(Long taskId, User user) {

        Task parent = taskRepository.findById(taskId)
                .orElse(null);

        if (parent == null
                || parent.isDeleted()
                || parent.getUser() == null
                || user == null
                || !parent.getUser().getId().equals(user.getId())) {

            throw new ResponseStatusException(
                    HttpStatus.NOT_FOUND,
                    "Parent task not found"
            );
        }

        return taskRepository
                .findByParent_IdAndUser_IdAndIsDeletedFalseOrderByCreatedAtAsc(
                        taskId,
                        user.getId()
                )
                .stream()
                .map(TaskMapper::toResponse)
                .collect(Collectors.toList());
    }

    // CREATE SUBTASK
    @Override
    @Transactional
    public TaskResponse createSubtask(
            Long taskId,
            CreateSubtaskRequest request,
            User user
    ) {

        if (user == null) {
            throw new TaskValidationException(
                    Map.of("user", "Authenticated user is required")
            );
        }

        Task parent = taskRepository.findById(taskId)
                .orElse(null);

        if (parent == null
                || parent.isDeleted()
                || parent.getUser() == null
                || !parent.getUser().getId().equals(user.getId())) {

            throw new ResponseStatusException(
                    HttpStatus.NOT_FOUND,
                    "Parent task not found"
            );
        }

        TaskCreateRequest taskRequest = new TaskCreateRequest(
                request.getTask_title(),
                request.getNotes(),
                request.getStart_date(),
                request.getDue_at(),
                request.getPriority_id(),
                request.getType_id(),
                request.getStatus_id(),
                request.getSource_id(),
                taskId,
                request.getExternal_ref()
        );

        return createTask(taskRequest, user);
    }
}
