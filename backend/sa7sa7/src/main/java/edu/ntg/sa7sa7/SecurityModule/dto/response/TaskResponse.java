package edu.ntg.sa7sa7.SecurityModule.dto.response;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDateTime;

@Data
@AllArgsConstructor
@NoArgsConstructor
@Builder
public class TaskResponse {

    private Long task_id;

    private String task_title;

    private String notes;

    private LocalDateTime start_date;

    private LocalDateTime due_at;

    private LocalDateTime created_at;

    private LocalDateTime updated_at;

    private Long user_id;

    private Long priority_id;

    private Long type_id;

    private Long status_id;

    private Long source_id;

    private Long parent_id;

    private String external_ref;

    private boolean is_deleted;

    private int version;
}
