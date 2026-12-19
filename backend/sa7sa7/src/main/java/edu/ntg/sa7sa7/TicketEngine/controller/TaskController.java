
package edu.ntg.sa7sa7.TicketEngine.controller;

import edu.ntg.sa7sa7.SecurityModule.dto.request.TaskCreateRequest;
import edu.ntg.sa7sa7.SecurityModule.dto.request.CreateSubtaskRequest;
import edu.ntg.sa7sa7.SecurityModule.dto.response.TaskResponse;
import edu.ntg.sa7sa7.SecurityModule.entity.User;

import edu.ntg.sa7sa7.TicketEngine.dto.response.APIResponse;
import edu.ntg.sa7sa7.TicketEngine.dto.response.TaskListApiResponse;
import edu.ntg.sa7sa7.TicketEngine.Service.TaskService;

import jakarta.validation.Valid;

import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;

import java.time.LocalDateTime;
import java.util.List;

@RestController
@RequestMapping("/api/v1/tasks")
public class TaskController {

    private final TaskService taskService;

    public TaskController(TaskService taskService) {
        this.taskService = taskService;
    }

    // POST: Create Task
    @PostMapping
    public ResponseEntity<APIResponse<TaskResponse>> createTask(
            @Valid @RequestBody TaskCreateRequest request,
            @AuthenticationPrincipal(expression = "user") User user) {

        TaskResponse taskResponse =
                taskService.createTask(request, user);

        APIResponse<TaskResponse> response =
                APIResponse.<TaskResponse>builder()
                        .success(true)
                        .status(HttpStatus.CREATED.value())
                        .message("Task created successfully")
                        .timestamp(LocalDateTime.now())
                        .data(taskResponse)
                        .build();

        return ResponseEntity
                .status(HttpStatus.CREATED)
                .body(response);
    }

    // GET: Get all subtasks
    // No pagination. Ordered by created_at ascending.
    @GetMapping("/{taskId}/subtasks")
    public ResponseEntity<TaskListApiResponse> getSubtasks(
            @PathVariable Long taskId,
            @AuthenticationPrincipal(expression = "user") User user) {

        List<TaskResponse> subtasks =
                taskService.getSubtasks(taskId, user);

        TaskListApiResponse response =
                TaskListApiResponse.builder()
                        .success(true)
                        .status(HttpStatus.OK.value())
                        .message("Subtasks retrieved successfully. Full list without pagination, ordered by created_at ascending.")
                        .timestamp(LocalDateTime.now())
                        .data(subtasks)
                        .build();

        return ResponseEntity.ok(response);
    }

    // POST: Create Subtask
    @PostMapping("/{taskId}/subtasks")
    public ResponseEntity<APIResponse<TaskResponse>> createSubtask(
            @PathVariable Long taskId,
            @Valid @RequestBody CreateSubtaskRequest request,
            @AuthenticationPrincipal(expression = "user") User user) {

        TaskResponse taskResponse =
                taskService.createSubtask(taskId, request, user);

        APIResponse<TaskResponse> response =
                APIResponse.<TaskResponse>builder()
                        .success(true)
                        .status(HttpStatus.CREATED.value())
                        .message("Subtask created successfully")
                        .timestamp(LocalDateTime.now())
                        .data(taskResponse)
                        .build();

        return ResponseEntity
                .status(HttpStatus.CREATED)
                .body(response);
    }
}


