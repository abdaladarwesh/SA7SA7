package edu.ntg.sa7sa7.TicketEngine.entity;

import edu.ntg.sa7sa7.SecurityModule.entity.User;
import jakarta.persistence.*;
import lombok.*;

import java.time.LocalDateTime;

@AllArgsConstructor
@NoArgsConstructor
@Setter
@Getter
@Entity
@Table(
        name = "tasks",
        indexes = {
                @Index(
                        name = "uk_tasks_user_external_ref",
                        columnList = "user_id, external_ref",
                        unique = true
                )
        }
)
public class Task {
    @Id
    @GeneratedValue(strategy = GenerationType.SEQUENCE)
    @Column(name = "id")
    private Long id;

    @Column(name = "title", nullable = false)
    private String title;

    @Column(name = "description")
    private String description;

    @Column(name = "start_time")
    private LocalDateTime startTime;

    @Column(name = "due_time")
    private LocalDateTime dueTime;

    @Column(name = "created_at", nullable = false)
    private LocalDateTime createdAt;

    @Column(name = "updated_at", nullable = false)
    private LocalDateTime updatedAt;

    @ManyToOne(optional = false)
    @JoinColumn(name = "user_id", nullable = false)
    private User user;

    @ManyToOne(optional = false)
    @JoinColumn(name = "task_type_id",nullable = false)
    private TaskType type;

    @ManyToOne(optional = false)
    @JoinColumn(name = "task_status_id" , nullable = false)
    private TaskStatus status;

    @ManyToOne(optional = false)
    @JoinColumn(name = "task_source_id", nullable = false)
    private TaskSource source;

    @ManyToOne(optional = false)
    @JoinColumn(name = "task_priority_id",nullable = false)
    private TaskPriority priority;

    @ManyToOne
    @JoinColumn(name = "parent_task_id")
    private Task parent;

    @Column(name = "is_deleted" , nullable = false)
    private boolean isDeleted;

    @Column(name = "external_ref", length = 255)
    private String externalRef;

    @Column(name = "version", nullable = false)
    @Version
    @Setter(AccessLevel.NONE)
    private int version;

    @PrePersist
    public void beforeInsert() {
        LocalDateTime now = LocalDateTime.now();
        this.createdAt = now;
        this.updatedAt = now;
        this.isDeleted = false;
    }

    @PreUpdate
    public void beforeUpdate(){
        this.updatedAt = LocalDateTime.now();
    }








}
