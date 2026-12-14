package edu.ntg.sa7sa7.TicketEngine.repository;

import edu.ntg.sa7sa7.TicketEngine.entity.TaskStatus;
import org.springframework.data.jpa.repository.JpaRepository;

public interface TaskStatusRepository extends JpaRepository<TaskStatus, Long> {
    boolean existsByStatus(String status);
}
