/// Full-page, printable bank challan based on the school-provided artwork.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/fee_challan.dart';
import '../controllers/challan_controller.dart';
import '../../../../core/utils/money_format.dart';

const _challanArtwork = 'assets/images/future_foundation_challan.png';
const _artworkWidth = 1024.0;

/// The breakdown line under the particulars: how the printed total was
/// reached. Silent when there is nothing to explain (no arrears, nothing
/// already paid), so an ordinary monthly challan stays clean.
String _particulars(FeeChallan c) {
  final parts = <String>[
    'Current: ${formatPkr(c.amount)}',
    if (c.arrears > 0) 'Arrears b/f: ${formatPkr(c.arrears)}',
    if (c.received > 0) 'Received: ${formatPkr(c.received)}',
  ];
  return parts.length == 1 ? '' : parts.join('   ·   ');
}
const _artworkHeight = 1536.0;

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
                        : () => _printChallans(challans),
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
                            ? 'Full-size bank challan for ${challans.first.studentName}'
                            : '${challans.length} full-size challans for $className',
                        style: TextStyle(color: tokens.gray),
                      ),
                    ),
                    FilledButton.icon(
                      onPressed: () => _printChallans(challans),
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
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 760),
                      child: _ChallanArtwork(challan: challans[index]),
                    ),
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

class _ChallanArtwork extends StatelessWidget {
  const _ChallanArtwork({required this.challan});

  final FeeChallan challan;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = constraints.maxWidth / _artworkWidth;
        Widget field(double left, double top, String value, {double size = 18, FontWeight weight = FontWeight.w600}) =>
            Positioned(
              left: left * scale,
              top: top * scale,
              child: Text(
                value,
                style: TextStyle(
                  color: const Color(0xff062869),
                  fontFamily: 'Arial',
                  fontSize: size * scale,
                  fontWeight: weight,
                ),
              ),
            );
        return AspectRatio(
          aspectRatio: _artworkWidth / _artworkHeight,
          child: Stack(
            children: [
              const Positioned.fill(
                child: Image(image: AssetImage(_challanArtwork), fit: BoxFit.fill),
              ),
              // These positions are tied to the supplied HBL challan artwork
              // (1024 × 1536). Keep the browser preview and PDF in sync.
              field(242, 426, formatDate(challan.issueDate), size: 14),
              field(782, 426, challan.challanNo ?? challan.id, size: 14),
              field(325, 541, challan.title, size: 15),
              field(325, 601, challan.studentName),
              field(325, 661, 'Class: ${challan.className}', size: 17),
              // Particulars: this period's own fee, then the arrears and any
              // part payment as their own lines — a family handed this slip
              // must be able to see how the total was reached.
              field(325, 721, _particulars(challan), size: 14),
              field(318, 1044, formatPkr(challan.amount), size: 18),
              // Totals are the OUTSTANDING balance, not the face amount:
              // arrears rolled in raise it, a part payment lowers it.
              field(772, 1044, formatPkr(challan.balance), size: 18, weight: FontWeight.w700),
              field(772, 1178, formatPkr(challan.balance), size: 18, weight: FontWeight.w700),
            ],
          ),
        );
      },
    );
  }
}

Future<void> _printChallans(List<FeeChallan> challans) async {
  final bytes = await rootBundle.load(_challanArtwork);
  await Printing.layoutPdf(
    name: 'fee-challans',
    onLayout: (_) async => _buildPdf(bytes.buffer.asUint8List(), challans),
  );
}

Future<Uint8List> _buildPdf(Uint8List artwork, List<FeeChallan> challans) async {
  final document = pw.Document();
  final image = pw.MemoryImage(artwork);
  for (final challan in challans) {
    document.addPage(
      pw.Page(
        pageFormat: const PdfPageFormat(612, 918),
        margin: pw.EdgeInsets.zero,
        build: (_) => pw.Stack(
          children: [
            pw.Positioned.fill(child: pw.Image(image, fit: pw.BoxFit.fill)),
            _pdfField(242, 426, formatDate(challan.issueDate), size: 14),
            _pdfField(782, 426, challan.challanNo ?? challan.id, size: 14),
            _pdfField(325, 541, challan.title, size: 15),
            _pdfField(325, 601, challan.studentName),
            _pdfField(325, 661, 'Class: ${challan.className}', size: 17),
            _pdfField(325, 721, _particulars(challan), size: 14),
            _pdfField(318, 1044, formatPkr(challan.amount), size: 18),
            _pdfField(772, 1044, formatPkr(challan.balance), size: 18),
            _pdfField(772, 1178, formatPkr(challan.balance), size: 18),
          ],
        ),
      ),
    );
  }
  return document.save();
}

pw.Positioned _pdfField(double left, double top, String text, {double size = 18}) =>
    pw.Positioned(
      left: left / _artworkWidth * 612,
      top: top / _artworkHeight * 918,
      child: pw.Text(
        text,
        style: pw.TextStyle(
          color: PdfColor.fromInt(0xff062869),
          fontSize: size / _artworkWidth * 612,
          fontWeight: pw.FontWeight.bold,
        ),
      ),
    );
