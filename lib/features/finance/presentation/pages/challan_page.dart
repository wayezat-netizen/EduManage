/// Challan screen — lists all fee challans with status, and the two write
/// actions: mark a challan paid, and bulk-generate challans for a class.
/// Renders loading / empty / error states (screen DoD).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/fee_challan.dart';
import '../controllers/challan_controller.dart';
import '../finance_format.dart';

class ChallanPage extends ConsumerWidget {
  const ChallanPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final challans = ref.watch(challanControllerProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Fee Challans',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: t.text,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Issue, track, and settle student fee challans.',
                      style: TextStyle(color: t.gray),
                    ),
                  ],
                ),
              ),
              OutlinedButton.icon(
                onPressed: () => _openPrintClassDialog(context, ref),
                icon: const Icon(Icons.print_outlined),
                label: const Text('Print Challan For Class'),
              ),
              const SizedBox(width: 12),
              FilledButton.icon(
                onPressed: () => _openGenerateDialog(context, ref),
                icon: const Icon(Icons.add_rounded),
                label: const Text('Generate Challans'),
              ),
            ],
          ),
          const SizedBox(height: 24),
          challans.when(
            loading: () => const Padding(
              padding: EdgeInsets.only(top: 64),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (error, _) => EmptyState(
              icon: Icons.error_outline_rounded,
              title: 'Could not load challans',
              message: error is Failure ? error.message : error.toString(),
              action: FilledButton(
                onPressed: () => ref.invalidate(challanControllerProvider),
                child: const Text('Retry'),
              ),
            ),
            data: (list) => list.isEmpty
                ? const EmptyState(
                    icon: Icons.receipt_long_rounded,
                    title: 'No challans yet',
                    message: 'Generate challans for a class to get started.',
                  )
                : _ChallanTable(challans: list),
          ),
        ],
      ),
    );
  }

  Future<void> _openGenerateDialog(BuildContext context, WidgetRef ref) async {
    await showDialog<void>(
      context: context,
      builder: (_) => const _GenerateChallanDialog(),
    );
  }

  Future<void> _openPrintClassDialog(BuildContext context, WidgetRef ref) async {
    await showDialog<void>(
      context: context,
      builder: (_) => const _PrintClassDialog(),
    );
  }
}

class _ChallanTable extends ConsumerWidget {
  const _ChallanTable({required this.challans});

