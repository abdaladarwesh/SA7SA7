package edu.ntg.sa7sa7.TicketEngine.service.impl;

import edu.ntg.sa7sa7.TicketEngine.dto.response.PriorityLookup;
import edu.ntg.sa7sa7.TicketEngine.dto.response.SourceLookup;
import edu.ntg.sa7sa7.TicketEngine.dto.response.StatusLookup;
import edu.ntg.sa7sa7.TicketEngine.dto.response.TypeLookup;
import edu.ntg.sa7sa7.TicketEngine.repository.TaskPriorityRepository;
import edu.ntg.sa7sa7.TicketEngine.repository.TaskSourceRepository;
import edu.ntg.sa7sa7.TicketEngine.repository.TaskStatusRepository;
import edu.ntg.sa7sa7.TicketEngine.repository.TaskTypeRepository;
import edu.ntg.sa7sa7.TicketEngine.service.LookupService;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Sort;
import org.springframework.stereotype.Service;

import java.util.List;

@Service
@RequiredArgsConstructor
public class LookupServiceImpl implements LookupService {

    private final TaskTypeRepository taskTypeRepository;
    private final TaskPriorityRepository taskPriorityRepository;
    private final TaskSourceRepository taskSourceRepository;
    private final TaskStatusRepository taskStatusRepository;

    @Override
    public List<TypeLookup> getTypes() {
        return taskTypeRepository.findAll(Sort.by("type"))
                .stream()
                .map(t -> new TypeLookup(t.getId(), t.getType()))
                .toList();
    }

    @Override
    public List<PriorityLookup> getPriorities() {
        return taskPriorityRepository.findAll(Sort.by("priority"))
                .stream()
                .map(p -> new PriorityLookup(p.getId(), p.getPriority()))
                .toList();
    }

    @Override
    public List<SourceLookup> getSources() {
        return taskSourceRepository.findAll(Sort.by("source"))
                .stream()
                .map(s -> new SourceLookup(s.getId(), s.getSource()))
                .toList();
    }

    @Override
    public List<StatusLookup> getStatuses() {
        return taskStatusRepository.findAll(Sort.by("status"))
                .stream()
                .map(s -> new StatusLookup(s.getId(), s.getStatus()))
                .toList();
    }
}
