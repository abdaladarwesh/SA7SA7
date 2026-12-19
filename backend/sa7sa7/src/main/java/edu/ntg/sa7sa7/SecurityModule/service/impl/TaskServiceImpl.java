package edu.ntg.sa7sa7.SecurityModule.service.impl;
import edu.ntg.sa7sa7.SecurityModule.dto.request.TaskCreateRequest;
import edu.ntg.sa7sa7.SecurityModule.dto.request.CreateSubtaskRequest;
import edu.ntg.sa7sa7.SecurityModule.dto.response.TaskResponse;
import edu.ntg.sa7sa7.SecurityModule.entity.User;
import edu.ntg.sa7sa7.SecurityModule.service.TaskService;

import edu.ntg.sa7sa7.TicketEngine.entity.Task;
import edu.ntg.sa7sa7.TicketEngine.entity.TaskPriority;
import edu.ntg.sa7sa7.TicketEngine.entity.TaskType;
import edu.ntg.sa7sa7.TicketEngine.entity.TaskStatus;
import edu.ntg.sa7sa7.TicketEngine.entity.TaskSource;

import edu.ntg.sa7sa7.TicketEngine.repository.TaskRepository;
import edu.ntg.sa7sa7.TicketEngine.repository.TaskPriorityRepository;
import edu.ntg.sa7sa7.TicketEngine.repository.TaskTypeRepository;
import edu.ntg.sa7sa7.TicketEngine.repository.TaskStatusRepository;
import edu.ntg.sa7sa7.TicketEngine.repository.TaskSourceRepository;

import edu.ntg.sa7sa7.TicketEngine.Mapper.TaskMapper;

import edu.ntg.sa7sa7.TicketEngine.exception.TaskValidationException;
import edu.ntg.sa7sa7.TicketEngine.exception.DuplicateResourceException;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.web.server.ResponseStatusException;
import org.springframework.http.HttpStatus;

import java.util.Map;
import java.util.HashMap;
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
            TaskSourceRepository sourceRepository) {

        this.taskRepository = taskRepository;
        this.priorityRepository = priorityRepository;
        this.typeRepository = typeRepository;
        this.statusRepository = statusRepository;
        this.sourceRepository = sourceRepository;
    }

    // POST: Create Task
    @Override
    @Transactional
    public TaskResponse createTask(TaskCreateRequest request, User user) {

        Map<String, String> errors = new HashMap<>();

        TaskPriority priority = priorityRepository
                .findById(request.getPriority_id())
                .orElse(null);

        TaskType type = typeRepository
                .findById(request.getType_id())
                .orElse(null);

        TaskStatus status = statusRepository
                .findById(request.getStatus_id())
                .orElse(null);

        TaskSource source = sourceRepository
                .findById(request.getSource_id())
                .orElse(null);

        if (priority == null) {
            errors.put("priority_id", "Priority does not exist");
        }

        if (type == null) {
            errors.put("type_id", "Type does not exist");
        }

        if (status == null) {
            errors.put("status_id", "Status does not exist");
        }

        if (source == null) {
            errors.put("source_id", "Source does not exist");
        }

        if (!errors.isEmpty()) {
            throw new TaskValidationException(errors);
        }

        String externalRef = request.getExternal_ref();

        if (externalRef != null && !externalRef.isBlank()
                && taskRepository.existsByUser_IdAndExternalRef(
                user.getId(), externalRef)) {

            throw new DuplicateResourceException(
                    "External reference already exists");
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

                throw new TaskValidationException(errors);
            }
        }

        Task task = TaskMapper.toEntity(request);

        task.setUser(user);
        task.setPriority(priority);
        task.setType(type);
        task.setStatus(status);
        task.setSource(source);
        task.setParent(parent);

        try {
            Task savedTask = taskRepository.saveAndFlush(task);
            return TaskMapper.toResponse(savedTask);

        } catch (DataIntegrityViolationException ex) {
            if (externalRef != null && !externalRef.isBlank()) {
                throw new DuplicateResourceException(
                        "External reference already exists");
            }

            throw ex;
        }
    }

    // GET: Get one task by ID
    @Override
    @Transactional(readOnly = true)
    public TaskResponse getTaskById(Long taskId, User user) {

        Task task = taskRepository.findById(taskId)
                .orElse(null);

        if (task == null
                || task.isDeleted()
                || task.getUser() == null
                || !task.getUser().getId().equals(user.getId())) {

            throw new ResponseStatusException(
                    HttpStatus.NOT_FOUND,
                    "Task not found"
            );
        }

        return TaskMapper.toResponse(task);
    }

    // GET: Get all subtasks
    @Override
    @Transactional(readOnly = true)
    public List<TaskResponse> getSubtasks(Long taskId, User user) {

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

        return taskRepository
                .findByParent_IdAndUser_IdAndIsDeletedFalseOrderByCreatedAtAsc(
                        taskId,
                        user.getId()
                )
                .stream()
                .map(TaskMapper::toResponse)
                .collect(Collectors.toList());
    }

    // POST: Create subtask
    @Override
    @Transactional
    public TaskResponse createSubtask(
            Long taskId,
            CreateSubtaskRequest request,
            User user) {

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

        Task subtask = new Task();

        subtask.setTitle(request.getTask_title());
        subtask.setDescription(request.getNotes());
        subtask.setUser(user);
        subtask.setParent(parent);

        Task savedSubtask = taskRepository.save(subtask);

        return TaskMapper.toResponse(savedSubtask);
    }
}