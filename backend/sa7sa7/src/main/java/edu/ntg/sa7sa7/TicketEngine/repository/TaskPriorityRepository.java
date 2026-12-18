package edu.ntg.sa7sa7.TicketEngine.repository;

import edu.ntg.sa7sa7.TicketEngine.entity.TaskPriority;
import org.springframework.data.jpa.repository.JpaRepository;

public interface TaskPriorityRepository extends JpaRepository<TaskPriority, Long> {
    boolean existsByPriority(String priority);
}
