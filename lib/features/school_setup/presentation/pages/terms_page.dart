import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_tokens.dart';
import '../controllers/term_providers.dart';
import '../controllers/academic_year_providers.dart';
import '../../domain/entities/term.dart';
import '../widgets/pretty_card.dart';

class TermsPage extends ConsumerStatefulWidget {
  const TermsPage({super.key});

  @override
  ConsumerState<TermsPage> createState() => _TermsPageState();
}

class _TermsPageState extends ConsumerState<TermsPage> {
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final termsAsync = ref.watch(termsProvider);

    return Scaffold(
      backgroundColor: t.bg,
      appBar: AppBar(title: const Text('Terms')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: PrettyCard(
          title: 'Terms',
          subtitle: 'Manage terms within each academic year',
          action: FilledButton.icon(
            onPressed: () => _showTermDialog(context),
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Add Term'),
            style: FilledButton.styleFrom(backgroundColor: t.royal),
          ),
          child: termsAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text('Error: $e', style: TextStyle(color: t.red)),
            ),
            data: (terms) {
              if (terms.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 40),
                  child: Center(
                    child: Text('No terms yet.', style: TextStyle(color: t.gray)),
                  ),
                );
              }

              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  headingRowColor: WidgetStatePropertyAll(t.bg2),
                  columns: const [
                    DataColumn(label: Text('Name')),
                    DataColumn(label: Text('Academic Year')),
                    DataColumn(label: Text('Start')),
                    DataColumn(label: Text('End')),
                    DataColumn(label: Text('Actions')),
                  ],
                  rows: terms.map((term) {
                    return DataRow(cells: [
                      DataCell(Text(term.name,
                          style: const TextStyle(fontWeight: FontWeight.w700))),
                      DataCell(Text(term.academicYearName ?? '-')),
                      DataCell(Text(_fmt(term.startDate))),
                      DataCell(Text(_fmt(term.endDate))),
                      DataCell(Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit, size: 18),
                            tooltip: 'Edit',
                            onPressed: () => _showTermDialog(context, existing: term),
                          ),
                          IconButton(
                            icon: Icon(Icons.delete, size: 18, color: t.red),
                            tooltip: 'Delete',
                            onPressed: () => _confirmDelete(context, term),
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

  void _showTermDialog(BuildContext context, {Term? existing}) {
    showDialog(
      context: context,
      builder: (_) => _TermFormDialog(existing: existing),
    ).then((_) => ref.invalidate(termsProvider));
  }

  Future<void> _confirmDelete(BuildContext context, Term term) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Term'),
        content: Text('Remove "${term.name}"? This cannot be undone.'),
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
      await ref.read(termRepositoryProvider).deleteTerm(term.id);
      ref.invalidate(termsProvider);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Failed: $e')));
      }
    }
  }
}

class _TermFormDialog extends ConsumerStatefulWidget {
  const _TermFormDialog({this.existing});
  final Term? existing;

  @override
  ConsumerState<_TermFormDialog> createState() => _TermFormDialogState();
}

class _TermFormDialogState extends ConsumerState<_TermFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _nameController = TextEditingController(text: widget.existing?.name ?? '');
  DateTime? _startDate;
  DateTime? _endDate;
  String? _selectedAcademicYearId;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _startDate = widget.existing?.startDate;
    _endDate = widget.existing?.endDate;
    _selectedAcademicYearId = widget.existing?.academicYearId;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.existing != null;
    final yearsAsync = ref.watch(academicYearsProvider);

    return AlertDialog(
      title: Text(isEditing ? 'Edit Term' : 'Add Term'),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Term Name *',
                    hintText: 'e.g. Term 1',
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 12),
                yearsAsync.when(
                  loading: () => const LinearProgressIndicator(),
                  error: (_, _) => const Text('Could not load academic years'),
                  data: (years) => DropdownButtonFormField<String>(
                    initialValue: _selectedAcademicYearId,
                    decoration: const InputDecoration(labelText: 'Academic Year *'),
                    items: years
                        .map((y) => DropdownMenuItem(value: y.id, child: Text(y.name)))
                        .toList(),
                    onChanged: (v) => setState(() => _selectedAcademicYearId = v),
                    validator: (v) => v == null ? 'Required' : null,
                  ),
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
    final repo = ref.read(termRepositoryProvider);

    try {
      if (widget.existing != null) {
        await repo.updateTerm(
          id: widget.existing!.id,
          name: _nameController.text.trim(),
          academicYearId: _selectedAcademicYearId!,
          startDate: _startDate,
          endDate: _endDate,
        );
      } else {
        await repo.addTerm(
          name: _nameController.text.trim(),
          academicYearId: _selectedAcademicYearId!,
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
