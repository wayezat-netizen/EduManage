import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_tokens.dart';
import '../controllers/academic_year_providers.dart';
import '../../domain/entities/academic_year.dart';
import '../widgets/pretty_card.dart';

class AcademicYearsPage extends ConsumerStatefulWidget {
  const AcademicYearsPage({super.key});

  @override
  ConsumerState<AcademicYearsPage> createState() => _AcademicYearsPageState();
}

class _AcademicYearsPageState extends ConsumerState<AcademicYearsPage> {
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final yearsAsync = ref.watch(academicYearsProvider);

    return Scaffold(
      backgroundColor: t.bg,
      appBar: AppBar(title: const Text('Academic Years')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: PrettyCard(
          title: 'Academic Years',
          subtitle: 'Manage school years and mark the active one',
          action: FilledButton.icon(
            onPressed: () => _showYearDialog(context),
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Add Year'),
            style: FilledButton.styleFrom(backgroundColor: t.royal),
          ),
          child: yearsAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text('Error: $e', style: TextStyle(color: t.red)),
            ),
            data: (years) {
              if (years.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 40),
                  child: Center(
                    child: Text('No academic years yet.',
                        style: TextStyle(color: t.gray)),
                  ),
                );
              }

              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  headingRowColor: WidgetStatePropertyAll(t.bg2),
                  columns: const [
                    DataColumn(label: Text('Name')),
                    DataColumn(label: Text('Start')),
                    DataColumn(label: Text('End')),
                    DataColumn(label: Text('Status')),
                    DataColumn(label: Text('Actions')),
                  ],
                  rows: years.map((y) {
                    return DataRow(cells: [
                      DataCell(Text(y.name,
                          style: const TextStyle(fontWeight: FontWeight.w700))),
                      DataCell(Text(_fmt(y.startDate))),
                      DataCell(Text(_fmt(y.endDate))),
                      DataCell(_CurrentBadge(isCurrent: y.isCurrent, t: t)),
                      DataCell(Row(
                        children: [
                          if (!y.isCurrent)
                            IconButton(
                              icon: Icon(Icons.check_circle_outline,
                                  size: 18, color: t.royal),
                              tooltip: 'Set as Current',
                              onPressed: () => _setCurrent(context, y),
                            ),
                          IconButton(
                            icon: const Icon(Icons.edit, size: 18),
                            tooltip: 'Edit',
                            onPressed: () => _showYearDialog(context, existing: y),
                          ),
                          IconButton(
                            icon: Icon(Icons.delete, size: 18, color: t.red),
                            tooltip: 'Delete',
                            onPressed: () => _confirmDelete(context, y),
                          ),
                        ],
                      )),
                    ]);
                  }).toList(),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  String _fmt(DateTime? d) => d == null ? '-' : DateFormat('dd MMM yyyy').format(d);

  void _showYearDialog(BuildContext context, {AcademicYear? existing}) {
    showDialog(
      context: context,
      builder: (_) => _YearFormDialog(existing: existing),
    ).then((_) => ref.invalidate(academicYearsProvider));
  }

  Future<void> _setCurrent(BuildContext context, AcademicYear y) async {
    try {
      await ref.read(academicYearRepositoryProvider).setCurrent(y.id);
      ref.invalidate(academicYearsProvider);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Failed: $e')));
      }
    }
  }

  Future<void> _confirmDelete(BuildContext context, AcademicYear y) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Academic Year'),
        content: Text('Remove "${y.name}"? This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await ref.read(academicYearRepositoryProvider).deleteAcademicYear(y.id);
      ref.invalidate(academicYearsProvider);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Failed: $e')));
      }
    }
  }
}

class _CurrentBadge extends StatelessWidget {
  const _CurrentBadge({required this.isCurrent, required this.t});
  final bool isCurrent;
  final AppTokens t;

  @override
  Widget build(BuildContext context) {
    if (!isCurrent) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: t.royal.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: t.royal, width: 1),
      ),
      child: Text(
        'Current',
        style: TextStyle(
          color: t.royal,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
    );
  }
}

class _YearFormDialog extends ConsumerStatefulWidget {
  const _YearFormDialog({this.existing});
  final AcademicYear? existing;

  @override
  ConsumerState<_YearFormDialog> createState() => _YearFormDialogState();
}

class _YearFormDialogState extends ConsumerState<_YearFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _nameController = TextEditingController(text: widget.existing?.name ?? '');
  DateTime? _startDate;
  DateTime? _endDate;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _startDate = widget.existing?.startDate;
    _endDate = widget.existing?.endDate;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.existing != null;

    return AlertDialog(
      title: Text(isEditing ? 'Edit Academic Year' : 'Add Academic Year'),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Name *',
                  hintText: 'e.g. 2026-2027',
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _DatePickerField(
                      label: 'Start Date',
                      value: _startDate,
                      onPick: (d) => setState(() => _startDate = d),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _DatePickerField(
                      label: 'End Date',
                      value: _endDate,
                      onPick: (d) => setState(() => _endDate = d),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: Text(isEditing ? 'Update' : 'Add'),
        ),
      ],
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);
    final repo = ref.read(academicYearRepositoryProvider);

    try {
      if (widget.existing != null) {
        await repo.updateAcademicYear(
          id: widget.existing!.id,
          name: _nameController.text.trim(),
          startDate: _startDate,
          endDate: _endDate,
        );
      } else {
        await repo.addAcademicYear(
          name: _nameController.text.trim(),
          startDate: _startDate,
          endDate: _endDate,
        );
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      setState(() => _saving = false);
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Failed: $e')));
      }
    }
  }
}

class _DatePickerField extends StatelessWidget {
  const _DatePickerField({
    required this.label,
    required this.value,
    required this.onPick,
  });

  final String label;
  final DateTime? value;
  final ValueChanged<DateTime?> onPick;

  @override
  Widget build(BuildContext context) {
    final text = value == null ? 'Select' : DateFormat('dd MMM yyyy').format(value!);
    return InkWell(
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: value ?? DateTime.now(),
          firstDate: DateTime(2015),
          lastDate: DateTime(2040),
        );
        if (picked != null) onPick(picked);
      },
      child: InputDecorator(
        decoration: InputDecoration(labelText: label),
        child: Text(text),
      ),
    );
  }
}
