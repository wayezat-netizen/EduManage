/// Resolves a printable [FeeVoucher] for a challan.
///
/// Pulls together the pieces that already exist elsewhere — the student record
/// (Students module), the fee plan the challan was billed from (Fee Plans) and
/// the student's approved scholarship — so the voucher prints the school's real
/// fee structure instead of a breakdown inferred from the challan title.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../students/domain/entities/student.dart';
import '../../../students/presentation/controllers/student_providers.dart'
    as admin;
import '../../domain/entities/fee_challan.dart';
import '../../domain/entities/fee_plan.dart';
import '../../domain/entities/fee_voucher.dart';
import 'finance_providers.dart';

/// The student behind a challan, or null when the roster has no such row.
final voucherStudentProvider = FutureProvider.family<Student?, String>((
  ref,
  studentId,
) async {
  final list = await ref.watch(admin.studentsProvider.future);
  for (final student in list) {
    if (student.id == studentId) return student;
  }
  return null;
});

/// The inputs a voucher is assembled from, fetched once and reused for a whole
/// batch. A missing plan or scholarship is not an error — the voucher falls
/// back to the challan's own line, which is honest about what is known.
class _VoucherInputs {
  const _VoucherInputs({
    required this.students,
    required this.studentPlans,
    required this.classPlans,
  });

  final List<Student> students;
  final List<FeePlan> studentPlans;
  final List<FeePlan> classPlans;

  Student? studentFor(String id) {
    for (final s in students) {
      if (s.id == id) return s;
    }
    return null;
  }
}

Future<T> _orEmpty<T>(Future<T> Function() run, T fallback) async {
  try {
    return await run();
  } catch (_) {
    return fallback;
  }
}

Future<_VoucherInputs> _loadInputs(Ref ref) async => _VoucherInputs(
  students: await _orEmpty(
    () => ref.read(admin.studentsProvider.future),
    const <Student>[],
  ),
  studentPlans: await _orEmpty(
    () => ref.read(studentFeePlansStreamProvider.future),
    const <FeePlan>[],
  ),
  classPlans: await _orEmpty(
    () => ref.read(classFeePlansStreamProvider.future),
    const <FeePlan>[],
  ),
);

Future<FeeVoucher> _assemble(
  Ref ref,
  _VoucherInputs inputs,
  FeeChallan challan,
) async {
  final student = inputs.studentFor(challan.studentId);
  final discount = await _orEmpty(
    () => ref.read(tuitionDiscountProvider(challan.studentId).future),
    0.0,
  );
  return FeeVoucher.from(
    challan: challan,
    plan: resolveVoucherPlan(
      challan: challan,
      studentPlans: inputs.studentPlans,
      classPlans: inputs.classPlans,
    ),
    grNo: student?.registrationNumber,
    fatherName: student?.fatherName,
    sectionName: student?.sectionName,
    rollNo: student?.rollNumber,
    tuitionDiscountPercent: discount,
  );
}

/// One challan's voucher, for a widget to watch. Keyed by the challan itself
/// (a value type), so a challan whose amount or status changed rebuilds.
final feeVoucherProvider = FutureProvider.autoDispose
    .family<FeeVoucher, FeeChallan>((ref, challan) async {
      // Keep the entry alive briefly after the last listener drops, so a
      // rebuild mid-scroll does not re-run the whole fetch.
      final link = ref.keepAlive();
      ref.onDispose(link.close);
      return _assemble(ref, await _loadInputs(ref), challan);
    });

/// Vouchers for a whole batch (class print / bulk print).
///
/// Deliberately *not* built by reading [feeVoucherProvider] per challan: that
/// provider is autoDispose, and reading `.future` on it without a listener can
/// see the entry disposed before the print finishes. This loads the shared
/// inputs once and assembles from them, which is also one round trip instead
/// of one per student.
final feeVoucherBatchProvider = Provider<Future<List<FeeVoucher>> Function(
  List<FeeChallan>,
)>((ref) {
  return (challans) async {
    if (challans.isEmpty) return const [];
    final inputs = await _loadInputs(ref);
    final out = <FeeVoucher>[];
    for (final c in challans) {
      out.add(await _assemble(ref, inputs, c));
    }
    return out;
  };
});

/// Convenience wrapper for widgets: `await resolveVouchers(ref, challans)`.
Future<List<FeeVoucher>> resolveVouchers(
  WidgetRef ref,
  List<FeeChallan> challans,
) => ref.read(feeVoucherBatchProvider)(challans);
