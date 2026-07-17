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

  Future<void> _openPrintClassDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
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
          cell: (c) =>
              StatusBadge.forStatus(c.isOverdue ? 'overdue' : c.status),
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

class _GenerateChallanDialog extends ConsumerWidget {
  const _GenerateChallanDialog();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AppFormDialog(
      title: 'Generate Challans',
      fields: [
        const TextSpec(
          'className',
          'Class',
          required: true,
          hintText: 'e.g. Grade 6 - A',
        ),
        const TextSpec(
          'title',
          'Title',
          required: true,
          hintText: 'e.g. Tuition Fee — August',
        ),
        TextSpec(
          'amount',
          'Amount (Rs)',
          prefixText: 'Rs ',
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          validator: (text) {
            final n = double.tryParse(text);
            return (n == null || n <= 0) ? 'Enter a valid amount' : null;
          },
        ),
        DateSpec(
          'dueDate',
          'Due date',
          firstDate: DateTime.now().subtract(const Duration(days: 1)),
          lastDate: DateTime.now().add(const Duration(days: 365)),
        ),
      ],
      initialValues: {
        'className': '',
        'title': '',
        'amount': '',
        'dueDate': DateTime.now().add(const Duration(days: 14)),
      },
      submitLabel: 'Generate',
      successMessage: 'Challans generated.',
      onSubmit: (values) async {
        await ref
            .read(challanControllerProvider.notifier)
            .generateForClass(
              className: (values['className'] as String).trim(),
              title: (values['title'] as String).trim(),
              amount: double.parse(values['amount'] as String),
              dueDate: values['dueDate'] as DateTime,
            );
      },
    );
  }
}

// ── Edit a single challan (audit §B.4 per-row "Edit" action) ─────────────────

class _EditChallanDialog extends ConsumerWidget {
  const _EditChallanDialog({required this.challan});

  final FeeChallan challan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AppFormDialog(
      title: 'Edit Challan ${challan.challanNo ?? challan.id}',
      fields: [
        const TextSpec('title', 'Title', required: true),
        TextSpec(
          'amount',
          'Amount (Rs)',
          prefixText: 'Rs ',
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          validator: (text) {
            final n = double.tryParse(text);
            return (n == null || n <= 0) ? 'Enter a valid amount' : null;
          },
        ),
        DateSpec(
          'dueDate',
          'Due date',
          firstDate: DateTime.now().subtract(const Duration(days: 1)),
          lastDate: DateTime.now().add(const Duration(days: 365)),
        ),
      ],
      initialValues: {
        'title': challan.title,
        'amount': challan.amount.toStringAsFixed(0),
        'dueDate': challan.dueDate,
      },
      submitLabel: 'Save',
      successMessage: 'Challan updated.',
      onSubmit: (values) async {
        await ref
            .read(challanControllerProvider.notifier)
            .editChallan(
              challan.copyWith(
                title: (values['title'] as String).trim(),
                amount: double.parse(values['amount'] as String),
                dueDate: values['dueDate'] as DateTime,
              ),
            );
      },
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
) => showDialog<void>(
  context: context,
  builder: (_) => _ChallanPrintPreviewDialog(challans: challans),
);

class _ChallanPrintPreviewDialog extends StatelessWidget {
  const _ChallanPrintPreviewDialog({required this.challans});

  final List<FeeChallan> challans;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return AppDialog(
      title: challans.length == 1
          ? 'Challan Preview'
          : 'Class Challans (${challans.length})',
      width: 460,
      content: SizedBox(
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
        AppButton(
          label: 'Close',
          variant: AppButtonVariant.text,
          onPressed: () => Navigator.of(context).pop(),
        ),
        AppButton(
          label: 'Print',
          icon: Icons.print_rounded,
          // Web/desktop print pipeline is Phase 2; acknowledge the intent here.
          onPressed: () => AppSnackbar.info(
            context,
            'Printing runs server-side in Phase 2 — preview only for now.',
          ),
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
          _row(
            'Status',
            challan.isOverdue ? 'OVERDUE' : challan.status.toUpperCase(),
          ),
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
    return AppDialog(
      title: 'Print Challan For Class',
      width: 360,
      content: DropdownButtonFormField<String>(
        initialValue: _className,
        decoration: const InputDecoration(labelText: 'Class', isDense: true),
        items: [
          for (final c in classes) DropdownMenuItem(value: c, child: Text(c)),
        ],
        onChanged: (v) => setState(() => _className = v),
      ),
      actions: [
        AppButton(
          label: 'Cancel',
          variant: AppButtonVariant.text,
          onPressed: () => Navigator.of(context).pop(),
        ),
        AppButton(
          label: 'Preview',
          onPressed: _className == null
              ? null
              : () {
                  final forClass = challans
                      .where((c) => c.className == _className)
                      .toList();
                  Navigator.of(context).pop();
                  showChallanPrintPreview(context, forClass);
                },
        ),
      ],
    );
  }
}