  final List<FeeChallan> challans;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AppDataTable<FeeChallan>(
      rows: challans,
      initialSortColumn: 6, // due date
      columns: [
        AppColumn(
          label: 'Challan No',
          cell: (c) => Text(c.challanNo ?? c.id),
          sortBy: (c) => c.challanNo ?? c.id,
        ),
        AppColumn(
          label: 'Student',
          cell: (c) => Text(c.studentName),
          sortBy: (c) => c.studentName,
        ),
        AppColumn(
          label: 'Class',
          cell: (c) => Text(c.className),
          sortBy: (c) => c.className,
        ),
        AppColumn(label: 'Title', cell: (c) => Text(c.title)),
        AppColumn(
          label: 'Installment',
          cell: (c) => Text(
            c.installmentNumber == null ? '—' : '#${c.installmentNumber}',
          ),
        ),
        AppColumn(
          label: 'Amount',
          numeric: true,
          cell: (c) => Text(formatPkr(c.amount)),
          sortBy: (c) => c.amount,
        ),
        AppColumn(
          label: 'Due Date',
          cell: (c) => Text(formatDate(c.dueDate)),
          sortBy: (c) => c.dueDate,
        ),
        AppColumn(
          label: 'Status',
          cell: (c) => StatusBadge.forStatus(c.isOverdue ? 'overdue' : c.status),
        ),
        AppColumn(
          label: '',
          cell: (c) => Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (c.status != 'paid')
                TextButton(
                  onPressed: () => ref
                      .read(challanControllerProvider.notifier)
                      .markPaid(c.id),
                  child: const Text('Pay'),
                ),
              IconButton(
                tooltip: 'Edit',
                icon: const Icon(Icons.edit_outlined, size: 18),
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => _EditChallanDialog(challan: c),
                ),
              ),
              IconButton(
                tooltip: 'Print',
                icon: const Icon(Icons.print_outlined, size: 18),
                onPressed: () => showChallanPrintPreview(context, [c]),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Minimal bulk-generation form. TODO(team): rebuild on the schema-driven
/// `AppFormBuilder` once it exists; for now a hand-rolled dialog is acceptable
/// (Phase 1).
class _GenerateChallanDialog extends ConsumerStatefulWidget {
  const _GenerateChallanDialog();

  @override
  ConsumerState<_GenerateChallanDialog> createState() =>
      _GenerateChallanDialogState();
}

class _GenerateChallanDialogState
    extends ConsumerState<_GenerateChallanDialog> {
  final _formKey = GlobalKey<FormState>();
  final _classController = TextEditingController();
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  DateTime _dueDate = DateTime.now().add(const Duration(days: 14));
  var _submitting = false;

  @override
  void dispose() {
    _classController.dispose();
    _titleController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);
    await ref.read(challanControllerProvider.notifier).generateForClass(
          className: _classController.text.trim(),
          title: _titleController.text.trim(),
          amount: double.parse(_amountController.text.trim()),
          dueDate: _dueDate,
        );
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Generate Challans'),
      content: Form(
        key: _formKey,
        child: SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _classController,
                decoration: const InputDecoration(
                  labelText: 'Class',
                  hintText: 'e.g. Grade 6 - A',
                ),
                validator: _required,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Title',
                  hintText: 'e.g. Tuition Fee — August',
                ),
                validator: _required,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _amountController,
                decoration: const InputDecoration(
                  labelText: 'Amount (Rs)',
                  prefixText: 'Rs ',
                ),
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                validator: (v) {
                  final n = double.tryParse((v ?? '').trim());
                  if (n == null || n <= 0) return 'Enter a valid amount';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              _DueDateField(
                value: _dueDate,
                onChanged: (d) => setState(() => _dueDate = d),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _submitting ? null : _submit,
          child: _submitting
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Generate'),
        ),
      ],
    );
  }

  static String? _required(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Required' : null;
}

class _DueDateField extends StatelessWidget {
  const _DueDateField({required this.value, required this.onChanged});

  final DateTime value;
  final ValueChanged<DateTime> onChanged;

  @override
  Widget build(BuildContext context) {
    return InputDecorator(
      decoration: const InputDecoration(labelText: 'Due date'),
      child: Row(
        children: [
          Expanded(child: Text(formatDate(value))),
          TextButton(
            onPressed: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: value,
                firstDate: DateTime.now().subtract(const Duration(days: 1)),
                lastDate: DateTime.now().add(const Duration(days: 365)),
              );
              if (picked != null) onChanged(picked);
            },
            child: const Text('Change'),
          ),
        ],
      ),
    );
  }
}

// ── Edit a single challan (audit §B.4 per-row "Edit" action) ─────────────────

class _EditChallanDialog extends ConsumerStatefulWidget {
  const _EditChallanDialog({required this.challan});

  final FeeChallan challan;

  @override
  ConsumerState<_EditChallanDialog> createState() => _EditChallanDialogState();
}

class _EditChallanDialogState extends ConsumerState<_EditChallanDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _amountController;
  late DateTime _dueDate;
  var _submitting = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.challan.title);
    _amountController = TextEditingController(
      text: widget.challan.amount.toStringAsFixed(0),
    );
    _dueDate = widget.challan.dueDate;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);
    await ref.read(challanControllerProvider.notifier).editChallan(
          widget.challan.copyWith(
            title: _titleController.text.trim(),
            amount: double.parse(_amountController.text.trim()),
            dueDate: _dueDate,
          ),
        );
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Edit Challan ${widget.challan.challanNo ?? widget.challan.id}'),
      content: Form(
        key: _formKey,
        child: SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(labelText: 'Title'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _amountController,
                decoration: const InputDecoration(
                  labelText: 'Amount (Rs)',
                  prefixText: 'Rs ',
                ),
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                validator: (v) {
                  final n = double.tryParse((v ?? '').trim());
                  if (n == null || n <= 0) return 'Enter a valid amount';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              _DueDateField(
                value: _dueDate,
                onChanged: (d) => setState(() => _dueDate = d),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _submitting ? null : _submit,
          child: _submitting
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Save'),
        ),
      ],
    );
  }
}

