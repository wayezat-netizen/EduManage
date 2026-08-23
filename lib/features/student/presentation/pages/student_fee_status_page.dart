/// Student Fee Status — read-only view of the student's own challans, sourced
/// from the shared finance repository (build_plan §4C: student reads, Wayez
/// writes). Renders loading / empty / error states.
///
/// Each row supports two actions:
///   - Tap the row / "View Challan" → opens the full in-app challan preview
///     ([StudentChallanRoutePage] → ChallanViewPage), addressed by challan id
///     so a refresh or a pasted link still lands on it.
///   - Tap the download icon → generates the PDF and shares/saves it
///     directly, without needing to open the preview page first.
library;


import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../finance/domain/entities/fee_challan.dart';
import '../../../finance/domain/entities/fee_payment.dart';
import '../../../finance/presentation/controllers/challan_controller.dart';
import '../../../finance/presentation/challan_pdf.dart';
import '../../../finance/presentation/controllers/fee_voucher_providers.dart';
import '../../../../core/utils/money_format.dart';
import '../../../../app/di/providers.dart';
import '../../../finance/presentation/pages/challan_view_page.dart';
import '../../../finance/presentation/widgets/payment_proof_field.dart';
import '../controllers/student_providers.dart';

/// The student's own fee list.
const String studentFeesRoute = '/student/fees';

/// Where one challan's voucher lives, under the student shell. Registered in
/// `app_router.dart`; the challan id travels as `?id=`, never as route `extra`,
/// so a hard refresh or a pasted link still resolves it.
const String studentChallanRoute = '$studentFeesRoute/challan';

/// The routed voucher view. Resolves the id against the signed-in student's
/// own challans — a student can never open someone else's challan by editing
/// the URL, because that list is already scoped to them.
class StudentChallanRoutePage extends ConsumerWidget {
  const StudentChallanRoutePage({super.key, this.challanId});

  final String? challanId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final challans = ref.watch(studentFeeChallansProvider);
    return challans.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (error, _) => Scaffold(
        appBar: AppBar(title: const Text('Fee Voucher')),
        body: EmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Could not load this challan',
          message: error is Failure ? error.message : error.toString(),
          action: FilledButton(
            onPressed: () => ref.invalidate(studentFeeChallansProvider),
            child: const Text('Retry'),
          ),
        ),
      ),
      data: (list) {
        final match = list.where((c) => c.id == challanId);
        if (match.isEmpty) {
          return Scaffold(
            appBar: AppBar(title: const Text('Fee Voucher')),
            body: const EmptyState(
              icon: Icons.receipt_long_outlined,
              title: 'Challan not found',
              message: 'Return to Fee Status and open one of your challans.',
            ),
          );
        }
        return ChallanViewPage(
          challan: match.first,
          onBack: () => context.go(studentFeesRoute),
        );
      },
    );
  }
}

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

/// Below this width the row's controls stack instead of competing for one
/// line — a 360–430px phone cannot fit title, amount, badge and three actions.
const double _stackBelow = 720;

class _FeeRow extends ConsumerStatefulWidget {
  const _FeeRow({required this.challan});

  final FeeChallan challan;

  @override
  ConsumerState<_FeeRow> createState() => _FeeRowState();
}

class _FeeRowState extends ConsumerState<_FeeRow> {
  bool _isDownloading = false;

  /// Opens the voucher through the router rather than a local
  /// [MaterialPageRoute], so the challan is addressable and a browser refresh
  /// on that page re-resolves it from the id instead of losing the object.
  ///
  /// `go`, not `push`: an imperative push leaves go_router's reported location
  /// on `/student/fees`, so the address bar never changes and a refresh lands
  /// back on the list. `go` makes the URL match the page, which is the whole
  /// point of routing this at all. [ChallanViewPage.onBack] supplies the way
  /// back that popping would otherwise have given.
  void _openChallan(BuildContext context) => context.go(
    '$studentChallanRoute?id=${Uri.encodeQueryComponent(widget.challan.id)}',
  );

