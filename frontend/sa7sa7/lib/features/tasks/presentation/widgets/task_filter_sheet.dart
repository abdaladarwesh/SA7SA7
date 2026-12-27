import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/theme.dart';
import '../../../lookups/presentation/providers/lookup_provider.dart';
import '../../data/models/task_query.dart';
import 'task_card.dart';

/// Bottom sheet for filters and sorting. Pops with the query to apply, or
/// `null` when dismissed.
class TaskFilterSheet extends StatefulWidget {
  const TaskFilterSheet({
    super.key,
    required this.initial,
    required this.lookups,
  });

  final TaskQuery initial;
  final LookupProvider lookups;

  static Future<TaskQuery?> show(
    BuildContext context, {
    required TaskQuery initial,
    required LookupProvider lookups,
  }) {
    return showModalBottomSheet<TaskQuery>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.bgSurface,
      builder: (_) => TaskFilterSheet(initial: initial, lookups: lookups),
    );
  }

  @override
  State<TaskFilterSheet> createState() => _TaskFilterSheetState();
}

class _TaskFilterSheetState extends State<TaskFilterSheet> {
  static const Map<String, String> _sorts = {
    TaskQuery.defaultSort: 'Due soonest',
    'created_at,desc': 'Newest',
    'created_at,asc': 'Oldest',
    'due_date,desc': 'Due latest',
  };

  late String _sort = widget.initial.sort;
  late String? _statusId = widget.initial.statusId;
  late String? _priorityId = widget.initial.priorityId;
  late String? _typeId = widget.initial.typeId;
  late String? _sourceId = widget.initial.sourceId;
  late DateTime? _dueBefore = widget.initial.dueBefore;
  late bool _includeDeleted = widget.initial.includeDeleted;

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueBefore ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) setState(() => _dueBefore = picked);
  }

  Widget _title(String text) => Padding(
        padding: const EdgeInsets.only(
          top: AppSpacing.lg,
          bottom: AppSpacing.sm,
        ),
        child: Text(text, style: AppTypography.labelLarge),
      );

  List<Widget> _lookupSection(
    String title,
    LookupKind kind,
    String? selected,
    ValueChanged<String?> onChanged,
  ) {
    final items = widget.lookups.itemsOf(kind);
    if (items.isEmpty) return const [];
    return [
      _title(title),
      Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: [
          for (final item in items)
            ChoiceChip(
              label: Text(item.name),
              selected: selected == item.id,
              onSelected: (on) => setState(() => onChanged(on ? item.id : null)),
            ),
        ],
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    // Rebuilds if lookups arrive while the sheet is open.
    return ListenableBuilder(
      listenable: widget.lookups,
      builder: (context, _) => SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Filter & sort', style: AppTypography.headingH3),
            _title('Sort by'),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final entry in _sorts.entries)
                  ChoiceChip(
                    label: Text(entry.value),
                    selected: _sort == entry.key,
                    onSelected: (_) => setState(() => _sort = entry.key),
                  ),
              ],
            ),
            ..._lookupSection(
                'Status', LookupKind.status, _statusId, (v) => _statusId = v),
            ..._lookupSection('Priority', LookupKind.priority, _priorityId,
                (v) => _priorityId = v),
            ..._lookupSection(
                'Type', LookupKind.type, _typeId, (v) => _typeId = v),
            ..._lookupSection(
                'Source', LookupKind.source, _sourceId, (v) => _sourceId = v),
            _title('Due on or before'),
            InputChip(
              label: Text(
                _dueBefore == null
                    ? 'Any date'
                    : TaskCard.formatDue(_dueBefore!),
              ),
              onPressed: _pickDate,
              onDeleted: _dueBefore == null
                  ? null
                  : () => setState(() => _dueBefore = null),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Show deleted tasks'),
              value: _includeDeleted,
              onChanged: (v) => setState(() => _includeDeleted = v),
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context, const TaskQuery()),
                    child: const Text('Reset'),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.pop(
                      context,
                      TaskQuery(
                        sort: _sort,
                        statusId: _statusId,
                        priorityId: _priorityId,
                        typeId: _typeId,
                        sourceId: _sourceId,
                        dueBefore: _dueBefore,
                        includeDeleted: _includeDeleted,
                      ),
                    ),
                    child: const Text('Apply'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
