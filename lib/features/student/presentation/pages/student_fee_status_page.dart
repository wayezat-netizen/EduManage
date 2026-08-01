/// Student Fee Status — read-only view of the student's own challans, sourced
/// from the shared finance repository (build_plan §4C: student reads, Wayez
/// writes). Renders loading / empty / error states.
///
/// Each row supports two actions:
///   - Tap the row / "View Challan" → opens the full in-app challan preview
///     (ChallanViewPage).
///   - Tap the download icon → generates the PDF and shares/saves it
///     directly, without needing to open the preview page first.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../finance/domain/entities/fee_challan.dart';
import '../../../finance/presentation/challan_pdf.dart';
import '../../../../core/utils/money_format.dart';
import '../../../finance/presentation/pages/challan_view_page.dart';
import '../../../students/domain/entities/student.dart';
import '../controllers/student_providers.dart';

class StudentFeeStatusPage extends ConsumerWidget {
  const StudentFeeStatusPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final challans = ref.watch(studentFeeChallansProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Fee Status',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: t.text,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Your fee challans and their status.',
            style: TextStyle(color: t.gray),
          ),
          const SizedBox(height: 24),
          challans.when(
            loading: () => const Padding(
              padding: EdgeInsets.only(top: 64),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (error, _) => EmptyState(
              icon: Icons.error_outline_rounded,
              title: 'Could not load your fees',
              message: error is Failure ? error.message : error.toString(),
              action: FilledButton(
                onPressed: () => ref.invalidate(studentFeeChallansProvider),
                child: const Text('Retry'),
              ),
            ),
            data: (list) => list.isEmpty
                ? const EmptyState(
                    icon: Icons.receipt_long_rounded,
                    title: 'No challans',
                    message: 'You have no fee challans right now.',
                  )
                : _FeeList(challans: list),
          ),
        ],
      ),
    );
  }
}

class _FeeList extends StatelessWidget {
  const _FeeList({required this.challans});

  final List<FeeChallan> challans;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    // What the family actually owes today: outstanding balances only. Skips
    // challans whose balance was rolled onto a later one, or the same debt
    // would be shown twice; counts part payments, so a family that has paid
    // something sees a smaller figure rather than the untouched face amount.
    final due = challans
        .where((c) => c.status != FeeStatus.carriedOver)
        .fold<double>(0, (sum, c) => sum + c.balance);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppCard(
          child: Row(
            children: [
              Icon(
                due > 0
                    ? Icons.warning_amber_rounded
                    : Icons.check_circle_rounded,
                color: due > 0 ? t.red : t.green,
              ),
              const SizedBox(width: 12),
              Text(
                due > 0 ? 'Outstanding: ${formatPkr(due)}' : 'All dues cleared',
                style: TextStyle(color: t.text, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        for (final c in challans) _FeeRow(challan: c),
      ],
    );
  }
}

class _FeeRow extends ConsumerStatefulWidget {
  const _FeeRow({required this.challan});

  final FeeChallan challan;

  @override
  ConsumerState<_FeeRow> createState() => _FeeRowState();
}

class _FeeRowState extends ConsumerState<_FeeRow> {
  bool _isDownloading = false;

  Future<void> _download(Student? student) async {
    if (_isDownloading) return;
    setState(() => _isDownloading = true);
    await downloadChallanPdf(
      context: context,
      challan: widget.challan,
      student: student,
    );
    if (mounted) setState(() => _isDownloading = false);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final studentAsync =
        ref.watch(studentByIdProvider(widget.challan.studentId));

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppCard(
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => ChallanViewPage(challan: widget.challan),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.challan.title,
                      style: TextStyle(
                        color: t.text,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [
                        'Due ${formatDate(widget.challan.dueDate)}',
                        if (widget.challan.arrears > 0)
                          'incl. ${formatPkr(widget.challan.arrears)} arrears',
                        if (widget.challan.isPartiallyPaid)
                          '${formatPkr(widget.challan.received)} received',
                      ].join(' · '),
                      style: TextStyle(color: t.gray, fontSize: 12),
                    ),
                  ],
                ),
              ),
              // The balance, not the face amount — this is the number the
              // family has to act on.
              Text(
                formatPkr(
                  widget.challan.isSettled
                      ? widget.challan.payable
                      : widget.challan.balance,
                ),
                style: TextStyle(color: t.text, fontWeight: FontWeight.w600),
              ),
              const SizedBox(width: 12),
              StatusBadge.forStatus(widget.challan.settlementStatus),
              const SizedBox(width: 8),

              // "View Challan" label + chevron — opens the preview page.
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'View Challan',
                    style: TextStyle(
                      color: t.text,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: t.text),
                ],
              ),

              const SizedBox(width: 4),

              // Quick download — no need to open the view page first.
              studentAsync.when(
                loading: () => const SizedBox(
                  width: 40,
                  height: 40,
                  child: Center(
                    child: SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                ),
                // Keep the control's footprint and explain why it is off,
                // instead of having the download button vanish without a word.
                error: (_, _) => const SizedBox(
                  width: 40,
                  height: 40,
                  child: Tooltip(
                    message: "Couldn't load your record — download unavailable",
                    child: Icon(
                      Icons.file_download_off_rounded,
                      size: 18,
                      color: Colors.grey,
                    ),
                  ),
                ),
                data: (student) => _isDownloading
                    ? const SizedBox(
                        width: 40,
                        height: 40,
                        child: Center(
                          child: SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        ),
                      )
                    : IconButton(
                        icon: const Icon(Icons.download_rounded, size: 20),
                        tooltip: 'Download PDF',
                        onPressed: () => _download(student),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}