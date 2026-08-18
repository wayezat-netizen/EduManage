/// Receiving money against a challan, and the ledger that results.
///
/// Two pages (not dialogs — the project's admin forms are pages):
///   * [openRecordPaymentPage] — the counter form: how much, how tendered.
///     Part payments are first-class; the form shows what will still be owed
///     before anything is committed.
///   * [openChallanLedgerPage] — every receipt against one challan, so "what
///     did they actually pay, and when" is answerable without a spreadsheet.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/fee_challan.dart';
import '../controllers/challan_controller.dart';
import '../../../../core/utils/money_format.dart';

Future<void> openRecordPaymentPage(BuildContext context, FeeChallan challan) =>
    Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => _RecordPaymentPage(challan: challan)),
    );

Future<void> openChallanLedgerPage(BuildContext context, FeeChallan challan) =>
    Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => _ChallanLedgerPage(challan: challan)),
    );

class _RecordPaymentPage extends ConsumerStatefulWidget {
  const _RecordPaymentPage({required this.challan});

  final FeeChallan challan;

  @override
  ConsumerState<_RecordPaymentPage> createState() => _RecordPaymentPageState();
}

class _RecordPaymentPageState extends ConsumerState<_RecordPaymentPage> {
  final _formKey = GlobalKey<FormState>();
  late final _amount = TextEditingController(
    // Default to settling in full — the common case — but every rupee of it
    // is editable, because part payment is the whole point of this screen.
    text: widget.challan.balance.toStringAsFixed(0),
  );
  final _note = TextEditingController();
  String _method = PaymentMethod.cash;
  String? _proofImageUrl;
  bool _busy = false;

  FeeChallan get _c => widget.challan;

  double get _entered => double.tryParse(_amount.text.trim()) ?? 0;
  double get _remaining {
    final r = _c.balance - _entered;
    return r < 0 ? 0 : r;
  }

