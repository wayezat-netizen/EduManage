/// On-screen fee-challan preview. Mirrors challan_pdf.dart's layout exactly
/// so what the user sees here matches the exported/printed PDF — fully
/// code-drawn, no background artwork.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/school_identity.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/money_format.dart';
import '../../domain/entities/fee_challan.dart';
import '../../domain/entities/fee_voucher.dart';
import '../challan_pdf.dart' show particularsFor;
import '../controllers/fee_voucher_providers.dart';

const _schoolName = SchoolIdentity.name;

class ChallanViewPage extends ConsumerWidget {
  const ChallanViewPage({super.key, required this.challan, this.onBack});

  final FeeChallan challan;

  /// Explicit way back, for callers that reach this page by changing the
  /// location rather than by pushing onto the navigator — `go` leaves nothing
  /// to pop, so the AppBar would otherwise render no back button at all.
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final voucherAsync = ref.watch(feeVoucherProvider(challan));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Fee Voucher'),
        leading: onBack == null
            ? null
            : IconButton(
                icon: const Icon(Icons.arrow_back_rounded),
                tooltip: 'Back to Fee Status',
                onPressed: onBack,
              ),
      ),
      body: SafeArea(
        child: voucherAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Center(child: Text('Could not load voucher: $error')),
          data: (voucher) => SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Center(child: ChallanCard(voucher: voucher)),
          ),
        ),
      ),
    );
  }
}

/// Reusable on-screen voucher preview. The PDF renderer draws the same school,
/// bank, student and fee-plan data for its three printable copies.
class ChallanCard extends StatelessWidget {
  const ChallanCard({super.key, required this.voucher, this.compact = false});

  final FeeVoucher voucher;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final c = voucher.challan;
    final particulars = particularsFor(c);

