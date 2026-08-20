/// Add Fee Plan (spec: Students → Add Student Fee) — a drill-down that walks
/// Department → Section → Students, then lets an admin add/edit a student's fee
/// plan or open a fee-focused detail view (complete fee plan, scholarship, fee
/// summary, installments, payment status). Reuses the persisted student / fee-
/// plan / scholarship / challan repositories, so everything shown is durable.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../finance/domain/entities/fee_challan.dart';
import '../../../finance/domain/entities/fee_plan.dart';
import '../../../finance/domain/entities/finance_refs.dart';
import '../../../finance/domain/entities/scholarship.dart';
import '../../../finance/presentation/controllers/finance_providers.dart';
import '../../../../core/utils/money_format.dart';
import '../../../finance/presentation/widgets/fee_plan_forms.dart';
import '../../data/repositories/mock/mock_student_data.dart' show StudentStatus;
import '../../domain/entities/student.dart';
import '../controllers/student_providers.dart';

class AddFeePlanPage extends ConsumerStatefulWidget {
  const AddFeePlanPage({super.key});

  @override
  ConsumerState<AddFeePlanPage> createState() => _AddFeePlanPageState();
}

class _AddFeePlanPageState extends ConsumerState<AddFeePlanPage> {
  String? _department; // sectionName
  String? _section; // className

