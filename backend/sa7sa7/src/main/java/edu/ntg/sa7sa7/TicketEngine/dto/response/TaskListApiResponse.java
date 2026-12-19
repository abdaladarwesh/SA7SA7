
package edu.ntg.sa7sa7.TicketEngine.dto.response;

import edu.ntg.sa7sa7.SecurityModule.dto.response.TaskResponse;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDateTime;
import java.util.List;

@Data
@AllArgsConstructor
@NoArgsConstructor
@Builder
public class TaskListApiResponse {

    private boolean success;
    private int status;
    private String message;
    private LocalDateTime timestamp;
    private List<TaskResponse> data;
}
