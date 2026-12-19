package edu.ntg.sa7sa7.TicketEngine.controller;

import edu.ntg.sa7sa7.SecurityModule.security.CustomUserDetails;
import edu.ntg.sa7sa7.TicketEngine.dto.response.APIResponse;
import edu.ntg.sa7sa7.TicketEngine.service.TaskService;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.time.LocalDateTime;

@RestController
@RequestMapping("/api/v1/tasks")
@RequiredArgsConstructor
public class TaskController {

    private final TaskService taskService;

    @DeleteMapping("/{taskId}")
    public ResponseEntity<APIResponse<Void>> deleteTask(
            @PathVariable Long taskId,
            @RequestParam(defaultValue = "false") boolean hard,
            @AuthenticationPrincipal CustomUserDetails userDetails
    ) {
        taskService.deleteTask(taskId, userDetails.getUser().getId(), hard);

        APIResponse<Void> response = APIResponse.<Void>builder()
                .success(true)
                .status(200)
                .message(hard ? "Task permanently deleted successfully" : "Task deleted successfully")
                .timestamp(LocalDateTime.now())
                .build();

        return ResponseEntity.ok(response);
    }
}