  Future<void> _download() async {
    if (_isDownloading) return;
    setState(() => _isDownloading = true);
    try {
      // Resolve the voucher first so the PDF carries the student's real fee
      // breakdown rather than the challan title alone.
      final voucher = await ref.read(
        feeVoucherProvider(widget.challan).future,
      );
      if (!mounted) return;
      await downloadChallanPdf(context: context, voucher: voucher);
    } catch (e) {
      if (mounted) AppSnackbar.error(context, 'Could not build the voucher: $e');
    } finally {
      if (mounted) setState(() => _isDownloading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final studentAsync =
        ref.watch(studentByIdProvider(widget.challan.studentId));
    final paymentsAsync = ref.watch(studentFeePaymentsProvider);

    final payments = paymentsAsync.valueOrNull ?? [];
    FeePayment? pendingPayment;
    try {
      pendingPayment = payments.firstWhere((p) => p.challanId == widget.challan.id && p.verificationStatus == 'pending');
    } catch (_) {
      pendingPayment = null;
    }

    final title = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.challan.title,
          style: TextStyle(color: t.text, fontWeight: FontWeight.w600),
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
    );

    // The balance, not the face amount — this is the number the family has to
    // act on.
    final amount = Text(
      formatPkr(
        widget.challan.isSettled
            ? widget.challan.payable
            : widget.challan.balance,
      ),
      style: TextStyle(color: t.text, fontWeight: FontWeight.w600),
    );

    final badge = pendingPayment != null
        ? const StatusBadge('PENDING VERIFICATION', tone: BadgeTone.warning)
        : StatusBadge.forStatus(widget.challan.settlementStatus);

    final Widget? payAction = pendingPayment != null
        ? OutlinedButton.icon(
            onPressed: () {
              showDialog<void>(
                context: context,
                builder: (_) => _ViewScreenshotDialog(payment: pendingPayment!),
              );
            },
            icon: const Icon(Icons.image_rounded, size: 16),
            label: const Text('View Proof'),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              textStyle: const TextStyle(fontSize: 12),
            ),
          )
        : (!widget.challan.isSettled &&
              widget.challan.status != FeeStatus.carriedOver)
        ? FilledButton.tonal(
            onPressed: () {
              showDialog<void>(
                context: context,
                builder: (_) => _UploadReceiptDialog(challan: widget.challan),
              );
            },
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              textStyle: const TextStyle(fontSize: 12),
            ),
            child: const Text('Pay Online'),
          )
        : null;

    // Its own button rather than a bare label, so it stays a real tap target
    // when the card stacks and the whole-card InkWell is no longer under it.
    final viewChallan = TextButton(
      onPressed: () => _openChallan(context),
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        visualDensity: VisualDensity.compact,
        foregroundColor: t.text,
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'View Challan',
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          ),
          Icon(Icons.chevron_right_rounded),
        ],
      ),
    );

    // Quick download — no need to open the view page first.
    final download = studentAsync.when(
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
      // Keep the control's footprint and explain why it is off, instead of
      // having the download button vanish without a word.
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
              onPressed: _download,
            ),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppCard(
        // As one flat Row this overflowed by 141px at a 400px viewport, which
        // pushed "View Challan" off the right edge — it rendered, but no tap
        // could ever reach it. Below [_stackBelow] the same pieces stack.
        child: LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth >= _stackBelow) {
              return InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => _openChallan(context),
                child: Row(
                  children: [
                    Expanded(child: title),
                    amount,
                    const SizedBox(width: 12),
                    badge,
                    const SizedBox(width: 12),
                    if (payAction != null) ...[
                      payAction,
                      const SizedBox(width: 8),
                    ],
                    viewChallan,
                    const SizedBox(width: 4),
                    download,
                  ],
                ),
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: title),
                    const SizedBox(width: 12),
                    amount,
                  ],
                ),
                const SizedBox(height: 10),
                // Wrap, not Row: the badge text is long enough on its own to
                // fill a 360px phone.
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    badge,
                    ?payAction,
                    viewChallan,
                    download,
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _UploadReceiptDialog extends ConsumerStatefulWidget {
  const _UploadReceiptDialog({required this.challan});
  final FeeChallan challan;

  @override
  ConsumerState<_UploadReceiptDialog> createState() => _UploadReceiptDialogState();
}

