
package edu.ntg.sa7sa7.TicketEngine.repository;

import edu.ntg.sa7sa7.TicketEngine.entity.Task;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

public interface TaskRepository extends JpaRepository<Task, Long> {

    // Check duplicate external_ref for the same user
    boolean existsByUser_IdAndExternalRef(Long userId, String externalRef);

    // Find task by user and external_ref
    Optional<Task> findByUser_IdAndExternalRef(Long userId, String externalRef);

    // Get all active subtasks ordered by createdAt ascending
    List<Task> findByParent_IdAndUser_IdAndIsDeletedFalseOrderByCreatedAtAsc(
            Long parentId,
            Long userId
    );
}
