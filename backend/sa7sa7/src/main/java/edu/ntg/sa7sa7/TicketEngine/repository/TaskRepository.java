package edu.ntg.sa7sa7.TicketEngine.repository;

import edu.ntg.sa7sa7.TicketEngine.entity.Task;
import org.springframework.data.jpa.repository.JpaRepository;

interface TaskRepository extends JpaRepository<Task, Long> {
}
