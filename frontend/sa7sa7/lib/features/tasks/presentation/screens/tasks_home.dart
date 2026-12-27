import 'package:material_ui/material_ui.dart';

import '../../../../core/network/api_client.dart';
import '../../../lookups/presentation/providers/lookup_provider.dart';
import '../../data/task_service.dart';
import '../providers/task_list_provider.dart';
import 'task_list_screen.dart';

/// Creates the providers for one signed-in session and disposes them on
/// sign-out, so one account never sees another's cached tasks.
class TasksHome extends StatefulWidget {
  const TasksHome({super.key, required this.apiClient, this.onLogout});

  final ApiClient apiClient;
  final VoidCallback? onLogout;

  @override
  State<TasksHome> createState() => _TasksHomeState();
}

class _TasksHomeState extends State<TasksHome> {
  late final TaskListProvider _tasks = TaskListProvider(
    service: TaskService(apiClient: widget.apiClient),
  );
  late final LookupProvider _lookups =
      LookupProvider(apiClient: widget.apiClient);

  @override
  void dispose() {
    _tasks.dispose();
    _lookups.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TaskListScreen(
      tasks: _tasks,
      lookups: _lookups,
      onLogout: widget.onLogout,
    );
  }
}
