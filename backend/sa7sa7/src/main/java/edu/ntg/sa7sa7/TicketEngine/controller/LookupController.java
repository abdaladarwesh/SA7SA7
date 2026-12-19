package edu.ntg.sa7sa7.TicketEngine.controller;

import edu.ntg.sa7sa7.TicketEngine.dto.response.APIResponse;
import edu.ntg.sa7sa7.TicketEngine.dto.response.PriorityLookup;
import edu.ntg.sa7sa7.TicketEngine.dto.response.SourceLookup;
import edu.ntg.sa7sa7.TicketEngine.dto.response.StatusLookup;
import edu.ntg.sa7sa7.TicketEngine.dto.response.TypeLookup;
import edu.ntg.sa7sa7.TicketEngine.service.LookupService;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.time.LocalDateTime;
import java.util.List;

@RestController
@RequestMapping("/api/v1/lookups")
@RequiredArgsConstructor
public class LookupController {

    private final LookupService lookupService;

    @GetMapping("/types")
    public ResponseEntity<APIResponse<List<TypeLookup>>> getTypes() {
        APIResponse<List<TypeLookup>> response = APIResponse.<List<TypeLookup>>builder()
                .success(true)
                .status(200)
                .message("Task types retrieved successfully")
                .timestamp(LocalDateTime.now())
                .data(lookupService.getTypes())
                .build();
        return ResponseEntity.ok(response);
    }

    @GetMapping("/priorities")
    public ResponseEntity<APIResponse<List<PriorityLookup>>> getPriorities() {
        APIResponse<List<PriorityLookup>> response = APIResponse.<List<PriorityLookup>>builder()
                .success(true)
                .status(200)
                .message("Task priorities retrieved successfully")
                .timestamp(LocalDateTime.now())
                .data(lookupService.getPriorities())
                .build();
        return ResponseEntity.ok(response);
    }

    @GetMapping("/sources")
    public ResponseEntity<APIResponse<List<SourceLookup>>> getSources() {
        APIResponse<List<SourceLookup>> response = APIResponse.<List<SourceLookup>>builder()
                .success(true)
                .status(200)
                .message("Task sources retrieved successfully")
                .timestamp(LocalDateTime.now())
                .data(lookupService.getSources())
                .build();
        return ResponseEntity.ok(response);
    }

    @GetMapping("/statuses")
    public ResponseEntity<APIResponse<List<StatusLookup>>> getStatuses() {
        APIResponse<List<StatusLookup>> response = APIResponse.<List<StatusLookup>>builder()
                .success(true)
                .status(200)
                .message("Task statuses retrieved successfully")
                .timestamp(LocalDateTime.now())
                .data(lookupService.getStatuses())
                .build();
        return ResponseEntity.ok(response);
    }
}
