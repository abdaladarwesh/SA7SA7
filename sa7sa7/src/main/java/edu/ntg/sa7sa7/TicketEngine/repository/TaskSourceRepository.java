package edu.ntg.sa7sa7.TicketEngine.repository;

import edu.ntg.sa7sa7.TicketEngine.entity.TaskSource;
import org.springframework.data.jpa.repository.JpaRepository;

interface TaskSourceRepository extends JpaRepository<TaskSource, Long> {
}