  @override
  void initState() {
    super.initState();
    _amount.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  void _setAmount(double v) {
    _amount.text = v.toStringAsFixed(0);
    _amount.selection = TextSelection.collapsed(offset: _amount.text.length);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      final payment = await ref
          .read(challanControllerProvider.notifier)
          .recordPayment(
            challanId: _c.id,
            amount: _entered,
            method: _method,
            note: _note.text.trim().isEmpty ? null : _note.text.trim(),
            proofImageUrl: _proofImageUrl,
          );
      if (!mounted) return;
      AppSnackbar.success(
        context,
        payment.settledTheChallan
            ? 'Receipt ${payment.receiptNo} — challan settled in full.'
            : 'Receipt ${payment.receiptNo} — '
                  '${formatPkr(payment.balanceAfter)} still owing.',
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      AppSnackbar.error(context, '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Scaffold(
      backgroundColor: t.bg,
      body: SafeArea(
        child: PageScaffold(
          title: 'Receive Payment',
          subtitle:
              '${_c.studentName} · ${_c.className} · '
              '${_c.challanNo ?? _c.id}',
          icon: Icons.payments_rounded,
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // What is owed, led by the figure the counter is about to
                // take — the same numbers as before, but the outstanding
                // balance now reads as the headline rather than as the last
                // line of a list.
                AppCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [t.royal, t.royalHover],
                          ),
                          borderRadius: BorderRadius.only(
                            topLeft: Radius.circular(t.radiusLg),
                            topRight: Radius.circular(t.radiusLg),
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'OUTSTANDING',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      letterSpacing: 0.9,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white.withValues(
                                        alpha: 0.75,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    formatPkr(_c.balance),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 28,
                                      height: 1.05,
                                      letterSpacing: -0.8,
                                      fontWeight: FontWeight.w800,
                                      fontFeatures: [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Container(
                              width: 42,
                              height: 42,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.account_balance_wallet_rounded,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _line(t, 'Challan amount', formatPkr(_c.amount)),
                            if (_c.arrears > 0)
                              _line(
                                t,
                                'Carried forward',
                                formatPkr(_c.arrears),
                                tint: t.amber,
                              ),
                            _line(t, 'Already paid', formatPkr(_c.amountPaid)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Side by side where there is room; stacked on a phone,
                      // where two half-width fields are unusable.
                      LayoutBuilder(
                        builder: (context, c) {
                          final amountField = AppTextField(
                            label: 'Amount received',
                            controller: _amount,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            prefixText: 'Rs ',
                            validator: (v) {
                              final n = double.tryParse(v.trim());
                              if (n == null || n <= 0) {
                                return 'Enter an amount';
                              }
                              if (n > _c.balance) {
                                return 'More than the '
                                    '${formatPkr(_c.balance)} outstanding';
                              }
                              return null;
                            },
                          );
                          final methodField = DropdownButtonFormField<String>(
                            initialValue: _method,
                            decoration: const InputDecoration(
                              labelText: 'Method',
                              isDense: true,
                            ),
                            items: [
                              for (final m in PaymentMethod.values)
                                DropdownMenuItem(
                                  value: m,
                                  child: Text(PaymentMethod.labelOf(m)),
                                ),
                            ],
                            onChanged: (v) => setState(() => _method = v!),
                          );
                          if (c.maxWidth < 460) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                amountField,
                                const SizedBox(height: 12),
                                methodField,
                              ],
                            );
                          }
                          return Row(
                            children: [
                              Expanded(child: amountField),
                              const SizedBox(width: 12),
                              Expanded(child: methodField),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 12),
                      // The amounts a counter actually keys in. Halves and
                      // quarters of the balance are the common part payments;
                      // typing them by hand is where transposition errors come
                      // from.
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _QuickAmount(
                            label: 'Full ${formatPkr(_c.balance)}',
                            amount: _c.balance,
                            selected: _entered == _c.balance,
                            onTap: _setAmount,
                          ),
                          _QuickAmount(
                            label: 'Half',
                            amount: double.parse(
                              (_c.balance / 2).toStringAsFixed(0),
                            ),
                            selected: false,
                            onTap: _setAmount,
                          ),
                          _QuickAmount(
                            label: 'Quarter',
                            amount: double.parse(
                              (_c.balance / 4).toStringAsFixed(0),
                            ),
                            selected: false,
                            onTap: _setAmount,
                          ),
                          if (_c.arrears > 0 && _c.arrears <= _c.balance)
                            _QuickAmount(
                              label: 'Arrears only',
                              amount: _c.arrears,
                              selected: _entered == _c.arrears,
                              onTap: _setAmount,
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      AppTextField(
                        label: 'Note (optional)',
                        controller: _note,
                        hintText: 'Cheque no, depositor, who paid…',
                      ),
                      const SizedBox(height: 16),
                      // Payment Screenshot Proof Upload Field
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: t.bg,
                          borderRadius: BorderRadius.circular(t.radiusSm),
                          border: Border.all(color: t.border),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              _proofImageUrl != null ? Icons.image_rounded : Icons.add_photo_alternate_rounded,
                              color: _proofImageUrl != null ? t.green : t.gray,
                              size: 22,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Payment Proof Screenshot',
                                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: t.text),
                                  ),
                                  Text(
                                    _proofImageUrl != null
                                        ? 'Screenshot attached (Pending Principal verification)'
                                        : 'Attach receipt/bank transfer screenshot for verification',
                                    style: TextStyle(fontSize: 11.5, color: t.gray),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            OutlinedButton.icon(
                              onPressed: () {
                                setState(() {
                                  _proofImageUrl = _proofImageUrl == null
                                      ? 'assets/images/sample_bank_receipt.png'
                                      : null;
                                });
                              },
                              icon: Icon(_proofImageUrl != null ? Icons.close_rounded : Icons.file_upload_rounded, size: 16),
                              label: Text(_proofImageUrl != null ? 'Remove' : 'Attach Proof'),
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                textStyle: const TextStyle(fontSize: 12),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                // What this payment leaves behind, before it is committed.
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: _remaining > 0 ? t.amberLt : t.greenLt,
                    borderRadius: BorderRadius.circular(t.radius),
                    border: Border.all(
                      color: (_remaining > 0 ? t.amber : t.green).withValues(
                        alpha: 0.4,
                      ),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _remaining > 0
                            ? Icons.schedule_rounded
                            : Icons.check_circle_rounded,
                        color: _remaining > 0 ? t.amber : t.green,
                        size: 20,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _remaining > 0
                              ? 'Part payment — ${formatPkr(_remaining)} will '
                                    'stay owing, and rolls onto the next '
                                    'challan at month end.'
                              : 'This settles the challan in full.',
                          style: TextStyle(fontSize: 13, color: t.text),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 8,
                  children: [
                    AppButton(
                      label: 'Cancel',
                      variant: AppButtonVariant.text,
                      onPressed: _busy
                          ? null
                          : () => Navigator.of(context).pop(),
                    ),
                    AppButton(
                      label: 'Record Payment',
                      icon: Icons.check_rounded,
                      loading: _busy,
                      onPressed: _busy ? null : _submit,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _line(AppTokens t, String k, String v, {Color? tint}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(k, style: TextStyle(fontSize: 13, color: t.gray)),
        Text(
          v,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: tint ?? t.text,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    ),
  );
}

/// A one-tap amount for the counter. Disabled when it would be zero (nothing
/// left to take) so it can never write an invalid figure into the field.
class _QuickAmount extends StatelessWidget {
  const _QuickAmount({
    required this.label,
    required this.amount,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final double amount;
  final bool selected;
  final ValueChanged<double> onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final enabled = amount > 0;
    return Opacity(
      opacity: enabled ? 1 : 0.4,
      child: InkWell(
        onTap: enabled ? () => onTap(amount) : null,
        borderRadius: BorderRadius.circular(999),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? t.royal : t.bg2,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: selected ? t.royal : t.border),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : t.text,
            ),
          ),
        ),
      ),
    );
  }
}

// ── Ledger ───────────────────────────────────────────────────────────────────

class _ChallanLedgerPage extends ConsumerWidget {
  const _ChallanLedgerPage({required this.challan});

  final FeeChallan challan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final paymentsAsync = ref.watch(feePaymentsProvider);

    return Scaffold(
      backgroundColor: t.bg,
      body: SafeArea(
        child: PageScaffold(
          title: 'Payment History',
          subtitle:
              '${challan.studentName} · ${challan.challanNo ?? challan.id}',
          icon: Icons.receipt_long_rounded,
          action: AppButton(
            label: 'Close',
            variant: AppButtonVariant.text,
            onPressed: () => Navigator.of(context).pop(),
          ),
          child: paymentsAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.only(top: 48),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => EmptyState(
              icon: Icons.error_outline_rounded,
              title: 'Could not load payments',
              message: '$e',
            ),
            data: (all) {
              final mine = all.where((p) => p.challanId == challan.id).toList()
                ..sort((a, b) => a.paidDate.compareTo(b.paidDate));
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          challan.title,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: t.text,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 24,
                          runSpacing: 8,
                          children: [
                            _stat(t, 'Payable', formatPkr(challan.payable)),
                            _stat(t, 'Received', formatPkr(challan.amountPaid)),
                            _stat(
                              t,
                              'Balance',
                              formatPkr(challan.balance),
                              tint: challan.balance > 0 ? t.red : t.green,
                            ),
                            _stat(
                              t,
                              'Status',
                              challan.settlementStatus == FeeStatus.carriedOver
                                  ? 'Carried forward'
                                  : challan.settlementStatus,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (mine.isEmpty)
                    EmptyState(
                      icon: Icons.receipt_outlined,
                      title: challan.received > 0
                          ? 'No receipt details available'
                          : 'No payments recorded',
                      message: challan.received > 0
                          ? 'This challan was marked settled before receipt '
                              'tracking was enabled. Its amount is included '
                              'in the received total, but there is no '
                              'transaction row to display.'
                          : 'This challan is still unpaid. Record a payment '
                              'to create its first receipt.',
                      action: challan.balance > 0
                          ? AppButton(
                              label: 'Record payment',
                              icon: Icons.payments_rounded,
                              onPressed: () => openRecordPaymentPage(
                                context,
                                challan,
                              ),
                            )
                          : null,
                    )
                  else
                    AppDataTable<dynamic>(
                      rows: mine,
                      itemLabel: 'receipts',
                      emptyIcon: Icons.receipt_outlined,
                      emptyTitle: 'No payments recorded',
                      columns: [
                        AppColumn(
                          label: 'Receipt',
                          cell: (p) => NameCell(p.receiptNo as String),
                        ),
                        AppColumn(
                          label: 'Date',
                          cell: (p) => ValueCell(
                            formatDate(p.paidDate as DateTime),
                            muted: true,
                          ),
                        ),
                        AppColumn(
                          label: 'Method',
                          cell: (p) => TagCell(
                            PaymentMethod.labelOf(p.method as String),
                          ),
                        ),
                        AppColumn(
                          label: 'Amount',
                          numeric: true,
                          cell: (p) => MoneyCell(
                            p.amount as double,
                            strong: true,
                            tone: t.green,
                          ),
                        ),
                        AppColumn(
                          label: 'Balance after',
                          numeric: true,
                          cell: (p) => MoneyCell(
                            p.balanceAfter as double,
                            dashWhenZero: true,
                          ),
                        ),
                        AppColumn(
                          label: 'Note',
                          cell: (p) =>
                              ValueCell(p.note as String?, maxWidth: 220),
                        ),
                      ],
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _stat(AppTokens t, String label, String value, {Color? tint}) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label.toUpperCase(),
            style: TextStyle(
              fontSize: 10,
              letterSpacing: 0.8,
              fontWeight: FontWeight.w700,
              color: t.gray,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.2,
              color: tint ?? t.text,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      );
}
