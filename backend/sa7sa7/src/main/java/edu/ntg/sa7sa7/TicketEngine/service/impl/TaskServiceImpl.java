package edu.ntg.sa7sa7.TicketEngine.service.impl;

import edu.ntg.sa7sa7.SecurityModule.entity.User;
import edu.ntg.sa7sa7.TicketEngine.dto.request.CreateSubtaskRequest;
import edu.ntg.sa7sa7.TicketEngine.dto.request.CreateTaskRequest;
import edu.ntg.sa7sa7.TicketEngine.dto.response.TaskPageResponse;
import edu.ntg.sa7sa7.TicketEngine.dto.response.TaskResponse;
import edu.ntg.sa7sa7.TicketEngine.entity.Task;
import edu.ntg.sa7sa7.TicketEngine.entity.TaskPriority;
import edu.ntg.sa7sa7.TicketEngine.entity.TaskSource;
import edu.ntg.sa7sa7.TicketEngine.entity.TaskStatus;
import edu.ntg.sa7sa7.TicketEngine.entity.TaskType;
import edu.ntg.sa7sa7.TicketEngine.exception.DuplicateResourceException;
import edu.ntg.sa7sa7.TicketEngine.exception.ResourceNotFoundException;
import edu.ntg.sa7sa7.TicketEngine.exception.TaskValidationException;
import edu.ntg.sa7sa7.TicketEngine.repository.TaskPriorityRepository;
import edu.ntg.sa7sa7.TicketEngine.repository.TaskRepository;
import edu.ntg.sa7sa7.TicketEngine.repository.TaskSourceRepository;
import edu.ntg.sa7sa7.TicketEngine.repository.TaskStatusRepository;
import edu.ntg.sa7sa7.TicketEngine.repository.TaskTypeRepository;
import edu.ntg.sa7sa7.TicketEngine.service.TaskService;
import jakarta.persistence.criteria.Predicate;
import lombok.RequiredArgsConstructor;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.data.domain.Sort;
import org.springframework.data.jpa.domain.Specification;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;

@Service
@RequiredArgsConstructor
public class TaskServiceImpl implements TaskService {

    private static final Map<String, String> SORT_FIELD_MAP = Map.of(
            "created_at", "createdAt",
            "updated_at", "updatedAt",
            "due_at", "dueTime",
            "start_date", "startTime",
            "task_title", "title",
            "task_id", "id"
    );

    private final TaskRepository taskRepository;
    private final TaskPriorityRepository priorityRepository;
    private final TaskTypeRepository typeRepository;
    private final TaskStatusRepository statusRepository;
    private final TaskSourceRepository sourceRepository;

    @Override
    @Transactional(readOnly = true)
    public TaskPageResponse listTasks(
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
    ) {
        if (page < 0) {
            throw new IllegalArgumentException("page must be greater than or equal to 0");
        }
        if (size < 1 || size > 100) {
            throw new IllegalArgumentException("size must be between 1 and 100");
        }

        Sort sort = parseSort(sortParam);
        Pageable pageable = PageRequest.of(page, size, sort);

        Specification<Task> spec = (root, query, cb) -> {
            List<Predicate> predicates = new ArrayList<>();
            predicates.add(cb.equal(root.get("user").get("id"), userId));

            if (!includeDeleted) {
                predicates.add(cb.isFalse(root.get("isDeleted")));
            }
            if (statusId != null) {
                predicates.add(cb.equal(root.get("status").get("id"), statusId));
            }
            if (priorityId != null) {
                predicates.add(cb.equal(root.get("priority").get("id"), priorityId));
            }
            if (typeId != null) {
                predicates.add(cb.equal(root.get("type").get("id"), typeId));
            }
            if (sourceId != null) {
                predicates.add(cb.equal(root.get("source").get("id"), sourceId));
            }
            if (dueBefore != null) {
                predicates.add(cb.lessThan(root.get("dueTime"), dueBefore));
            }
            if (updatedSince != null) {
                predicates.add(cb.greaterThanOrEqualTo(root.get("updatedAt"), updatedSince));
            }

            return cb.and(predicates.toArray(new Predicate[0]));
        };

        Page<Task> result = taskRepository.findAll(spec, pageable);
        List<TaskResponse> content = result.getContent().stream()
                .map(TaskResponse::from)
                .toList();

        return new TaskPageResponse(
                content,
                result.getNumber(),
                result.getSize(),
                result.getTotalElements(),
                result.getTotalPages()
        );
    }

    @Override
    @Transactional(readOnly = true)
    public TaskResponse getTask(Long taskId, Long userId) {
        Task task = taskRepository.findByIdAndUser_IdAndIsDeletedFalse(taskId, userId)
                .orElseThrow(() -> new ResourceNotFoundException("Task not found"));
        return TaskResponse.from(task);
    }

