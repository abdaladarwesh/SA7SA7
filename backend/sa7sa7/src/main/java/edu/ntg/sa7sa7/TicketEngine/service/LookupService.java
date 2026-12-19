package edu.ntg.sa7sa7.TicketEngine.service;

import edu.ntg.sa7sa7.TicketEngine.dto.response.PriorityLookup;
import edu.ntg.sa7sa7.TicketEngine.dto.response.SourceLookup;
import edu.ntg.sa7sa7.TicketEngine.dto.response.StatusLookup;
import edu.ntg.sa7sa7.TicketEngine.dto.response.TypeLookup;

import java.util.List;

public interface LookupService {
    List<TypeLookup> getTypes();

    List<SourceLookup> getSources();

    List<PriorityLookup> getPriorities();

    List<StatusLookup> getStatuses();
}