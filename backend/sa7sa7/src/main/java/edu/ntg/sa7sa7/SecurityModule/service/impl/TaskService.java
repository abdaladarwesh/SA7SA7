package edu.ntg.sa7sa7.SecurityModule.service.impl;

import edu.ntg.sa7sa7.SecurityModule.dto.request.TaskCreateRequest;
import edu.ntg.sa7sa7.SecurityModule.dto.response.TaskResponse;
import edu.ntg.sa7sa7.SecurityModule.entity.User;

public interface TaskService {

    TaskResponse createTask(TaskCreateRequest request, User user);

}