    @Override
    @Transactional
    public TaskResponse createTask(CreateTaskRequest request, User user) {
        return createTaskInternal(
                request.taskTitle(),
                request.notes(),
                request.priorityId(),
                request.startDate(),
                request.dueAt(),
                request.typeId(),
                request.statusId(),
                request.sourceId(),
                request.parentId(),
                request.externalRef(),
                user
        );
    }

    @Override
    @Transactional(readOnly = true)
    public List<TaskResponse> getSubtasks(Long taskId, Long userId) {
        taskRepository.findByIdAndUser_IdAndIsDeletedFalse(taskId, userId)
                .orElseThrow(() -> new ResourceNotFoundException("Parent task not found"));

        return taskRepository.findByParent_IdAndUser_IdAndIsDeletedFalseOrderByCreatedAtAsc(taskId, userId)
                .stream()
                .map(TaskResponse::from)
                .toList();
    }

    @Override
    @Transactional
    public TaskResponse createSubtask(Long taskId, CreateSubtaskRequest request, User user) {
        taskRepository.findByIdAndUser_IdAndIsDeletedFalse(taskId, user.getId())
                .orElseThrow(() -> new ResourceNotFoundException("Parent task not found"));

        return createTaskInternal(
                request.taskTitle(),
                request.notes(),
                request.priorityId(),
                request.startDate(),
                request.dueAt(),
                request.typeId(),
                request.statusId(),
                request.sourceId(),
                taskId,
                request.externalRef(),
                user
        );
    }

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

    private TaskResponse createTaskInternal(
            String taskTitle,
            String notes,
            Long priorityId,
            LocalDateTime startDate,
            LocalDateTime dueAt,
            Long typeId,
            Long statusId,
            Long sourceId,
            Long parentId,
            String externalRef,
            User user
    ) {
        List<Map<String, Object>> errors = new ArrayList<>();

        TaskPriority priority = priorityRepository.findById(priorityId).orElse(null);
        TaskType type = typeRepository.findById(typeId).orElse(null);
        TaskStatus status = statusRepository.findById(statusId).orElse(null);
        TaskSource source = sourceRepository.findById(sourceId).orElse(null);

        if (priority == null) {
            errors.add(Map.of("field", "priority_id", "message", "Priority does not exist"));
        }
        if (type == null) {
            errors.add(Map.of("field", "type_id", "message", "Type does not exist"));
        }
        if (status == null) {
            errors.add(Map.of("field", "status_id", "message", "Status does not exist"));
        }
        if (source == null) {
            errors.add(Map.of("field", "source_id", "message", "Source does not exist"));
        }

        Task parent = null;
        if (parentId != null) {
            parent = taskRepository.findByIdAndUser_IdAndIsDeletedFalse(parentId, user.getId()).orElse(null);
            if (parent == null) {
                errors.add(Map.of("field", "parent_id", "message", "Parent task does not exist or is not accessible"));
            }
        }

        if (!errors.isEmpty()) {
            throw new TaskValidationException(errors);
        }

        String normalizedExternalRef = (externalRef != null && !externalRef.isBlank()) ? externalRef : null;
        if (normalizedExternalRef != null && taskRepository.existsByUser_IdAndExternalRef(user.getId(), normalizedExternalRef)) {
            throw new DuplicateResourceException("External reference already exists");
        }

        Task task = new Task();
        task.setTitle(taskTitle);
        task.setDescription(notes);
        task.setStartTime(startDate);
        task.setDueTime(dueAt);
        task.setUser(user);
        task.setPriority(priority);
        task.setType(type);
        task.setStatus(status);
        task.setSource(source);
        task.setParent(parent);
        task.setExternalRef(normalizedExternalRef);

        try {
            return TaskResponse.from(taskRepository.saveAndFlush(task));
        } catch (DataIntegrityViolationException ex) {
            if (normalizedExternalRef != null) {
                throw new DuplicateResourceException("External reference already exists");
            }
            throw ex;
        }
    }

    private Sort parseSort(String sortParam) {
        String raw = (sortParam == null || sortParam.isBlank()) ? "created_at,desc" : sortParam.trim();
        String[] parts = raw.split(",", 2);
        String apiField = parts[0].trim();
        String entityField = SORT_FIELD_MAP.get(apiField);
        if (entityField == null) {
            throw new IllegalArgumentException("Invalid sort field: " + apiField);
        }

        Sort.Direction direction = Sort.Direction.ASC;
        if (parts.length == 2) {
            String dir = parts[1].trim().toLowerCase();
            if ("desc".equals(dir)) {
                direction = Sort.Direction.DESC;
            } else if (!"asc".equals(dir)) {
                throw new IllegalArgumentException("Invalid sort direction: " + dir + " (expected asc or desc)");
            }
        }

        return Sort.by(direction, entityField);
    }

    private void hardDeleteWithChildren(Task task, Long userId) {
        List<Task> children = taskRepository.findByParent_IdAndUser_Id(task.getId(), userId);
        for (Task child : children) {
            hardDeleteWithChildren(child, userId);
        }
        taskRepository.delete(task);
    }
}