// ── Print preview ────────────────────────────────────────────────────────────

/// Opens an in-app printable preview of one or more challans. Real OS print /
/// PDF export is deferred to Phase 2 (the `generate-challans` Edge Function +
/// `pdf` package); this is the functional 3-copy layout the audit describes.
Future<void> showChallanPrintPreview(
  BuildContext context,
  List<FeeChallan> challans,
) =>
    showDialog<void>(
      context: context,
      builder: (_) => _ChallanPrintPreviewDialog(challans: challans),
    );

class _ChallanPrintPreviewDialog extends StatelessWidget {
  const _ChallanPrintPreviewDialog({required this.challans});

  final List<FeeChallan> challans;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return AlertDialog(
      title: Text(
        challans.length == 1
            ? 'Challan Preview'
            : 'Class Challans (${challans.length})',
      ),
      content: SizedBox(
        width: 460,
        height: 520,
        child: challans.isEmpty
            ? const Center(child: Text('No challans to print.'))
            : ListView.separated(
                itemCount: challans.length,
                separatorBuilder: (_, _) => const SizedBox(height: 16),
                itemBuilder: (_, i) => _ChallanSlip(challan: challans[i], t: t),
              ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
        FilledButton.icon(
          // Web/desktop print pipeline is Phase 2; acknowledge the intent here.
          onPressed: () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'Printing runs server-side in Phase 2 — preview only for now.',
                ),
              ),
            );
          },
          icon: const Icon(Icons.print_rounded),
          label: const Text('Print'),
        ),
      ],
    );
  }
}

/// A single 3-copy printable challan slip (School / Bank / Student copies).
class _ChallanSlip extends StatelessWidget {
  const _ChallanSlip({required this.challan, required this.t});

  final FeeChallan challan;
  final AppTokens t;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: t.border),
        borderRadius: BorderRadius.circular(8),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Fee Challan  ·  ${challan.challanNo ?? challan.id}',
            style: TextStyle(fontWeight: FontWeight.w700, color: t.text),
          ),
          const Divider(height: 20),
          _row('Student', challan.studentName),
          _row('Class', challan.className),
          _row('Title', challan.title),
          if (challan.installmentNumber != null)
            _row('Installment', '#${challan.installmentNumber}'),
          _row('Amount', formatPkr(challan.amount)),
          _row('Due Date', formatDate(challan.dueDate)),
          _row('Status', challan.isOverdue ? 'OVERDUE' : challan.status.toUpperCase()),
          const SizedBox(height: 8),
          Text(
            'School Copy · Bank Copy · Student Copy',
            style: TextStyle(fontSize: 11, color: t.gray),
          ),
        ],
      ),
    );
  }

  Widget _row(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: [
            SizedBox(
              width: 110,
              child: Text(label, style: TextStyle(color: t.gray)),
            ),
            Expanded(
              child: Text(value, style: TextStyle(color: t.text)),
            ),
          ],
        ),
      );
}

// ── Bulk "Print Challan For Class" ───────────────────────────────────────────

class _PrintClassDialog extends ConsumerStatefulWidget {
  const _PrintClassDialog();

  @override
  ConsumerState<_PrintClassDialog> createState() => _PrintClassDialogState();
}

class _PrintClassDialogState extends ConsumerState<_PrintClassDialog> {
  String? _className;

  @override
  Widget build(BuildContext context) {
    final challans = ref.watch(challanControllerProvider).valueOrNull ?? [];
    final classes = {for (final c in challans) c.className}.toList()..sort();
    return AlertDialog(
      title: const Text('Print Challan For Class'),
      content: SizedBox(
        width: 360,
        child: DropdownButtonFormField<String>(
          initialValue: _className,
          decoration: const InputDecoration(labelText: 'Class', isDense: true),
          items: [
            for (final c in classes)
              DropdownMenuItem(value: c, child: Text(c)),
          ],
          onChanged: (v) => setState(() => _className = v),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _className == null
              ? null
              : () {
                  final forClass = challans
                      .where((c) => c.className == _className)
                      .toList();
                  Navigator.of(context).pop();
                  showChallanPrintPreview(context, forClass);
                },
          child: const Text('Preview'),
        ),
      ],
    );
  }
}
