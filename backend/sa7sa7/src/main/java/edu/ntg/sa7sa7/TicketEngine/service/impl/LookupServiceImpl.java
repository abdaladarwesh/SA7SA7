package edu.ntg.sa7sa7.TicketEngine.service.impl;

import edu.ntg.sa7sa7.TicketEngine.dto.response.TypeLookup;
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

    @Override
    public List<TypeLookup> getTypes() {
        return taskTypeRepository.findAll(Sort.by("type"))
                .stream()
                .map(t -> new TypeLookup(t.getId(), t.getType()))
                .toList();
    }
}