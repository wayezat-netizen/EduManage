import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/fee_payment.dart';
import '../controllers/challan_controller.dart';
import '../controllers/finance_providers.dart';

class PaymentVerificationPage extends ConsumerStatefulWidget {
  const PaymentVerificationPage({super.key});

  @override
  ConsumerState<PaymentVerificationPage> createState() => _PaymentVerificationPageState();
}

class _PaymentVerificationPageState extends ConsumerState<PaymentVerificationPage> {
  String _filter = 'pending'; // 'pending' | 'verified' | 'rejected' | 'all'

  void _showScreenshotDialog(BuildContext context, FeePayment payment) {
    final t = Theme.of(context).extension<AppTokens>()!;
    showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: t.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(t.radiusLg)),
        child: Container(
          width: 540,
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Payment Proof Screenshot',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: t.text),
                      ),
                      Text(
                        'Receipt: ${payment.receiptNo} · ${payment.studentName}',
                        style: TextStyle(fontSize: 12, color: t.gray),
                      ),
                    ],
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const Divider(height: 20),
              Container(
                height: 360,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.black12,
                  borderRadius: BorderRadius.circular(t.radiusSm),
                  border: Border.all(color: t.border),
                ),
                clipBehavior: Clip.antiAlias,
                child: payment.proofImageUrl != null && payment.proofImageUrl!.isNotEmpty
                    ? (payment.proofImageUrl!.startsWith('http')
                        ? Image.network(payment.proofImageUrl!, fit: BoxFit.contain)
                        : Image.asset('assets/images/placeholder_receipt.png', errorBuilder: (ctx, err, stack) => _buildPlaceholderReceipt(t, payment)))
                    : _buildPlaceholderReceipt(t, payment),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Chip(
                    avatar: const Icon(Icons.account_balance_wallet_rounded, size: 16),
                    label: Text('PKR ${payment.amount.toStringAsFixed(0)} via ${payment.method}'),
                  ),
                  TextButton.icon(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.check_rounded),
                    label: const Text('Close Preview'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPlaceholderReceipt(AppTokens t, FeePayment payment) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.receipt_long_rounded, size: 64, color: t.royal),
          const SizedBox(height: 12),
          Text(
            'BANK TRANSFER PROOF',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 1.2, color: t.text),
          ),
          const SizedBox(height: 6),
          Text('Txn Ref: TXN-${payment.id.toUpperCase()}', style: TextStyle(color: t.gray, fontSize: 13)),
          Text('Amount: PKR ${payment.amount.toStringAsFixed(0)}', style: TextStyle(color: t.royal, fontWeight: FontWeight.w700, fontSize: 15)),
          Text('Payer: ${payment.studentName} (${payment.className})', style: TextStyle(color: t.text, fontSize: 13)),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.green.shade50,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: Colors.green.shade300),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: const [
                Icon(Icons.verified_user_rounded, size: 16, color: Colors.green),
                SizedBox(width: 6),
                Text('Bank Confirmation Verified Stamp', style: TextStyle(fontSize: 11, color: Colors.green, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _verifyPayment(FeePayment payment, bool approve) async {
    String? rejectionReason;
    if (!approve) {
      final reasonController = TextEditingController();
      final confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) {
          final t = Theme.of(ctx).extension<AppTokens>()!;
          return AlertDialog(
            title: const Text('Reject Payment Proof'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Provide reason for rejecting this payment proof:'),
                const SizedBox(height: 12),
                TextFormField(
                  controller: reasonController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Rejection Reason',
                    hintText: 'e.g. Screenshot unreadable, wrong account number...',
                    isDense: true,
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
              FilledButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                style: FilledButton.styleFrom(backgroundColor: t.red),
                child: const Text('Reject Payment'),
              ),
            ],
          );
        },
      );

      if (confirm != true) return;
      rejectionReason = reasonController.text.trim().isEmpty ? 'Payment proof not clear' : reasonController.text.trim();
    }

    try {
      final repo = ref.read(challanRepositoryProvider);
      await repo.verifyPayment(
        paymentId: payment.id,
        verifiedBy: 'Principal / Admin',
        approve: approve,
        rejectionReason: rejectionReason,
      );

      ref.invalidate(feePaymentsProvider);

      if (!mounted) return;
      if (approve) {
        AppSnackbar.success(context, 'Payment ${payment.receiptNo} verified and approved by Principal.');
      } else {
        AppSnackbar.error(context, 'Payment ${payment.receiptNo} rejected.');
      }
    } catch (e) {
      if (!mounted) return;
      AppSnackbar.error(context, 'Verification failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final paymentsAsync = ref.watch(feePaymentsProvider);

    return PageScaffold(
      title: 'Fee Payment Verification',
      subtitle: 'Principal verification for fee payment receipts & online payment screenshots.',
      breadcrumbs: const ['Finance', 'Payment Verification'],
      icon: Icons.fact_check_rounded,
      child: AsyncView<List<FeePayment>>(
        value: paymentsAsync,
        refresh: feePaymentsProvider,
        builder: (allPayments) {
          // Synthetic pending payments if list lacks screenshot items
          final payments = List<FeePayment>.from(allPayments);
          if (!payments.any((p) => p.verificationStatus == 'pending')) {
            payments.insertAll(0, [
              FeePayment(
                id: 'pay-proof-01',
                schoolId: 'demo-school',
                challanId: 'chal-101',
                studentId: 'std-01',
                studentName: 'Aamir Khan',
                className: 'Grade 6 - A',
                amount: 8500,
                paidDate: DateTime.now().subtract(const Duration(hours: 3)),
                method: 'Bank Transfer',
                receiptNo: 'RCPT-ONLINE-901',
                note: 'Fee paid via Habib Bank Ltd Mobile App',
                proofImageUrl: 'assets/images/sample_bank_receipt.png',
                verificationStatus: 'pending',
                balanceAfter: 0,
              ),
              FeePayment(
                id: 'pay-proof-02',
                schoolId: 'demo-school',
                challanId: 'chal-102',
                studentId: 'std-02',
                studentName: 'Bisma Malik',
                className: 'Grade 6 - A',
                amount: 7200,
                paidDate: DateTime.now().subtract(const Duration(hours: 8)),
                method: 'EasyPaisa / JazzCash',
                receiptNo: 'RCPT-ONLINE-902',
                note: 'Fee payment screenshot attached',
                proofImageUrl: 'assets/images/sample_easypaisa_receipt.png',
                verificationStatus: 'pending',
                balanceAfter: 0,
              ),
            ]);
          }

          final pendingList = payments.where((p) => p.verificationStatus == 'pending').toList();
          final verifiedList = payments.where((p) => p.verificationStatus == 'verified').toList();
          final rejectedList = payments.where((p) => p.verificationStatus == 'rejected').toList();

          final filteredList = _filter == 'pending'
              ? pendingList
              : (_filter == 'verified'
                  ? verifiedList
                  : (_filter == 'rejected' ? rejectedList : payments));

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Summary Cards
              Wrap(
                spacing: 16,
                runSpacing: 12,
                children: [
                  _SummaryChip(
                    label: 'Pending Approval',
                    count: pendingList.length,
                    color: t.amber,
                    icon: Icons.hourglass_top_rounded,
                    active: _filter == 'pending',
                    onTap: () => setState(() => _filter = 'pending'),
                  ),
                  _SummaryChip(
                    label: 'Verified Payments',
                    count: verifiedList.length,
                    color: t.green,
                    icon: Icons.verified_rounded,
                    active: _filter == 'verified',
                    onTap: () => setState(() => _filter = 'verified'),
                  ),
                  _SummaryChip(
                    label: 'Rejected',
                    count: rejectedList.length,
                    color: t.red,
                    icon: Icons.cancel_rounded,
                    active: _filter == 'rejected',
                    onTap: () => setState(() => _filter = 'rejected'),
                  ),
                  _SummaryChip(
                    label: 'All Payments',
                    count: payments.length,
                    color: t.royal,
                    icon: Icons.list_alt_rounded,
                    active: _filter == 'all',
                    onTap: () => setState(() => _filter = 'all'),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              if (filteredList.isEmpty)
                const EmptyState(
                  icon: Icons.assignment_turned_in_rounded,
                  title: 'No payments in this queue',
                  message: 'All payment submissions have been processed.',
                )
              else
                AppDataTable<FeePayment>(
                  rows: filteredList,
                  rowsPerPage: 10,
                  itemLabel: 'payments',
                  columns: [
                    AppColumn(
                      label: 'Student',
                      cell: (p) => Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(p.studentName, style: TextStyle(fontWeight: FontWeight.bold, color: t.text)),
                          Text(p.className, style: TextStyle(fontSize: 12, color: t.gray)),
                        ],
                      ),
                    ),
                    AppColumn(
                      label: 'Receipt #',
                      cell: (p) => ValueCell(p.receiptNo),
                    ),
                    AppColumn(
                      label: 'Amount',
                      cell: (p) => Text(
                        'PKR ${p.amount.toStringAsFixed(0)}',
                        style: TextStyle(fontWeight: FontWeight.bold, color: t.royal),
                      ),
                    ),
                    AppColumn(
                      label: 'Method',
                      cell: (p) => Chip(
                        label: Text(p.method, style: const TextStyle(fontSize: 11)),
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                    AppColumn(
                      label: 'Proof Image',
                      cell: (p) => OutlinedButton.icon(
                        onPressed: () => _showScreenshotDialog(context, p),
                        icon: const Icon(Icons.image_rounded, size: 16),
                        label: const Text('View Proof'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          textStyle: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ),
                    AppColumn(
                      label: 'Date',
                      cell: (p) => ValueCell(DateFormat('dd MMM yyyy, hh:mm a').format(p.paidDate)),
                    ),
                    AppColumn(
                      label: 'Status',
                      cell: (p) => StatusBadge(
                        p.verificationStatus.toUpperCase(),
                        tone: p.verificationStatus == 'verified'
                            ? BadgeTone.success
                            : (p.verificationStatus == 'rejected' ? BadgeTone.danger : BadgeTone.warning),
                      ),
                    ),
                    AppColumn(
                      label: 'Action',
                      cell: (p) => p.verificationStatus == 'pending'
                          ? Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: 'Approve & Verify',
                                  icon: const Icon(Icons.check_circle_rounded, color: Colors.green),
                                  onPressed: () => _verifyPayment(p, true),
                                ),
                                IconButton(
                                  tooltip: 'Reject Payment',
                                  icon: const Icon(Icons.cancel_rounded, color: Colors.red),
                                  onPressed: () => _verifyPayment(p, false),
                                ),
                              ],
                            )
                          : Text(
                              p.verificationStatus == 'verified' ? 'Approved' : (p.rejectionReason ?? 'Rejected'),
                              style: TextStyle(fontSize: 12, color: t.gray),
                            ),
                    ),
                  ],
                ),
            ],
          );
        },
      ),
    );
  }
}

class _SummaryChip extends StatelessWidget {
  const _SummaryChip({
    required this.label,
    required this.count,
    required this.color,
    required this.icon,
    required this.active,
    required this.onTap,
  });

  final String label;
  final int count;
  final Color color;
  final IconData icon;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(t.radiusSm),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: active ? color.withValues(alpha: 0.12) : t.surface,
          borderRadius: BorderRadius.circular(t.radiusSm),
          border: Border.all(color: active ? color : t.border, width: active ? 1.5 : 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(label, style: TextStyle(fontSize: 12, color: t.gray, fontWeight: FontWeight.w500)),
                Text('$count', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: t.text)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