    Widget kv(String k, String v) => Padding(
      padding: EdgeInsets.symmetric(vertical: compact ? 0 : 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(k, style: TextStyle(fontSize: 12, color: t.gray)),
          ),
          Expanded(
            child: Text(
              v,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );

    return Container(
      constraints: const BoxConstraints(maxWidth: 640),
      decoration: BoxDecoration(
        color: t.surface,
        border: Border.all(color: t.border),
        borderRadius: BorderRadius.circular(t.radius),
        boxShadow: t.shadow,
      ),
      padding: EdgeInsets.all(compact ? 16 : 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: t.border)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Image.asset(
                  SchoolIdentity.logoAsset,
                  width: compact ? 42 : 58,
                  height: compact ? 42 : 58,
                  fit: BoxFit.contain,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Text(
                        _schoolName,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: compact ? 15 : 18,
                          fontWeight: FontWeight.w800,
                          color: t.navy,
                        ),
                      ),
                      Text(
                        'HIGHER SECONDARY SCHOOL',
                        style: TextStyle(
                          fontSize: compact ? 9 : 11,
                          fontWeight: FontWeight.w700,
                          color: t.navy,
                        ),
                      ),
                      Text('Fee Challan', style: TextStyle(color: t.text)),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.only(left: 10),
                  decoration: BoxDecoration(
                    border: Border(left: BorderSide(color: t.border)),
                  ),
                  child: Column(
                    children: [
                      Text(
                        SchoolIdentity.bankLabel,
                        style: TextStyle(
                          color: t.green,
                          fontSize: compact ? 20 : 26,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        'HABIB BANK\nLIMITED',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: compact ? 7 : 8,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            SchoolIdentity.bankInstructions,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: compact ? 9 : 11, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 6),
            decoration: BoxDecoration(
              border: Border.symmetric(horizontal: BorderSide(color: t.border)),
            ),
            child: Text(
              'QuickPay ID: ${c.shortRef}',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(height: 12),

          // Info grid
          Wrap(
            runSpacing: 4,
            children: [
              SizedBox(
                width: 280,
                child: Column(
                  children: [
                    kv('GR #', voucher.grNo.isEmpty ? '—' : voucher.grNo),
                    kv('Student Name', c.studentName),
                    kv("Father's Name", voucher.fatherName.isEmpty ? '—' : voucher.fatherName),
                    kv('Class', c.className),
                    kv('Section', voucher.sectionName.isEmpty ? '—' : voucher.sectionName),
                    kv('Status', c.settlementStatus.toUpperCase()),
                  ],
                ),
              ),
              SizedBox(
                width: 280,
                child: Column(
                  children: [
                    kv('Fee Month', voucher.billingPeriod ?? '—'),
                    kv('Issue Date', c.issueDateFormatted),
                    kv('Due Date', formatDate(c.dueDate)),
                    kv('Expiry Date', formatDate(c.dueDate)),
                  ],
                ),
              ),
            ],
          ),
          if (c.contactNo?.trim().isNotEmpty ?? false) kv('Contact No.', c.contactNo!.trim()),
          if (c.guardianCnic?.trim().isNotEmpty ?? false) kv('Guardian CNIC', c.guardianCnic!.trim()),
          if (c.schoolAccountNo?.trim().isNotEmpty ?? false) kv('Bank Account', c.schoolAccountNo!.trim()),

          const SizedBox(height: 16),

          // Fee breakdown
          Container(
            decoration: BoxDecoration(
              border: Border.all(color: t.border),
              borderRadius: BorderRadius.circular(t.radiusSm),
            ),
            child: Column(
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: t.navy,
                    borderRadius: BorderRadius.vertical(top: Radius.circular(t.radiusSm)),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: const Row(
                    children: [
                      Expanded(
                        child: Text('Particulars',
                            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                      ),
                      Text('Amount', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
                // The plan's real fee categories, not the challan title. See
                // [FeeVoucher].
                for (final line in voucher.lines)
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: compact ? 4 : 8),
                    child: Row(
                      children: [
                        Expanded(child: Text(line.label)),
                        Text(formatPkr(line.amount)),
                      ],
                    ),
                  ),
                if (voucher.lines.length > 1)
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: compact ? 4 : 8),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text('Sub Total', style: TextStyle(fontWeight: FontWeight.w700)),
                        ),
                        Text(
                          formatPkr(voucher.subTotal),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                if (c.arrears > 0)
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: compact ? 4 : 8),
                    child: Row(
                      children: [
                        const Expanded(child: Text('Arrears brought forward')),
                        Text(formatPkr(c.arrears), style: TextStyle(color: t.amber)),
                      ],
                    ),
                  ),
                if (c.received > 0)
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: compact ? 4 : 8),
                    child: Row(
                      children: [
                        const Expanded(child: Text('Received')),
                        Text('- ${formatPkr(c.received)}', style: TextStyle(color: t.green)),
                      ],
                    ),
                  ),
                Container(
                  decoration: BoxDecoration(
                    color: t.bg2,
                    borderRadius: voucher.lateFee > 0
                        ? BorderRadius.zero
                        : BorderRadius.vertical(bottom: Radius.circular(t.radiusSm)),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text('Total Amount', style: TextStyle(fontWeight: FontWeight.w800)),
                      ),
                      Text(
                        formatPkr(voucher.totalAmount),
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: c.isOverdue ? t.red : t.text,
                        ),
                      ),
                    ],
                  ),
                ),
                // Only shown when the plan actually charges a late fee, so the
                // voucher never implies a fine the school does not levy.
                if (voucher.lateFee > 0)
                  Container(
                    decoration: BoxDecoration(
                      color: t.bg2,
                      borderRadius: BorderRadius.vertical(bottom: Radius.circular(t.radiusSm)),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'After Due Date (incl. ${formatPkr(voucher.lateFee)} late fee)',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        Text(
                          formatPkr(voucher.afterDueDate),
                          style: TextStyle(fontWeight: FontWeight.w700, color: t.amber),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          if (particulars.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(particulars, style: TextStyle(fontSize: 11, color: t.gray)),
            ),

          if (compact)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                'Due ${formatDate(c.dueDate)}. Please retain this copy for your records.',
                style: TextStyle(fontSize: 11.5, color: t.gray),
              ),
            )
          else ...[
            const SizedBox(height: 16),
            Row(
              children: [
                Icon(Icons.info_outline_rounded, size: 16, color: t.royal),
                const SizedBox(width: 6),
                Text('Payment Instructions',
                    style: TextStyle(fontWeight: FontWeight.w700, color: t.text)),
              ],
            ),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.only(left: 22, top: 2),
              child: Text(
                '•  Pay ${formatPkr(voucher.totalAmount)} on or before ${formatDate(c.dueDate)}.',
                style: TextStyle(fontSize: 12, color: t.gray),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(left: 22, top: 2),
              child: Text(
                '•  Fees once paid are non-refundable. Please retain this copy.',
                style: TextStyle(fontSize: 12, color: t.gray),
              ),
            ),
            if (c.footerNote?.trim().isNotEmpty ?? false)
              Padding(
                padding: const EdgeInsets.only(left: 22, top: 2),
                child: Text('•  ${c.footerNote!.trim()}',
                    style: TextStyle(fontSize: 12, color: t.gray)),
              ),
            const SizedBox(height: 12),
            Text(
              'Form No.: ${c.shortRef}    •    Class: ${c.className}    •    '
              'Fee Month: ${voucher.billingPeriod ?? 'Academic session'}',
              style: TextStyle(fontSize: 11, color: t.gray),
            ),
            const SizedBox(height: 4),
            Text(
              'Credit: ${c.schoolAccountNo ?? SchoolIdentity.bankName}',
              style: TextStyle(fontSize: 11, color: t.gray),
            ),
          ],
        ],
      ),
    );
  }
}
