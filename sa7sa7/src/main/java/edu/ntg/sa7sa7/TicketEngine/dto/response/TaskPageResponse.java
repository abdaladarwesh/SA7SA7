package edu.ntg.sa7sa7.TicketEngine.dto.response;
import edu.ntg.sa7sa7.TicketEngine.entity.Task;
import java.util.List;
public class TaskPageResponse {
    private List<Task> content;
    private int page;
    private int size;
    private long total_elements;
    private int total_pages;

    public TaskPageResponse(
            List<Task> content,
            int page,
            int size,
            long total_elements,
            int total_pages
    ) {
        this.content = content;
        this.page = page;
        this.size = size;
        this.total_elements = total_elements;
        this.total_pages = total_pages;
    }

    public List<Task> getContent() {
        return content;
    }

    public int getPage() {
        return page;
    }

    public int getSize() {
        return size;
    }

    public long getTotal_elements() {
        return total_elements;
    }

    public int getTotal_pages() {
        return total_pages;
    }
}
