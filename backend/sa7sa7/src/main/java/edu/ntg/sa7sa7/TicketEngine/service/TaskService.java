package edu.ntg.sa7sa7.TicketEngine.service;

public interface TaskService {
    void deleteTask(Long taskId, Long userId, boolean hard);
}
