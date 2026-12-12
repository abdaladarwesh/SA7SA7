package edu.ntg.sa7sa7.TicketEngine.services;

import edu.ntg.sa7sa7.TicketEngine.entity.Task;
import edu.ntg.sa7sa7.TicketEngine.repository.TaskRepository;
import org.springframework.data.jpa.domain.Specification;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import java.time.LocalDateTime;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.data.domain.Sort;
import java.util.List;
import java.util.ArrayList;
import java.util.Map;

@Service
public class TaskService {
    @Autowired
    private TaskRepository taskRepository;

    public Page<Task> getTasks(
            Long userId, Long statusId, Long priorityId, Long typeId, Long sourceId, LocalDateTime dueBefore, LocalDateTime updatedSince, boolean includeDeleted, int page, int size,List<String> sortParams) {
        Specification<Task> spec = (root, query, cb) ->
          cb.equal(root.get("user").get("id"), userId);

        if (statusId != null) {
            spec = spec.and((root, query, cb) ->
             cb.equal(root.get("status").get("id"), statusId));

        }
        if (priorityId != null) {
            spec = spec.and((root, query, cb) ->
            cb.equal(root.get("priority").get("id"), priorityId));
        }
        if (typeId != null) {
            spec = spec.and((root, query, cb) ->
                    cb.equal(root.get("type").get("id"), typeId));
        }
        if (sourceId != null) {
            spec = spec.and((root, query, cb) ->
                    cb.equal(root.get("source").get("id"), sourceId));
        }

        if (dueBefore != null) {
            spec = spec.and((root, query, cb) ->
                    cb.lessThan(root.get("dueTime"), dueBefore));
        }

        if (updatedSince != null) {
            spec = spec.and((root, query, cb) ->
                    cb.greaterThan(root.get("updatedAt"), updatedSince));
        }

        if (!includeDeleted) {
            spec = spec.and((root, query, cb) ->
                    cb.isFalse(root.get("isDeleted")));
        }

        Sort sort = buildSort(sortParams);

        Pageable pageable = PageRequest.of(page, size, sort);
        return taskRepository.findAll(spec, pageable);


    }
    private Sort buildSort(List<String> sortParams) {

        if (sortParams == null || sortParams.isEmpty()) {
            return Sort.by(Sort.Direction.DESC, "createdAt");
        }

        Map<String, String> allowedFields = Map.of(
                "created_at", "createdAt",
                "updated_at", "updatedAt",
                "due_at", "dueTime",
                "start_date", "startTime",
                "task_title", "title",
                "priority_id", "priority.id",
                "status_id", "status.id"
        );

        List<Sort.Order> orders = new ArrayList<>();

        for (String sortParam : sortParams) {

            String[] parts = sortParam.split(",", -1);
            if (parts.length != 2) {
                throw new IllegalArgumentException("Invalid sort format");
            }

            String field = parts[0].trim();
            String direction = parts[1].trim();

            if (!allowedFields.containsKey(field)) {
                throw new IllegalArgumentException("Invalid sort field");
            }

            Sort.Direction sortDirection;

            if (direction.equalsIgnoreCase("asc")) {
                sortDirection = Sort.Direction.ASC;
            } else if (direction.equalsIgnoreCase("desc")) {
                sortDirection = Sort.Direction.DESC;
            } else {
                throw new IllegalArgumentException("Invalid sort direction");
            }

            orders.add(new Sort.Order(
                    sortDirection,
                    allowedFields.get(field)
            ));
        }

        return Sort.by(orders);
    }
    public boolean softDeleteTask(Long taskId, Long userId) {

        Task task = taskRepository.findById(taskId).orElse(null);

        if (task == null) {
            return false;
        }

        if (!task.getUser().getId().equals(userId)) {
            return false;
        }

        if (!task.isDeleted()) {
            task.setDeleted(true);
            taskRepository.save(task);
        }

        return true;
    }
}