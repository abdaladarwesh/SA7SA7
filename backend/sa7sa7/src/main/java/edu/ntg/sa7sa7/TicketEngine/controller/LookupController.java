package edu.ntg.sa7sa7.TicketEngine.controller;

import edu.ntg.sa7sa7.TicketEngine.dto.response.APIResponse;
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
}