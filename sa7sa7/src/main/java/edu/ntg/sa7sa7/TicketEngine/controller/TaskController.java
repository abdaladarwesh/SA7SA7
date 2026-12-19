package edu.ntg.sa7sa7.TicketEngine.controller;

import edu.ntg.sa7sa7.TicketEngine.dto.response.APIResponse;
import edu.ntg.sa7sa7.TicketEngine.dto.response.TaskPageResponse;
import edu.ntg.sa7sa7.TicketEngine.dto.response.TaskResponse;
import edu.ntg.sa7sa7.TicketEngine.entity.Task;
import edu.ntg.sa7sa7.TicketEngine.services.TaskService;
import edu.ntg.sa7sa7.SecurityModule.security.CustomUserDetails;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.web.bind.annotation.*;

import jakarta.servlet.http.HttpServletRequest;

import java.time.LocalDateTime;
import java.util.Arrays;
import java.util.List;

import org.springframework.data.domain.Page;

@RestController
@RequestMapping("/api/v1/tasks") // first edit ya abdullah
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

            @RequestParam(defaultValue = "false") boolean include_deleted,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "20") int size,

            HttpServletRequest request
    ) {

        // Validate pagination
        if (page < 0 || size < 1 || size > 100) {
            return badRequest("Invalid page or size");
        }

        // Get authenticated user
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
            return badRequest(e.getMessage());
        }

        // Convert Task entities to safe DTOs
        List<TaskResponse> taskResponses = tasks.getContent()
                .stream()
                .map(TaskResponse::from)
                .toList();

        TaskPageResponse data = new TaskPageResponse(
                taskResponses,
                tasks.getNumber(),
                tasks.getSize(),
                tasks.getTotalElements(),
                tasks.getTotalPages()
        );

        // Standard API response envelope
        APIResponse<TaskPageResponse> response =
                APIResponse.<TaskPageResponse>builder()
                        .success(true)
                        .status(200)
                        .message("Tasks retrieved successfully")
                        .timestamp(LocalDateTime.now())
                        .data(data)
                        .build();

        return ResponseEntity.ok(response);
    }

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

    // Standard 400 response ya abdullah
    private ResponseEntity<APIResponse<Object>> badRequest(String message) {

        APIResponse<Object> response =
                APIResponse.<Object>builder()
                        .success(false)
                        .status(400)
                        .message(message)
                        .timestamp(LocalDateTime.now())
                        .data(null)
                        .build();

        return ResponseEntity.badRequest().body(response);
    }
}