class _UploadReceiptDialogState extends ConsumerState<_UploadReceiptDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _amountController = TextEditingController(text: widget.challan.balance.toStringAsFixed(0));
  final _txnController = TextEditingController();
  final _noteController = TextEditingController();
  String _method = 'Bank Transfer';
  PaymentProof? _proof;
  bool _submitting = false;

  @override
  void dispose() {
    _amountController.dispose();
    _txnController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    // A second tap while the first submit is still in flight would upload the
    // screenshot twice and record the payment twice.
    if (_submitting) return;
    if (!_formKey.currentState!.validate()) return;
    final proof = _proof;
    if (proof == null) {
      AppSnackbar.warning(context, 'Please attach a payment proof screenshot.');
      return;
    }
    setState(() => _submitting = true);
    try {
      final amount = double.tryParse(_amountController.text) ?? 0;
      // Storage first, on purpose: if the upload fails the exception lands
      // here and no payment row is ever created, so a challan can never end up
      // with a receipt whose proof does not exist.
      final path = await uploadPaymentProof(
        client: ref.read(supabaseClientProvider),
        challanId: widget.challan.id,
        proof: proof,
      );
      final payment = await ref.read(challanControllerProvider.notifier).recordPayment(
        challanId: widget.challan.id,
        amount: amount,
        method: _method,
        note: 'Txn Ref: ${_txnController.text.trim()}. ${_noteController.text.trim()}',
        proofImageUrl: path,
      );
      if (!mounted) return;
      AppSnackbar.success(context, 'Payment proof submitted! Receipt: ${payment.receiptNo}. Pending Principal verification.');
      ref.invalidate(studentFeePaymentsProvider);
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      AppSnackbar.error(context, 'Failed to submit proof: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Dialog(
      backgroundColor: t.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(t.radiusLg)),
      child: Container(
        width: responsiveDialogWidth(context, 500),
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Expanded, or the title plus the close button is wider
                    // than the dialog on a phone.
                    Expanded(
                      child: Text(
                        'Pay Online / Upload Proof',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: t.text),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const Divider(height: 20),
                Text(
                  'Submit bank transfer or mobile wallet screenshot to clear your dues.',
                  style: TextStyle(fontSize: 13, color: t.gray),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _method,
                  decoration: const InputDecoration(labelText: 'Payment Method', isDense: true),
                  items: const [
                    DropdownMenuItem(value: 'Bank Transfer', child: Text('Bank Transfer')),
                    DropdownMenuItem(value: 'EasyPaisa / JazzCash', child: Text('EasyPaisa / JazzCash')),
                    DropdownMenuItem(value: 'Online Transfer', child: Text('Online Transfer')),
                  ],
                  onChanged: (v) {
                    if (v != null) {
                      setState(() => _method = v);
                    }
                  },
                ),
                const SizedBox(height: 12),
                AppTextField(
                  label: 'Amount Paid (PKR)',
                  controller: _amountController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  validator: (v) {
                    final n = double.tryParse(v.trim());
                    if (n == null || n <= 0) return 'Enter a valid amount';
                    if (n > widget.challan.balance) return 'Amount cannot exceed balance ${widget.challan.balance}';
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                AppTextField(
                  label: 'Transaction ID / Reference',
                  controller: _txnController,
                  hintText: 'e.g. 8092174921',
                  validator: (v) => v.trim().isEmpty ? 'Required for verification' : null,
                ),
                const SizedBox(height: 12),
                AppTextField(
                  label: 'Notes (optional)',
                  controller: _noteController,
                  hintText: 'e.g. Paid from Father\'s account',
                ),
                const SizedBox(height: 16),
                // Pick → preview → replace/remove, through the same control
                // the counter's Receive Payment page uses.
                PaymentProofField(
                  proof: _proof,
                  enabled: !_submitting,
                  emptyHint: 'Attach your bank transfer or wallet screenshot.',
                  attachedHint: 'Ready to submit for verification.',
                  onChanged: (proof) => setState(() => _proof = proof),
                ),
                const SizedBox(height: 20),
                // Wrap, not Row — the same footer pattern the Receive Payment
                // page uses. As a Row this overflowed by 161px on a phone,
                // pushing "Submit Payment Proof" off the dialog.
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    OutlinedButton(
                      onPressed: _submitting ? null : () => Navigator.of(context).pop(),
                      child: const Text('Cancel'),
                    ),
                    AppButton(
                      onPressed: _submitting ? null : _submit,
                      icon: Icons.upload_rounded,
                      label: _submitting ? 'Submitting...' : 'Submit Payment Proof',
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
}

class _ViewScreenshotDialog extends StatelessWidget {
  const _ViewScreenshotDialog({required this.payment});
  final FeePayment payment;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Dialog(
      backgroundColor: t.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(t.radiusLg)),
      child: Container(
        width: responsiveDialogWidth(context, 480),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Payment Proof Screenshot',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: t.text),
                    ),
                    Text(
                      'Receipt: ${payment.receiptNo}',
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
              height: 260,
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.black12,
                borderRadius: BorderRadius.circular(t.radiusSm),
                border: Border.all(color: t.border),
              ),
              clipBehavior: Clip.antiAlias,
              child: payment.proofImageUrl == null || payment.proofImageUrl!.isEmpty
                  ? const Center(child: Text('No image attached'))
                  : _PrivateProofImage(path: payment.proofImageUrl!),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                StatusBadge(
                  payment.verificationStatus.toUpperCase(),
                  tone: payment.verificationStatus == 'verified'
                      ? BadgeTone.success
                      : (payment.verificationStatus == 'rejected' ? BadgeTone.danger : BadgeTone.warning),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Close'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PrivateProofImage extends ConsumerWidget {
  const _PrivateProofImage({required this.path});
  final String path;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final future = paymentProofUrl(ref.read(supabaseClientProvider), path);
    return FutureBuilder<String>(
      future: future,
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        return Image.network(snapshot.data!, fit: BoxFit.contain);
      },
    );
  }
}
