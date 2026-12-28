import 'package:flutter/material.dart';
import '../../../../core/network/api_error.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/error_mapper.dart';
import '../../../lookups/data/models/lookup_item.dart';
import '../../../lookups/presentation/providers/lookup_provider.dart';
import '../../data/models/task_model.dart';
import '../../data/models/task_requests.dart';
import '../../data/task_service.dart';
import '../widgets/version_conflict_dialog.dart';

/// Creates a task, or edits [task]. Pops with the saved [TaskModel].
class TaskFormScreen extends StatefulWidget {
  const TaskFormScreen({
    super.key,
    required this.service,
    required this.lookups,
    this.task,
    this.childIds = const {},
  });

  final TaskService service;
  final LookupProvider lookups;
  final TaskModel? task;

  /// Direct subtasks of [task]; choosing one as parent would make a cycle.
  final Set<String> childIds;

  @override
  State<TaskFormScreen> createState() => _TaskFormScreenState();
}

const Map<String, String> _fieldAliases = {
  'title': 'task_title',
  'tasktitle': 'task_title',
  'description': 'notes',
  'priorityid': 'priority_id',
  'typeid': 'type_id',
  'statusid': 'status_id',
  'sourceid': 'source_id',
  'starttime': 'start_date',
  'startdate': 'start_date',
  'duetime': 'due_at',
  'dueat': 'due_at',
  'parentid': 'parent_id',
  'parent_task_id': 'parent_id',
  'externalref': 'external_ref',
};

const Set<String> _formFields = {
  'task_title',
  'notes',
  'priority_id',
  'type_id',
  'status_id',
  'source_id',
  'start_date',
  'due_at',
  'parent_id',
  'external_ref',
};

