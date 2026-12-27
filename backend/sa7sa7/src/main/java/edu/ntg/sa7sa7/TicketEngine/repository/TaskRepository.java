package edu.ntg.sa7sa7.TicketEngine.repository;

import edu.ntg.sa7sa7.TicketEngine.entity.Task;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.JpaSpecificationExecutor;

import java.util.List;
import java.util.Optional;

public interface TaskRepository extends JpaRepository<Task, Long>, JpaSpecificationExecutor<Task> {
    Optional<Task> findByIdAndUser_Id(Long id, Long userId);
    Optional<Task> findByIdAndUser_IdAndIsDeletedFalse(Long id, Long userId);
    List<Task> findByParent_IdAndUser_Id(Long parentId, Long userId);
    List<Task> findByParent_IdAndUser_IdAndIsDeletedFalseOrderByCreatedAtAsc(Long parentId, Long userId);
    boolean existsByUser_IdAndExternalRef(Long userId, String externalRef);
}
