package edu.ntg.sa7sa7.TicketEngine.controller;

import edu.ntg.sa7sa7.TicketEngine.entity.Task;
import edu.ntg.sa7sa7.TicketEngine.services.TaskService;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;
import edu.ntg.sa7sa7.SecurityModule.security.CustomUserDetails;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import java.time.LocalDateTime;
import org.springframework.data.domain.Page;
import edu.ntg.sa7sa7.TicketEngine.dto.response.TaskPageResponse;
import java.util.List;
import java.util.Arrays;
import jakarta.servlet.http.HttpServletRequest;
import java.util.Map;
@RestController
@RequestMapping("/tasks")
public class TaskController {
    @Autowired
    private TaskService taskService;

    @GetMapping
    public ResponseEntity<?> getTasks(
            @RequestParam(required = false) Long status_id,
            @RequestParam(required = false) Long priority_id,
            @RequestParam(required = false) Long type_id,
            @RequestParam(required = false) Long source_id,
            @RequestParam(required = false)
            @DateTimeFormat(iso = DateTimeFormat.ISO.DATE_TIME)
            LocalDateTime due_before,
            @RequestParam(required = false)
            @DateTimeFormat(iso = DateTimeFormat.ISO.DATE_TIME)
            LocalDateTime updated_since,
            @RequestParam(defaultValue = "false")
            boolean include_deleted,
            @RequestParam(defaultValue = "0")
            int page,
            @RequestParam(defaultValue = "20")
            int size,HttpServletRequest request
    ) {
        if (page < 0 || size < 1 || size > 100) {
            return ResponseEntity.badRequest().build();
        }

        Authentication authentication =
                SecurityContextHolder.getContext().getAuthentication();

        CustomUserDetails userDetails =
                (CustomUserDetails) authentication.getPrincipal();

        Long userId = userDetails.getUser().getId();

        Page<Task> tasks;

        try {
            String[] sortValues = request.getParameterValues("sort");

            List<String> sort = sortValues == null
                    ? null
                    : Arrays.asList(sortValues);
            tasks = taskService.getTasks(
                    userId,
                    status_id,
                    priority_id,
                    type_id,
                    source_id,
                    due_before,
                    updated_since,
                    include_deleted,
                    page,
                    size,
                    sort
            );
        } catch (IllegalArgumentException e) {
            return ResponseEntity.badRequest().body(
                    Map.of(
                            "status", 400,
                            "errorCode", "VALIDATION_ERROR",
                            "message", e.getMessage()
                    )
            );
        }
        TaskPageResponse response = new TaskPageResponse(
                tasks.getContent(),
                tasks.getNumber(),
                tasks.getSize(),
                tasks.getTotalElements(),
                tasks.getTotalPages()
        );

        return ResponseEntity.ok(response);    }
    @DeleteMapping("/{id}")
    public ResponseEntity<?> deleteTask(@PathVariable Long id) {

        Authentication authentication =
                SecurityContextHolder.getContext().getAuthentication();

        CustomUserDetails userDetails =
                (CustomUserDetails) authentication.getPrincipal();

        Long userId = userDetails.getUser().getId();

        boolean deleted = taskService.softDeleteTask(id, userId);

        if (!deleted) {
            return ResponseEntity.notFound().build();
        }

        return ResponseEntity.noContent().build();
    }
}