  @override
  Widget build(BuildContext context) {
    final students = ref.watch(studentsProvider);
    return PageScaffold(
      title: 'Add Fee Plan',
      subtitle: 'Select a department, then a section, to manage student fees.',
      child: AsyncView<List<Student>>(
        value: students,
        refresh: studentsProvider,
        emptyIcon: Icons.payments_rounded,
        emptyTitle: 'No students',
        builder: (all) {
          final active = all
              .where((s) => s.status == StudentStatus.active)
              .toList();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Breadcrumb(
                department: _department,
                section: _section,
                onReset: () => setState(() {
                  _department = null;
                  _section = null;
                }),
                onDepartment: () => setState(() => _section = null),
              ),
              const SizedBox(height: 16),
              if (_department == null)
                _pickTiles(
                  context,
                  values: _distinct(
                    active
                        .map((s) => s.sectionName)
                        // "9th A" was entered as a standalone department;
                        // it belongs beneath Grade 9 as a section instead.
                        .where((value) => value?.trim().toLowerCase() != '9th a'),
                  ),
                  onTap: (v) => setState(() => _department = v),
                  icon: Icons.account_tree_rounded,
                )
              else if (_section == null)
                _pickTiles(
                  context,
                  values: _distinct(
                    active
                        .where((s) => s.sectionName == _department)
                        .map((s) => s.className),
                  ),
                  onTap: (v) => setState(() => _section = v),
                  icon: Icons.class_rounded,
                )
              else
                _StudentTable(
                  students: active
                      .where(
                        (s) =>
                            s.sectionName == _department &&
                            s.className == _section,
                      )
                      .toList(),
                ),
            ],
          );
        },
      ),
    );
  }

  List<String> _distinct(Iterable<String?> values) {
    final set = values.whereType<String>().where((v) => v.isNotEmpty).toSet();
    final list = set.toList()..sort(_compareAcademicNames);
    return list;
  }

  int _compareAcademicNames(String a, String b) {
    final aNumber = _academicNumber(a);
    final bNumber = _academicNumber(b);
    if (aNumber != null && bNumber != null && aNumber != bNumber) {
      return aNumber.compareTo(bNumber);
    }
    if (aNumber != null && bNumber == null) return -1;
    if (aNumber == null && bNumber != null) return 1;
    return a.compareTo(b);
  }

  int? _academicNumber(String value) =>
      int.tryParse(RegExp(r'\d+').firstMatch(value)?.group(0) ?? '');

  /// The picker tiles for one level. The trail above them already names the
  /// level, so these carry no heading of their own — it repeated the crumb
  /// word for word ("Departments" twice, one under the other).
  Widget _pickTiles(
    BuildContext context, {
    required List<String> values,
    required ValueChanged<String> onTap,
    required IconData icon,
  }) {
    final t = Theme.of(context).extension<AppTokens>()!;
    if (values.isEmpty) {
      return const EmptyState(
        icon: Icons.inbox_rounded,
        title: 'Nothing to show here',
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final v in values)
              InkWell(
                onTap: () => onTap(v),
                borderRadius: BorderRadius.circular(t.radius),
                child: Container(
                  width: 200,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: t.surface,
                    border: Border.all(color: t.border),
                    borderRadius: BorderRadius.circular(t.radius),
                    boxShadow: t.shadow,
                  ),
                  child: Row(
                    children: [
                      Icon(icon, color: t.royal),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          v,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      Icon(Icons.chevron_right_rounded, color: t.gray),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _Breadcrumb extends StatelessWidget {
  const _Breadcrumb({
    required this.department,
    required this.section,
    required this.onReset,
    required this.onDepartment,
  });

  final String? department;
  final String? section;
  final VoidCallback onReset;
  final VoidCallback onDepartment;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    Widget crumb(String label, VoidCallback? onTap) => InkWell(
      onTap: onTap,
      child: Text(
        label,
        style: TextStyle(
          color: onTap == null ? t.text : t.royal,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
    return Row(
      children: [
        crumb('Departments', department == null ? null : onReset),
        if (department != null) ...[
          Icon(Icons.chevron_right_rounded, size: 18, color: t.gray),
          crumb(department!, section == null ? null : onDepartment),
        ],
        if (section != null) ...[
          Icon(Icons.chevron_right_rounded, size: 18, color: t.gray),
          crumb(section!, null),
        ],
      ],
    );
  }
}

class _StudentTable extends ConsumerWidget {
  const _StudentTable({required this.students});

  final List<Student> students;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (students.isEmpty) {
      return const EmptyState(
        icon: Icons.people_outline_rounded,
        title: 'No students in this section',
      );
    }
    return AppDataTable<Student>(
      rows: students,
      columns: [
        AppColumn(
          label: 'Student Name',
          cell: (s) => NameCell(
            s.fullName,
            subtitle: s.rollNumber,
            icon: Icons.person_rounded,
          ),
        ),
        AppColumn(label: 'Class', cell: (s) => TagCell(s.className ?? '')),
        AppColumn(label: 'Father Name', cell: (s) => ValueCell(s.fatherName)),
        // Two labelled buttons per row cost more width than the four data
        // columns combined. "Add Fee Plan" is what the page is for, so it
        // keeps its label; the detail view becomes an icon action.
        AppColumn(
          label: '',
          cell: (s) => Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextButton(
                onPressed: () async {
                  await showStudentPlanForm(
                    context,
                    forStudent: StudentRef(
                      id: s.id,
                      name: s.fullName,
                      className: s.className ?? '—',
                    ),
                  );
                },
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  minimumSize: const Size(0, 32),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text('Add Fee Plan'),
              ),
              RowActions([
                RowAction(
                  icon: Icons.visibility_rounded,
                  tooltip: 'View student details',
                  onPressed: () => _showFeeDetails(context, ref, s),
                ),
              ]),
            ],
          ),
        ),
      ],
    );
  }
}

/// A fee-focused detail view: complete fee plan, scholarship, fee summary,
/// installments and payment status — all read from the persisted repositories.
Future<void> _showFeeDetails(
  BuildContext context,
  WidgetRef ref,
  Student s,
) async {
  final plansRes = await ref
      .read(feePlanRepositoryProvider)
      .fetchStudentPlans();
  final schRes = await ref
      .read(scholarshipRepositoryProvider)
      .fetchScholarships();
  final chalRes = await ref.read(challanRepositoryProvider).fetchChallans();
  if (!context.mounted) return;

  final plan = plansRes.fold(
    (_) => null,
    (list) => list.cast<FeePlan?>().firstWhere(
      (p) => p?.studentId == s.id,
      orElse: () => null,
    ),
  );
  final scholarship = schRes.fold(
    (_) => null,
    (list) => list.cast<Scholarship?>().firstWhere(
      (x) => x?.studentId == s.id,
      orElse: () => null,
    ),
  );
  final challans = chalRes.fold(
    (_) => <FeeChallan>[],
    (list) => list.where((c) => c.studentId == s.id).toList(),
  );

  final paid = challans.where((c) => c.status == FeeStatus.paid).length;
  final paymentStatus = challans.isEmpty
      ? 'No challans issued'
      : (paid == challans.length
            ? 'Fully Paid'
            : '$paid of ${challans.length} installments paid');

  double discount = 0;
  if (plan != null && scholarship?.percentage != null) {
    final base = switch (scholarship!.scope) {
      ScholarshipScope.tuitionOnly => plan.tuition,
      ScholarshipScope.admissionOnly => plan.admission,
      ScholarshipScope.both => plan.tuition + plan.admission,
    };
    discount = base * scholarship.percentage! / 100;
  } else if (scholarship?.amount != null) {
    discount = scholarship!.amount!;
  }

  // A page, not a modal — matching the Add Fee Plan action beside it and the
  // read-only detail views the Staff module already uses.
  await Navigator.of(context).push<void>(
    appPageRoute((context) {
      final t = Theme.of(context).extension<AppTokens>()!;
      return Scaffold(
        backgroundColor: t.bg,
        body: SafeArea(
          child: PageScaffold(
            title: '${s.fullName} — Fee Details',
            subtitle: '${s.className ?? "—"} · Roll ${s.rollNumber ?? "—"}',
            icon: Icons.payments_rounded,
            action: AppButton(
              label: 'Close',
              variant: AppButtonVariant.text,
              onPressed: () => Navigator.of(context).pop(),
            ),
            child: AppCard(
              child: _FeeDetailsBody(
                plan: plan,
                scholarship: scholarship,
                discount: discount,
                paymentStatus: paymentStatus,
              ),
            ),
          ),
        ),
      );
    }),
  );
}

class _FeeDetailsBody extends StatelessWidget {
  const _FeeDetailsBody({
    required this.plan,
    required this.scholarship,
    required this.discount,
    required this.paymentStatus,
  });

  final FeePlan? plan;
  final Scholarship? scholarship;
  final double discount;
  final String paymentStatus;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final total = plan?.baseTotal ?? 0;

    Widget section(String title) => Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 6),
      child: Text(
        title,
        style: TextStyle(fontWeight: FontWeight.w700, color: t.text),
      ),
    );
    Widget kv(String k, String v, {bool strong = false}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(k, style: TextStyle(color: t.gray, fontSize: 13)),
          Text(
            v,
            style: TextStyle(
              fontWeight: strong ? FontWeight.w800 : FontWeight.w600,
              color: strong ? t.royal : t.text,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        section('Complete Fee Plan'),
        if (plan == null)
          Text('No fee plan yet.', style: TextStyle(color: t.gray))
        else ...[
          kv('Admission Fee', formatPkr(plan!.admission)),
          kv('Annual Fee', formatPkr(plan!.annual)),
          kv('Security Fee', formatPkr(plan!.security)),
          kv('Tuition Fee', formatPkr(plan!.tuition)),
          kv('Lab Fee', formatPkr(plan!.lab)),
          kv('Sport Fee', formatPkr(plan!.sport)),
          kv('Exam Fee', formatPkr(plan!.exam)),
          kv('Other Fee', formatPkr(plan!.other)),
        ],
        section('Scholarship Details'),
        if (scholarship == null)
          Text('No scholarship.', style: TextStyle(color: t.gray))
        else ...[
          kv('Type', scholarship!.type.label),
          kv('On', scholarship!.scope.label),
          kv(
            'Value',
            scholarship!.percentage != null
                ? '${scholarship!.percentage!.toStringAsFixed(0)}%'
                : formatPkr(scholarship!.amount ?? 0),
          ),
          kv('Status', scholarship!.status),
        ],
        section('Fee Summary'),
        kv('Total Fee', formatPkr(total)),
        kv('Discount', '- ${formatPkr(discount)}'),
        kv('Net Payable', formatPkr(total - discount), strong: true),
        section('Installments'),
        kv('Number of Installments', '${plan?.installments ?? '—'}'),
        section('Payment Status'),
        kv('Status', paymentStatus),
      ],
    );
  }
}
