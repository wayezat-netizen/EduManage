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

import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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
              if (pendingPayment != null)
                const StatusBadge('PENDING VERIFICATION', tone: BadgeTone.warning)
              else
                StatusBadge.forStatus(widget.challan.settlementStatus),
              const SizedBox(width: 12),

              if (pendingPayment != null)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: OutlinedButton.icon(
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
                  ),
                )
              else if (!widget.challan.isSettled && widget.challan.status != FeeStatus.carriedOver)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilledButton.tonal(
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
                  ),
                ),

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
                        onPressed: _download,
                      ),
              ),
            ],
          ),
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
  final _picker = ImagePicker();
  XFile? _proofFile;
  bool _submitting = false;

  @override
  void dispose() {
    _amountController.dispose();
    _txnController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_proofFile == null) {
      AppSnackbar.warning(context, 'Please attach a payment proof screenshot.');
      return;
    }
    setState(() => _submitting = true);
    try {
      final amount = double.tryParse(_amountController.text) ?? 0;
      final client = ref.read(supabaseClientProvider);
      final userId = client.auth.currentUser?.id;
      if (userId == null) throw StateError('Your session has expired. Please sign in again.');
      final proof = _proofFile!;
      final path = '$userId/${widget.challan.id}/${DateTime.now().millisecondsSinceEpoch}_${proof.name}';
      await client.storage.from('payment-proofs').uploadBinary(
            path,
            await proof.readAsBytes(),
            fileOptions: FileOptions(contentType: proof.mimeType),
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

  Future<void> _pickProof() async {
    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 2000,
      imageQuality: 85,
    );
    if (file != null && mounted) setState(() => _proofFile = file);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Dialog(
      backgroundColor: t.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(t.radiusLg)),
      child: Container(
        width: 500,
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
                    Text(
                      'Pay Online / Upload Proof',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: t.text),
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
                // Screenshot upload preview box
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: t.bg,
                    borderRadius: BorderRadius.circular(t.radiusSm),
                    border: Border.all(color: t.border),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Icon(
                            _proofFile != null ? Icons.image_rounded : Icons.add_photo_alternate_rounded,
                            color: _proofFile != null ? t.green : t.gray,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _proofFile != null ? _proofFile!.name : 'No screenshot attached',
                              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: t.text),
                            ),
                          ),
                          OutlinedButton(
                            onPressed: _proofFile == null
                                ? _pickProof
                                : () => setState(() => _proofFile = null),
                            child: Text(_proofFile != null ? 'Remove' : 'Browse Screenshot'),
                          ),
                        ],
                      ),
                      if (_proofFile != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          height: 180,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(t.radiusSm),
                            border: Border.all(color: t.border),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: FutureBuilder<Uint8List>(
                            future: _proofFile!.readAsBytes(),
                            builder: (context, snapshot) => snapshot.hasData
                                ? Image.memory(snapshot.data!, fit: BoxFit.contain)
                                : const Center(child: CircularProgressIndicator()),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton(
                      onPressed: _submitting ? null : () => Navigator.of(context).pop(),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 12),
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
        width: 480,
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
    final future = path.startsWith('http')
        ? Future<String>.value(path)
        : ref.read(supabaseClientProvider).storage.from('payment-proofs').createSignedUrl(path, 300);
    return FutureBuilder<String>(
      future: future,
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        return Image.network(snapshot.data!, fit: BoxFit.contain);
      },
    );
  }
}
