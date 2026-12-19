package edu.ntg.sa7sa7.SecurityModule.dto.request;


import com.fasterxml.jackson.annotation.JsonIgnoreProperties;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDateTime;

@Data
@NoArgsConstructor
@AllArgsConstructor
@JsonIgnoreProperties(ignoreUnknown = true)
public class CreateSubtaskRequest {

    @NotBlank(message = "Task title is required")
    @Size(max = 255, message = "Task title must not exceed 255 characters")
    private String task_title;

    private String notes;

    private LocalDateTime start_date;

    private LocalDateTime due_at;

    @NotNull(message = "Priority ID is required")
    private Long priority_id;

    @NotNull(message = "Type ID is required")
    private Long type_id;

    @NotNull(message = "Status ID is required")
    private Long status_id;

    @NotNull(message = "Source ID is required")
    private Long source_id;

    @Size(max = 255, message = "External reference must not exceed 255 characters")
    private String external_ref;
}
