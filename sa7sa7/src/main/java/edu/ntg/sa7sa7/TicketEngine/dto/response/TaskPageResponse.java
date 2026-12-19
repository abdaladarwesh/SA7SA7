package edu.ntg.sa7sa7.TicketEngine.dto.response;

import lombok.AllArgsConstructor;
import lombok.Getter;

import java.util.List;
// 40% baa💃
@Getter
@AllArgsConstructor
public class TaskPageResponse {

    private List<TaskResponse> content;
    private int page;
    private int size;

    private long total_elements;
    private int total_pages;
}