import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/theme.dart';
import '../../../lookups/data/models/lookup_item.dart';
import '../../../lookups/presentation/providers/lookup_provider.dart';
import '../../data/models/create_task_request.dart';
import '../providers/task_list_provider.dart';

/// Modal bottom sheet allowing users to create and sync 1–50 tasks at once
/// via `POST /api/v1/tasks/batch`.
class BatchAddTasksSheet extends StatefulWidget {
  const BatchAddTasksSheet({
    super.key,
    required this.tasks,
    required this.lookups,
    this.completedStatusId,
    this.initialCount = 2,
  });

  final TaskListProvider tasks;
  final LookupProvider lookups;
  final String? completedStatusId;
  final int initialCount;

  static Future<int?> show(
    BuildContext context, {
    required TaskListProvider tasks,
    required LookupProvider lookups,
    String? completedStatusId,
    int initialCount = 2,
  }) {
    return showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.bgSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.md)),
        side: BorderSide(color: AppColors.purple500),
      ),
      builder: (_) => BatchAddTasksSheet(
        tasks: tasks,
        lookups: lookups,
        completedStatusId: completedStatusId,
        initialCount: initialCount,
      ),
    );
  }

  @override
  State<BatchAddTasksSheet> createState() => _BatchAddTasksSheetState();
}

class _DraftRow {
  _DraftRow({
    this.priorityId,
    this.typeId,
    this.statusId,
    this.sourceId,
  });

  final TextEditingController title = TextEditingController();
  final TextEditingController notes = TextEditingController();
  String? priorityId;
  String? typeId;
  String? statusId;
  String? sourceId;

  void dispose() {
    title.dispose();
    notes.dispose();
  }
}

class _BatchAddTasksSheetState extends State<BatchAddTasksSheet> {
  static const int _maxTasks = 50;

  late final List<_DraftRow> _rows;
  String? _error;

