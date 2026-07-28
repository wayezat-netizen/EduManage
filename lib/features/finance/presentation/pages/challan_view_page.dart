import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../students/domain/entities/student.dart';
import '../../domain/entities/fee_challan.dart';
import '../challan_pdf.dart';

class ChallanViewPage extends ConsumerWidget {
  const ChallanViewPage({super.key, required this.challan});

  final FeeChallan challan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final studentAsync = ref.watch(studentByIdProvider(challan.studentId));

    return Scaffold(
      appBar: AppBar(title: const Text('Fee Challan')),
      body: SafeArea(
        child: studentAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Center(
            child: Text('Could not load challan: $error'),
          ),
          data: (student) => Padding(
            padding: const EdgeInsets.all(16),
            child: Center(
              child: _ChallanTemplate(challan: challan, student: student),
            ),
          ),
        ),
      ),
    );
  }
}

class _ChallanTemplate extends StatelessWidget {
  const _ChallanTemplate({required this.challan, required this.student});

  final FeeChallan challan;
  final Student? student;

  @override
  Widget build(BuildContext context) {
    final fields = buildChallanFields(challan: challan, student: student);

    return LayoutBuilder(
      builder: (context, constraints) {
        final scaleW = constraints.maxWidth / kChallanImgW;
        final scaleH = constraints.maxHeight / kChallanImgH;
        final fit = scaleW < scaleH ? scaleW : scaleH;

        final width = kChallanImgW * fit;
        final height = kChallanImgH * fit;

        Widget box(ChallanFieldSpec f) {
          return Positioned(
            left: f.left / kChallanImgW * width,
            top: f.top / kChallanImgH * height,
            width: f.w / kChallanImgW * width,
            height: f.h / kChallanImgH * height,
            child: Container(
              // Matches the PDF's maskBackground: covers the template's
              // pre-printed "1000" before drawing the real amount on top,
              // so the preview and the exported PDF always look the same.
              color: f.maskBackground ? Colors.white : null,
              alignment: f.align == TextAlign.center
                  ? Alignment.center
                  : Alignment.centerLeft,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                f.text,
                textAlign: f.align,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: const Color(0xFF1A1A1A),
                  fontWeight: f.bold ? FontWeight.w700 : FontWeight.w600,
                  fontSize: (width / kChallanImgW) * 24 * f.fontScale,
                ),
              ),
            ),
          );
        }

        return SizedBox(
          width: width,
          height: height,
          child: Container(
            decoration: BoxDecoration(
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.15),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Stack(
              children: [
                Image.asset(
                  'assets/images/future_foundation_challan.png',
                  width: width,
                  height: height,
                  fit: BoxFit.fill,
                ),
                ...fields.map(box),
              ],
            ),
          ),
        );
      },
    );
  }
}