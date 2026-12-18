package edu.ntg.sa7sa7.TicketEngine.repository;

import edu.ntg.sa7sa7.TicketEngine.entity.TaskSource;
import org.springframework.data.jpa.repository.JpaRepository;

public interface TaskSourceRepository extends JpaRepository<TaskSource, Long> {
    boolean existsBySource(String source);
}
