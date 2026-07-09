/// Challan screen — lists all fee challans with status, and the two write
/// actions: mark a challan paid, and bulk-generate challans for a class.
/// Renders loading / empty / error states (screen DoD).
///
/// TODO(team): migrate the inline [DataTable] to the shared `AppDataTable`
/// (sortable/paginated/exportable) once that design-system widget lands.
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
}

class _ChallanTable extends ConsumerWidget {
  const _ChallanTable({required this.challans});

  final List<FeeChallan> challans;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return AppCard(
      padding: EdgeInsets.zero,
      child: SizedBox(
        width: double.infinity,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            headingTextStyle: TextStyle(
              color: t.gray,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
            dataTextStyle: TextStyle(color: t.text, fontSize: 13),
            columns: const [
              DataColumn(label: Text('CHALLAN NO')),
              DataColumn(label: Text('STUDENT')),
              DataColumn(label: Text('CLASS')),
              DataColumn(label: Text('TITLE')),
              DataColumn(label: Text('INSTALLMENT')),
              DataColumn(label: Text('AMOUNT')),
              DataColumn(label: Text('DUE DATE')),
              DataColumn(label: Text('STATUS')),
              DataColumn(label: Text('')),
            ],
            rows: [
              for (final c in challans)
                DataRow(
                  cells: [
                    DataCell(Text(c.challanNo ?? c.id)),
                    DataCell(Text(c.studentName)),
                    DataCell(Text(c.className)),
                    DataCell(Text(c.title)),
                    DataCell(
                      Text(
                        c.installmentNumber == null
                            ? '—'
                            : '#${c.installmentNumber}',
                      ),
                    ),
                    DataCell(Text(formatPkr(c.amount))),
                    DataCell(Text(formatDate(c.dueDate))),
                    DataCell(
                      StatusBadge.forStatus(
                        c.isOverdue ? 'overdue' : c.status,
                      ),
                    ),
                    DataCell(
                      c.status == 'paid'
                          ? const SizedBox.shrink()
                          : TextButton(
                              onPressed: () => ref
                                  .read(challanControllerProvider.notifier)
                                  .markPaid(c.id),
                              child: const Text('Mark paid'),
                            ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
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