  @override
  void initState() {
    super.initState();
    _rows = List.generate(
      widget.initialCount.clamp(1, _maxTasks),
      (_) => _newRow(),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.lookups.load();
    });
  }

  @override
  void dispose() {
    for (final row in _rows) {
      row.dispose();
    }
    super.dispose();
  }

  String? _defaultId(LookupKind kind) {
    final items = widget.lookups.itemsOf(kind);
    return items.isEmpty ? null : items.first.id;
  }

  _DraftRow _newRow() => _DraftRow(
        priorityId: _defaultId(LookupKind.priority),
        typeId: _defaultId(LookupKind.type),
        statusId: _defaultId(LookupKind.status),
        sourceId: _defaultId(LookupKind.source),
      );

  void _addRow() {
    if (_rows.length >= _maxTasks) return;
    setState(() {
      _rows.add(_newRow());
      _error = null;
    });
  }

  void _removeRow(int index) {
    if (_rows.length <= 1) return;
    setState(() {
      final removed = _rows.removeAt(index);
      removed.dispose();
      _error = null;
    });
  }

  Future<void> _submit() async {
    final requests = <CreateTaskRequest>[];

    for (var i = 0; i < _rows.length; i++) {
      final row = _rows[i];
      final title = row.title.text.trim();
      final priorityId = int.tryParse(
        row.priorityId ?? _defaultId(LookupKind.priority) ?? '',
      );
      final typeId = int.tryParse(
        row.typeId ?? _defaultId(LookupKind.type) ?? '',
      );
      final statusId = int.tryParse(
        row.statusId ?? _defaultId(LookupKind.status) ?? '',
      );
      final sourceId = int.tryParse(
        row.sourceId ?? _defaultId(LookupKind.source) ?? '',
      );

      if (title.isEmpty) {
        setState(() => _error = 'Task #${i + 1}: title is required.');
        return;
      }
      if (priorityId == null ||
          typeId == null ||
          statusId == null ||
          sourceId == null) {
        setState(
          () => _error =
              'Task #${i + 1}: lookups are still loading or missing (priority, type, status, source).',
        );
        return;
      }

      final notes = row.notes.text.trim();
      requests.add(
        CreateTaskRequest(
          taskTitle: title,
          notes: notes.isEmpty ? null : notes,
          priorityId: priorityId,
          typeId: typeId,
          statusId: statusId,
          sourceId: sourceId,
        ),
      );
    }

    setState(() => _error = null);
    final error = await widget.tasks.batchCreateTasks(
      requests,
      completedStatusId: widget.completedStatusId,
    );
    if (!mounted) return;

    if (error != null) {
      setState(() => _error = error);
      return;
    }

    Navigator.of(context).pop(requests.length);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return ListenableBuilder(
      listenable: Listenable.merge([widget.tasks, widget.lookups]),
      builder: (context, _) {
        final isSyncing = widget.tasks.isBatchSyncing;

        return SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.lg + bottomInset,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.82,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.playlist_add,
                        color: AppColors.purple900,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          'Add Multiple Tasks (${_rows.length}/$_maxTasks)',
                          style: AppTypography.labelLarge.copyWith(
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Close',
                        onPressed:
                            isSyncing ? null : () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close, size: 20),
                      ),
                    ],
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      decoration: BoxDecoration(
                        color: AppColors.statusError.withValues(alpha: 0.12),
                        borderRadius: AppRadius.borderXs,
                        border: Border.all(color: AppColors.statusError),
                      ),
                      child: Text(
                        _error!,
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColors.statusError,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      addAutomaticKeepAlives: false,
                      itemCount: _rows.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppSpacing.md),
                      itemBuilder: (context, index) => RepaintBoundary(
                        child: _buildRowCard(index),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      OutlinedButton.icon(
                        onPressed:
                            isSyncing || _rows.length >= _maxTasks
                                ? null
                                : _addRow,
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('Add Row'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.purple900,
                          side: const BorderSide(color: AppColors.purple500),
                          shape: const RoundedRectangleBorder(
                            borderRadius: AppRadius.borderSm,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: FilledButton(
                          onPressed: isSyncing ? null : _submit,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.purple900,
                            shape: const RoundedRectangleBorder(
                              borderRadius: AppRadius.borderSm,
                            ),
                            padding: const EdgeInsets.symmetric(
                              vertical: AppSpacing.md,
                            ),
                          ),
                          child: isSyncing
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.textOnAction,
                                  ),
                                )
                              : Text(
                                  'Sync ${_rows.length} ${_rows.length == 1 ? 'Task' : 'Tasks'}',
                                ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildRowCard(int index) {
    final row = _rows[index];
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.cream100,
        borderRadius: AppRadius.borderSm,
        border: Border.all(color: AppColors.purple300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                'Task #${index + 1}',
                style: AppTypography.labelSmall.copyWith(
                  color: AppColors.purple700,
                ),
              ),
              const Spacer(),
              if (_rows.length > 1)
                IconButton(
                  tooltip: 'Remove row',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _removeRow(index),
                  icon: const Icon(
                    Icons.delete_outline,
                    size: 18,
                    color: AppColors.neutral700,
                  ),
                ),
            ],
          ),
          TextField(
            controller: row.title,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Title *',
              isDense: true,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          TextField(
            controller: row.notes,
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(
              labelText: 'Notes (optional)',
              isDense: true,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: _dropdown(
                  label: 'Priority',
                  items: widget.lookups.itemsOf(LookupKind.priority),
                  value: row.priorityId ?? _defaultId(LookupKind.priority),
                  onChanged: (v) => setState(() => row.priorityId = v),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _dropdown(
                  label: 'Type',
                  items: widget.lookups.itemsOf(LookupKind.type),
                  value: row.typeId ?? _defaultId(LookupKind.type),
                  onChanged: (v) => setState(() => row.typeId = v),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: _dropdown(
                  label: 'Status',
                  items: widget.lookups.itemsOf(LookupKind.status),
                  value: row.statusId ?? _defaultId(LookupKind.status),
                  onChanged: (v) => setState(() => row.statusId = v),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _dropdown(
                  label: 'Source',
                  items: widget.lookups.itemsOf(LookupKind.source),
                  value: row.sourceId ?? _defaultId(LookupKind.source),
                  onChanged: (v) => setState(() => row.sourceId = v),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _dropdown({
    required String label,
    required List<LookupItem> items,
    required String? value,
    required ValueChanged<String?> onChanged,
  }) {
    final safeValue = items.any((i) => i.id == value) ? value : null;
    return DropdownButtonFormField<String>(
      initialValue: safeValue,
      isExpanded: true,
      isDense: true,
      decoration: InputDecoration(
        labelText: label,
        isDense: true,
      ),
      items: [
        for (final item in items)
          DropdownMenuItem(
            value: item.id,
            child: Text(item.name, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: items.isEmpty ? null : onChanged,
    );
  }
}