class _TaskFormScreenState extends State<TaskFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _notes = TextEditingController();
  final _startDateText = TextEditingController();
  final _startTimeText = TextEditingController();
  final _endDateText = TextEditingController();
  final _endTimeText = TextEditingController();
  final _parentId = TextEditingController();
  final _externalRef = TextEditingController();

  TaskModel? _original;
  final Map<LookupKind, String?> _selected = {};
  final Map<String, String> _serverErrors = {};
  DateTime? _start;
  DateTime? _due;
  String? _generalError;
  bool _saving = false;
  int _revision = 0;

  bool get _isEdit => widget.task != null;

  @override
  void initState() {
    super.initState();
    final task = widget.task;
    if (task != null) {
      _fill(task);
    } else {
      final now = DateTime.now();
      _setStart(DateTime(now.year, now.month, now.day, 10, 0));
      _setDue(DateTime(now.year, now.month, now.day, 12, 0));
    }
    widget.lookups.load().then((_) {
      if (!mounted || _isEdit) return;
      if (_selected[LookupKind.status] == null) {
        setState(() {
          _selected[LookupKind.status] = widget.lookups.openStatusId;
        });
      }
    });
  }

  @override
  void dispose() {
    for (final controller in [
      _title,
      _notes,
      _startDateText,
      _startTimeText,
      _endDateText,
      _endTimeText,
      _parentId,
      _externalRef,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _fill(TaskModel task) {
    _original = task;
    _title.text = task.taskTitle;
    _notes.text = task.notes ?? '';
    _parentId.text = task.parentId ?? '';
    _externalRef.text = task.externalRef ?? '';
    _selected[LookupKind.status] = task.statusId;
    _selected[LookupKind.priority] = task.priorityId;
    _selected[LookupKind.type] = task.typeId;
    _selected[LookupKind.source] = task.sourceId;
    _setStart(task.startDate?.toLocal());
    _setDue(task.dueAt?.toLocal());
  }

  static String _two(int n) => n.toString().padLeft(2, '0');

  static String _formatDate(DateTime value) =>
      '${value.year}-${_two(value.month)}-${_two(value.day)}';

  static String _formatTime(DateTime value) {
    final hour24 = value.hour;
    final period = hour24 >= 12 ? 'PM' : 'AM';
    final hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
    return '${_two(hour12)}:${_two(value.minute)}$period';
  }

  void _setStart(DateTime? value) {
    _start = value;
    _startDateText.text = value == null ? '' : _formatDate(value);
    _startTimeText.text = value == null ? '' : _formatTime(value);
  }

  void _setDue(DateTime? value) {
    _due = value;
    _endDateText.text = value == null ? '' : _formatDate(value);
    _endTimeText.text = value == null ? '' : _formatTime(value);
  }

  Future<DateTime?> _pickDay(DateTime? initial) => showDatePicker(
    context: context,
    initialDate: initial ?? DateTime.now(),
    firstDate: DateTime(2000),
    lastDate: DateTime(2100),
  );

  Future<TimeOfDay?> _pickClock(TimeOfDay initial) => showTimePicker(
    context: context,
    initialTime: initial,
  );

  Future<void> _pickStartDate() async {
    final day = await _pickDay(_start);
    if (day == null || !mounted) return;
    final base = _start ?? const DateTime(2000, 1, 1, 9, 0);
    setState(() {
      _setStart(DateTime(day.year, day.month, day.day, base.hour, base.minute));
    });
    _clearError('start_date');
  }

  Future<void> _pickStartTime() async {
    final current = _start ?? DateTime.now();
    final time = await _pickClock(TimeOfDay.fromDateTime(current));
    if (time == null || !mounted) return;
    setState(() {
      _setStart(
        DateTime(
          current.year,
          current.month,
          current.day,
          time.hour,
          time.minute,
        ),
      );
    });
    _clearError('start_date');
  }

  Future<void> _pickEndDate() async {
    final day = await _pickDay(_due ?? _start);
    if (day == null || !mounted) return;
    final base = _due ?? const DateTime(2000, 1, 1, 17, 0);
    setState(() {
      _setDue(DateTime(day.year, day.month, day.day, base.hour, base.minute));
    });
    _clearError('due_at');
  }

  Future<void> _pickEndTime() async {
    final current = _due ?? _start ?? DateTime.now();
    final time = await _pickClock(TimeOfDay.fromDateTime(current));
    if (time == null || !mounted) return;
    setState(() {
      _setDue(
        DateTime(
          current.year,
          current.month,
          current.day,
          time.hour,
          time.minute,
        ),
      );
    });
    _clearError('due_at');
  }

  void _clearError(String field) {
    if (_serverErrors.remove(field) != null) {
      _formKey.currentState?.validate();
    }
  }

  static String? _textOrNull(TextEditingController controller) {
    final text = controller.text.trim();
    return text.isEmpty ? null : text;
  }

  Future<void> _save() async {
    if (_saving) return;
    _serverErrors.clear();
    setState(() => _generalError = null);
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    try {
      final saved = _isEdit ? await _update() : await _create();
      if (mounted) Navigator.pop(context, saved);
      return;
    } on VersionConflictApiError catch (error) {
      await _resolveConflict(error);
    } on ApiError catch (error) {
      if (mounted) _showError(error);
    } catch (error) {
      debugPrint('Saving task failed: $error');
      _generalError = 'An unexpected error occurred. Please try again.';
    }
    if (mounted) setState(() => _saving = false);
  }

  Future<TaskModel> _create() {
    return widget.service.createTask(
      CreateTaskRequest(
        taskTitle: _title.text.trim(),
        notes: _textOrNull(_notes),
        priorityId: _selected[LookupKind.priority],
        typeId: _selected[LookupKind.type],
        statusId: _selected[LookupKind.status] ?? widget.lookups.openStatusId,
        sourceId: _selected[LookupKind.source],
        startDate: _start,
        dueAt: _due,
        parentId: _textOrNull(_parentId),
        externalRef: _textOrNull(_externalRef),
      ),
    );
  }

  Future<TaskModel> _update() async {
    final old = _original!;
    T? changed<T>(T? next, T? previous) => next == previous ? null : next;
    String? selected(LookupKind kind, String? previous) =>
        changed(_selected[kind], previous);

    final title = changed(_title.text.trim(), old.taskTitle);
    final notes = changed(_notes.text.trim(), old.notes ?? '');
    final priority = selected(LookupKind.priority, old.priorityId);
    final type = selected(LookupKind.type, old.typeId);
    final status = selected(LookupKind.status, old.statusId);
    final source = selected(LookupKind.source, old.sourceId);
    final parent = changed(_textOrNull(_parentId), old.parentId);
    final ref = changed(_textOrNull(_externalRef), old.externalRef);
    final start = changed(_start, old.startDate?.toLocal());
    final due = changed(_due, old.dueAt?.toLocal());

    final nothingChanged = [
      title,
      notes,
      priority,
      type,
      status,
      source,
      parent,
      ref,
      start,
      due,
    ].every((value) => value == null);
    if (nothingChanged) return old;

    return widget.service.updateTask(
      old.taskId,
      UpdateTaskRequest(
        version: old.version,
        taskTitle: title,
        notes: notes,
        priorityId: priority,
        typeId: type,
        statusId: status,
        sourceId: source,
        parentId: parent,
        externalRef: ref,
        startDate: start,
        dueAt: due,
      ),
    );
  }

  Future<void> _resolveConflict(VersionConflictApiError error) async {
    TaskModel? current;
    try {
      final json = error.currentTask;
      if (json != null) current = TaskModel.fromJson(json);
    } catch (e) {
      debugPrint('Unreadable current_task: $e');
    }
    if (!mounted) return;

    final reload = await VersionConflictDialog.show(
      context,
      current: current,
      lookups: widget.lookups,
    );
    if (!reload || !mounted) return;

    TaskModel? latest;
    try {
      latest = await widget.service.getTask(_original!.taskId);
    } catch (e) {
      debugPrint('Reload failed: $e');
      latest = current;
    }
    if (!mounted) return;
    setState(() {
      if (latest == null) {
        _generalError = 'Could not load the latest version. Try again.';
      } else {
        _fill(latest);
        _revision++;
      }
    });
  }

  void _showError(ApiError error) {
    final code = error.error.code.toUpperCase();
    String? general;

    if (code == ErrorCodes.duplicateResource) {
      _serverErrors['external_ref'] = 'This external reference is already used.';
    } else {
      final unknown = <String>[];
      for (final field in error.error.fieldErrors) {
        final raw = field.field.split('.').last;
        final name = _fieldAliases[raw.toLowerCase()] ?? raw;
        if (_formFields.contains(name)) {
          _serverErrors[name] = field.message;
        } else {
          unknown.add('${field.field}:${field.message}');
        }
      }
      final message = error.message.toLowerCase();
      if (_serverErrors.isEmpty &&
          (message.contains('cycle') || message.contains('parent'))) {
        _serverErrors['parent_id'] = error.message;
      } else if (_serverErrors.isEmpty) {
        general = ErrorMapper.toUserMessage(error);
      } else if (unknown.isNotEmpty) {
        general = unknown.join('\n');
      }
    }

    setState(() => _generalError = general);
    _formKey.currentState?.validate();
  }

  String? _validateParent(String? value) {
    final text = value?.trim() ?? '';
    final old = _original;
    if (text.isEmpty) {
      return old?.parentId == null
          ? null
          : 'Removing the parent is not supported.';
    }
    if (int.tryParse(text) == null) return 'Enter a numeric task id.';
    if (text == old?.taskId) return 'A task cannot be its own parent.';
    if (widget.childIds.contains(text)) {
      return 'A subtask of this task cannot be its parent.';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgPage,
      appBar: AppBar(
        backgroundColor: AppColors.bgPage,
        leading: Padding(
          padding: const EdgeInsets.only(left: AppSpacing.sm),
          child: Center(
            child: InkWell(
              onTap: _saving ? null : () => Navigator.maybePop(context),
              borderRadius: AppRadius.borderSm,
              child: Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppColors.neutral300.withValues(alpha: 0.7),
                  borderRadius: AppRadius.borderSm,
                ),
                child: const Icon(
                  Icons.close,
                  size: 18,
                  color: AppColors.bgSurface,
                ),
              ),
            ),
          ),
        ),
        title: const Text('Add New Task'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.lg),
            child: Center(
              child: InkWell(
                onTap: _saving ? null : _save,
                borderRadius: AppRadius.borderSm,
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: _saving
                        ? AppColors.purple900.withValues(alpha: 0.4)
                        : AppColors.purple900,
                    borderRadius: AppRadius.borderSm,
                  ),
                  child: const Icon(
                    Icons.check,
                    size: 18,
                    color: AppColors.cream50,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: widget.lookups,
          builder: (context, _) => SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xl,
              vertical: AppSpacing.md,
            ),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: _fields(),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _sectionLabel(String text) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.xs),
    child: Text(
      text,
      style: AppTypography.labelMedium.copyWith(
        color: AppColors.textPrimary,
        fontWeight: FontWeight.w600,
      ),
    ),
  );

  List<Widget> _fields() {
    const gap = SizedBox(height: AppSpacing.md);
    final priorities = widget.lookups.itemsOf(LookupKind.priority);
    final types = widget.lookups.itemsOf(LookupKind.type);

    return [
      _sectionLabel('Task Title'),
      TextFormField(
        controller: _title,
        maxLength: 255,
        buildCounter:
            (_, {required currentLength, required isFocused, maxLength}) =>
        null,
        style: AppTypography.bodyLarge,
        onChanged: (_) => _clearError('task_title'),
        validator: (value) =>
        _serverErrors['task_title'] ??
            ((value?.trim().isEmpty ?? true) ? 'Title is required.' : null),
      ),
      gap,
      _sectionLabel('Task Description'),
      TextFormField(
        controller: _notes,
        minLines: 4,
        maxLines: 6,
        style: AppTypography.bodyLarge,
        onChanged: (_) => _clearError('notes'),
        validator: (_) => _serverErrors['notes'],
      ),
      gap,
      _sectionLabel('Start Date & Time'),
      _dateTimeRow(
        dateController: _startDateText,
        timeController: _startTimeText,
        onDateTap: _pickStartDate,
        onTimeTap: _pickStartTime,
        dateValidator: (_) =>
        _serverErrors['start_date'] ??
            (_start == null ? 'Start date is required.' : null),
      ),
      gap,
      _sectionLabel('End Date & Time'),
      _dateTimeRow(
        dateController: _endDateText,
        timeController: _endTimeText,
        onDateTap: _pickEndDate,
        onTimeTap: _pickEndTime,
        dateValidator: (_) {
          final server = _serverErrors['due_at'];
          if (server != null) return server;
          if (_due == null) return 'End date is required.';
          if (_start != null && _due!.isBefore(_start!)) {
            return 'End must be after start.';
          }
          return null;
        },
      ),
      gap,
      _sectionLabel('Priority'),
      _prioritySelector(priorities),
      if (_serverErrors['priority_id'] != null ||
          (_selected[LookupKind.priority] == null &&
              _formKey.currentState?.validate() == false))
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.xs),
          child: Text(
            _serverErrors['priority_id'] ?? 'Priority is required.',
            style: AppTypography.bodySmall.copyWith(color: AppColors.statusError),
          ),
        ),
      gap,
      _sectionLabel('Type'),
      _typeDropdown(types),
      if (_isEdit) ...[
        gap,
        _sectionLabel('Parent Task ID'),
        TextFormField(
          controller: _parentId,
          keyboardType: TextInputType.number,
          style: AppTypography.bodyLarge,
          onChanged: (_) => _clearError('parent_id'),
          validator: (value) =>
          _serverErrors['parent_id'] ?? _validateParent(value),
        ),
        gap,
        _sectionLabel('External Reference'),
        TextFormField(
          controller: _externalRef,
          style: AppTypography.bodyLarge,
          onChanged: (_) => _clearError('external_ref'),
          validator: (value) =>
          _serverErrors['external_ref'] ??
              ((value?.trim().isEmpty ?? true) && _original?.externalRef != null
                  ? 'Removing the reference is not supported.'
                  : null),
        ),
      ],
      if (_generalError != null) ...[
        gap,
        Text(
          _generalError!,
          style: AppTypography.bodyMedium.copyWith(color: AppColors.statusError),
        ),
      ],
      const SizedBox(height: AppSpacing.xl),
      Center(
        child: SizedBox(
          width: 200,
          child: ElevatedButton(
            onPressed: _saving ? null : _save,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.purple900,
              foregroundColor: AppColors.cream50,
              shape: RoundedRectangleBorder(
                borderRadius: AppRadius.borderSm,
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xl,
                vertical: AppSpacing.md,
              ),
            ),
            child: Text(
              _saving ? 'Saving...' : (_isEdit ? 'Save' : 'Create Task'),
            ),
          ),
        ),
      ),
      const SizedBox(height: AppSpacing.md),
    ];
  }

  Widget _dateTimeRow({
    required TextEditingController dateController,
    required TextEditingController timeController,
    required VoidCallback onDateTap,
    required VoidCallback onTimeTap,
    required FormFieldValidator<String> dateValidator,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 6,
          child: TextFormField(
            controller: dateController,
            readOnly: true,
            onTap: onDateTap,
            style: AppTypography.bodyMedium.copyWith(
              color: AppColors.neutral700,
            ),
            decoration: InputDecoration(
              prefixIcon: const Icon(
                Icons.calendar_today_outlined,
                size: 18,
                color: AppColors.neutral700,
              ),
              prefixIconConstraints: const BoxConstraints(minWidth: 38),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.sm,
              ),
            ),
            validator: dateValidator,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          flex: 5,
          child: TextFormField(
            controller: timeController,
            readOnly: true,
            onTap: onTimeTap,
            style: AppTypography.bodyMedium.copyWith(
              color: AppColors.neutral700,
            ),
            decoration: InputDecoration(
              prefixIcon: const Icon(
                Icons.access_time,
                size: 18,
                color: AppColors.neutral700,
              ),
              prefixIconConstraints: const BoxConstraints(minWidth: 38),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.sm,
              ),
            ),
          ),
        ),
      ],
    );
  }

  _PriorityStyle _styleForPriority(String name) {
    final lower = name.toLowerCase().trim();
    if (lower.startsWith('low') || lower.startsWith('easy')) {
      return const _PriorityStyle(
        border: AppColors.green500,
        fill: AppColors.green500,
        text: AppColors.greenForest,
      );
    }
    if (lower.startsWith('med')) {
      return const _PriorityStyle(
        border: AppColors.peach400,
        fill: AppColors.peach400,
        text: AppColors.textPrimary,
      );
    }
    if (lower.startsWith('hard') ||
        lower.startsWith('high') ||
        lower.startsWith('urg')) {
      return const _PriorityStyle(
        border: AppColors.statusError,
        fill: AppColors.statusError,
        text: AppColors.statusError,
      );
    }
    return const _PriorityStyle(
      border: AppColors.borderDefault,
      fill: AppColors.bgAccent,
      text: AppColors.textPrimary,
    );
  }

  Widget _prioritySelector(List<LookupItem> items) {
    final selectedId = _selected[LookupKind.priority];
    if (items.isEmpty) {
      return TextButton.icon(
        onPressed: widget.lookups.load,
        icon: const Icon(Icons.refresh, size: 18),
        label: const Text('Load priorities'),
      );
    }

    return Row(
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: _PriorityPill(
              label: items[i].name,
              selected: items[i].id == selectedId,
              style: _styleForPriority(items[i].name),
              onTap: () {
                setState(() => _selected[LookupKind.priority] = items[i].id);
                _clearError('priority_id');
              },
            ),
          ),
        ],
      ],
    );
  }

  Widget _typeDropdown(List<LookupItem> items) {
    final value = _selected[LookupKind.type];
    return DropdownButtonFormField<String>(
      key: ValueKey('type_id-$_revision-${items.length}'),
      value: items.any((item) => item.id == value) ? value : null,
      isExpanded: true,
      icon: const Icon(Icons.keyboard_arrow_down, color: AppColors.neutral700),
      style: AppTypography.bodyLarge.copyWith(color: AppColors.textPrimary),
      items: [
        for (final item in items)
          DropdownMenuItem(value: item.id, child: Text(item.name)),
      ],
      onChanged: (next) {
        setState(() => _selected[LookupKind.type] = next);
        _clearError('type_id');
      },
      validator: (_) =>
      _serverErrors['type_id'] ??
          (_selected[LookupKind.type] == null ? 'Type is required.' : null),
    );
  }
}

class _PriorityStyle {
  const _PriorityStyle({
    required this.border,
    required this.fill,
    required this.text,
  });

  final Color border;
  final Color fill;
  final Color text;
}

class _PriorityPill extends StatelessWidget {
  const _PriorityPill({
    required this.label,
    required this.selected,
    required this.style,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final _PriorityStyle style;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
        onTap: onTap,
        borderRadius: AppRadius.borderFull,
        child: AnimatedContainer(
            duration: