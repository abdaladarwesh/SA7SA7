package edu.ntg.sa7sa7.TicketEngine.service;

import edu.ntg.sa7sa7.TicketEngine.dto.response.TypeLookup;

import java.util.List;

public interface LookupService {
    List<TypeLookup> getTypes();
}