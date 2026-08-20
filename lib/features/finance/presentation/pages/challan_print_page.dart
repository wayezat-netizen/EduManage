/// Bulk / single challan print preview — reuses the same code-drawn
/// [ChallanCard] shown on the normal view page, and the same [printChallans]
/// PDF builder, so there is exactly one challan design in the app.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/fee_challan.dart';
import '../challan_pdf.dart' show printChallans, downloadChallanPdf;
import '../controllers/fee_voucher_providers.dart';
import '../controllers/challan_controller.dart';
import 'challan_view_page.dart' show ChallanCard;

class ChallanPrintPage extends ConsumerWidget {
  const ChallanPrintPage({super.key, this.challanId, this.className});

  final String? challanId;
  final String? className;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = Theme.of(context).extension<AppTokens>()!;
    final state = ref.watch(challanControllerProvider);
    return Scaffold(
      backgroundColor: tokens.bg,
      appBar: AppBar(
        title: Text(className == null ? 'Print Challan' : 'Class Challans'),
        actions: [
          state.whenOrNull(
                data: (all) {
                  final challans = _select(all);
                  return IconButton(
                    tooltip: 'Print',
                    icon: const Icon(Icons.print_rounded),
                    onPressed: challans.isEmpty
                        ? null
                        : () => guardedAction(
                              context,
                              () async => printChallans(
                                await resolveVouchers(ref, challans),
                              ),
                              failureMessage: "Could not print",
                            ),
                  );
                },
              ) ??
              const SizedBox.shrink(),
          const SizedBox(width: 8),
        ],
      ),
      body: state.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(child: Text('Could not load challan: $error')),
        data: (all) {
          final challans = _select(all);
          if (challans.isEmpty) {
            return const EmptyState(
              icon: Icons.receipt_long_outlined,
              title: 'Challan not found',
              message: 'Return to Fee Challans and select a valid challan to print.',
            );
          }
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        className == null
                            ? 'Challan for ${challans.first.studentName}'
                            : '${challans.length} challans for $className',
                        style: TextStyle(color: tokens.gray),
                      ),
                    ),
                    // Download saves the same three-copy sheet the Print button
                    // sends to the printer, through the platform share sheet.
                    OutlinedButton.icon(
                      onPressed: () => guardedAction(
                        context,
                        () async {
                          final vouchers = await resolveVouchers(ref, challans);
                          if (!context.mounted) return;
                          await downloadChallanPdf(
                            context: context,
                            voucher: vouchers.first,
                          );
                        },
                        failureMessage: 'Could not download',
                      ),
                      icon: const Icon(Icons.download_rounded),
                      label: const Text('Download'),
                    ),
                    const SizedBox(width: 10),
                    FilledButton.icon(
                      onPressed: () => guardedAction(
                              context,
                              () async => printChallans(
                                await resolveVouchers(ref, challans),
                              ),
                              failureMessage: "Could not print",
                            ),
                      icon: const Icon(Icons.print_rounded),
                      label: const Text('Print'),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
                  itemCount: challans.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 24),
                  itemBuilder: (_, index) => Center(
                    child: _VoucherPreview(challan: challans[index]),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  List<FeeChallan> _select(List<FeeChallan> all) {
    if (className != null) return all.where((c) => c.className == className).toList();
    if (challanId != null) return all.where((c) => c.id == challanId).toList();
    return all.take(1).toList();
  }
}
/// One voucher in the print list. Resolves its own fee-plan breakdown so the
/// preview matches the PDF exactly.
class _VoucherPreview extends ConsumerWidget {
  const _VoucherPreview({required this.challan});

  final FeeChallan challan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final voucherAsync = ref.watch(feeVoucherProvider(challan));
    return voucherAsync.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (error, _) => Padding(
        padding: const EdgeInsets.all(24),
        child: Text('Could not build the voucher: $error'),
      ),
      data: (voucher) => ChallanCard(voucher: voucher),
    );
  }
}
