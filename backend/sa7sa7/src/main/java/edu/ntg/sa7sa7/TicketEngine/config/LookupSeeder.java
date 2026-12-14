package edu.ntg.sa7sa7.TicketEngine.config;

import edu.ntg.sa7sa7.TicketEngine.entity.TaskPriority;
import edu.ntg.sa7sa7.TicketEngine.entity.TaskSource;
import edu.ntg.sa7sa7.TicketEngine.entity.TaskStatus;
import edu.ntg.sa7sa7.TicketEngine.entity.TaskType;
import edu.ntg.sa7sa7.TicketEngine.repository.TaskPriorityRepository;
import edu.ntg.sa7sa7.TicketEngine.repository.TaskSourceRepository;
import edu.ntg.sa7sa7.TicketEngine.repository.TaskStatusRepository;
import edu.ntg.sa7sa7.TicketEngine.repository.TaskTypeRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.boot.ApplicationArguments;
import org.springframework.boot.ApplicationRunner;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

@Component
@RequiredArgsConstructor
public class LookupSeeder implements ApplicationRunner {

    private final TaskTypeRepository typeRepository;
    private final TaskStatusRepository statusRepository;
    private final TaskSourceRepository sourceRepository;
    private final TaskPriorityRepository priorityRepository;

    @Override
    @Transactional
    public void run(ApplicationArguments args) {

        for (String name : List.of("TASK", "EXAM")) {
            if (!typeRepository.existsByType(name)) {
                TaskType e = new TaskType();
                e.setType(name);
                typeRepository.save(e);
            }
        }

        for (String name : List.of("DRAFT", "INBOX", "PLANNED", "DONE")) {
            if (!statusRepository.existsByStatus(name)) {
                TaskStatus e = new TaskStatus();
                e.setStatus(name);
                statusRepository.save(e);
            }
        }

        for (String name : List.of("APP", "WHATSAPP", "OCR")) {
            if (!sourceRepository.existsBySource(name)) {
                TaskSource e = new TaskSource();
                e.setSource(name);
                sourceRepository.save(e);
            }
        }

        for (String name : List.of("HIGH", "MEDIUM", "LOW")) {
            if (!priorityRepository.existsByPriority(name)) {
                TaskPriority e = new TaskPriority();
                e.setPriority(name);
                priorityRepository.save(e);
            }
        }
    }
}