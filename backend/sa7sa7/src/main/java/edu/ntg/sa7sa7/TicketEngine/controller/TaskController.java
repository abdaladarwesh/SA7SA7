package edu.ntg.sa7sa7.TicketEngine.controller;

import edu.ntg.sa7sa7.SecurityModule.security.CustomUserDetails;
import edu.ntg.sa7sa7.TicketEngine.dto.request.CreateSubtaskRequest;
import edu.ntg.sa7sa7.TicketEngine.dto.request.CreateTaskRequest;
import edu.ntg.sa7sa7.TicketEngine.dto.response.APIResponse;
import edu.ntg.sa7sa7.TicketEngine.dto.response.TaskPageResponse;
import edu.ntg.sa7sa7.TicketEngine.dto.response.TaskResponse;
import edu.ntg.sa7sa7.TicketEngine.service.TaskService;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.time.LocalDateTime;
import java.util.List;

@RestController
@RequestMapping("/api/v1/tasks")
@RequiredArgsConstructor
public class TaskController {

    private final TaskService taskService;

    @GetMapping
    public ResponseEntity<APIResponse<TaskPageResponse>> listTasks(
            @RequestParam(name = "status_id", required = false) Long statusId,
            @RequestParam(name = "priority_id", required = false) Long priorityId,
            @RequestParam(name = "type_id", required = false) Long typeId,
            @RequestParam(name = "source_id", required = false) Long sourceId,
            @RequestParam(name = "due_before", required = false)
            @DateTimeFormat(iso = DateTimeFormat.ISO.DATE_TIME) LocalDateTime dueBefore,
            @RequestParam(name = "updated_since", required = false)
            @DateTimeFormat(iso = DateTimeFormat.ISO.DATE_TIME) LocalDateTime updatedSince,
            @RequestParam(name = "include_deleted", defaultValue = "false") boolean includeDeleted,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "20") int size,
            @RequestParam(defaultValue = "created_at,desc") String sort,
            @AuthenticationPrincipal CustomUserDetails userDetails
    ) {
        TaskPageResponse data = taskService.listTasks(
                userDetails.getUser().getId(),
                statusId,
                priorityId,
                typeId,
                sourceId,
                dueBefore,
                updatedSince,
                includeDeleted,
                page,
                size,
                sort
        );

        APIResponse<TaskPageResponse> response = APIResponse.<TaskPageResponse>builder()
                .success(true)
                .status(HttpStatus.OK.value())
                .message("Tasks retrieved successfully")
                .timestamp(LocalDateTime.now())
                .data(data)
                .build();

        return ResponseEntity.ok(response);
    }

    @PostMapping
    public ResponseEntity<APIResponse<TaskResponse>> createTask(
            @Valid @RequestBody CreateTaskRequest request,
            @AuthenticationPrincipal CustomUserDetails userDetails
    ) {
        TaskResponse data = taskService.createTask(request, userDetails.getUser());

        APIResponse<TaskResponse> response = APIResponse.<TaskResponse>builder()
                .success(true)
                .status(HttpStatus.CREATED.value())
                .message("Task created successfully")
                .timestamp(LocalDateTime.now())
                .data(data)
                .build();

        return ResponseEntity.status(HttpStatus.CREATED).body(response);
    }

    @GetMapping("/{taskId}")
    public ResponseEntity<APIResponse<TaskResponse>> getTask(
            @PathVariable Long taskId,
            @AuthenticationPrincipal CustomUserDetails userDetails
    ) {
        TaskResponse data = taskService.getTask(taskId, userDetails.getUser().getId());

        APIResponse<TaskResponse> response = APIResponse.<TaskResponse>builder()
                .success(true)
                .status(HttpStatus.OK.value())
                .message("Task retrieved successfully")
                .timestamp(LocalDateTime.now())
                .data(data)
                .build();

        return ResponseEntity.ok(response);
    }

    @GetMapping("/{taskId}/subtasks")
    public ResponseEntity<APIResponse<List<TaskResponse>>> getSubtasks(
            @PathVariable Long taskId,
            @AuthenticationPrincipal CustomUserDetails userDetails
    ) {
        List<TaskResponse> data = taskService.getSubtasks(taskId, userDetails.getUser().getId());

        APIResponse<List<TaskResponse>> response = APIResponse.<List<TaskResponse>>builder()
                .success(true)
                .status(HttpStatus.OK.value())
                .message("Subtasks retrieved successfully")
                .timestamp(LocalDateTime.now())
                .data(data)
                .build();

        return ResponseEntity.ok(response);
    }

    @PostMapping("/{taskId}/subtasks")
    public ResponseEntity<APIResponse<TaskResponse>> createSubtask(
            @PathVariable Long taskId,
            @Valid @RequestBody CreateSubtaskRequest request,
            @AuthenticationPrincipal CustomUserDetails userDetails
    ) {
        TaskResponse data = taskService.createSubtask(taskId, request, userDetails.getUser());

        APIResponse<TaskResponse> response = APIResponse.<TaskResponse>builder()
                .success(true)
                .status(HttpStatus.CREATED.value())
                .message("Subtask created successfully")
                .timestamp(LocalDateTime.now())
                .data(data)
                .build();

        return ResponseEntity.status(HttpStatus.CREATED).body(response);
    }

    @DeleteMapping("/{taskId}")
    public ResponseEntity<APIResponse<Void>> deleteTask(
            @PathVariable Long taskId,
            @RequestParam(defaultValue = "false") boolean hard,
            @AuthenticationPrincipal CustomUserDetails userDetails
    ) {
        taskService.deleteTask(taskId, userDetails.getUser().getId(), hard);

        APIResponse<Void> response = APIResponse.<Void>builder()
                .success(true)
                .status(HttpStatus.OK.value())
                .message(hard ? "Task permanently deleted successfully" : "Task deleted successfully")
                .timestamp(LocalDateTime.now())
                .build();

        return ResponseEntity.ok(response);
    }
}
