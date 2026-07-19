/// Guided Admission workflow (audit §B.2, extended). Walks a pending applicant
/// through four connected steps, each persisted:
///   1. Admission Challan  — professional printable / downloadable payment slip
///   2. Student Approval    — pick Academic Year, approve → creates the Student
///   3. Student Fee Plan     — the eight fee categories + installments (saved,
///                             and installment challans generated)
///   4. Scholarship          — optional %-discount with live calculation
///
/// Reached from the Admission queue's "Process" action with the [Registration]
/// passed via `extra`. Reuses the persisted student / registration / fee-plan /
/// scholarship / challan repositories, so every step survives app restart.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../finance/domain/entities/fee_plan.dart';
import '../../../finance/domain/entities/scholarship.dart';
import '../../../finance/presentation/controllers/finance_providers.dart';
import '../../../finance/presentation/finance_format.dart';
import '../../domain/entities/registration.dart';
import '../../domain/entities/student.dart';
import '../controllers/student_providers.dart';
import '../widgets/admission_challan.dart';

const _schoolId = 'demo-school';
const _schoolName = 'EduManage School';
const _campus = 'Main Campus';

class AdmissionFlowPage extends ConsumerStatefulWidget {
  const AdmissionFlowPage({super.key, required this.registration});

  final Registration registration;

  @override
  ConsumerState<AdmissionFlowPage> createState() => _AdmissionFlowPageState();
}

class _AdmissionFlowPageState extends ConsumerState<AdmissionFlowPage> {
  static const _steps = [
    'Admission Challan',
    'Student Approval',
    'Student Fee Plan',
    'Scholarship',
  ];

  int _step = 0;
  bool _busy = false;
  bool _done = false;

  // Step 1 — challan
  AdmissionChallanData? _challan;

  // Step 2 — approval
  late String _academicYear;
  Student? _student; // created on approval

  // Step 3 — fee plan
  final _feeControllers = FeeCategoryControllers();
  final _installments = TextEditingController(text: '3');
  final _feeFormKey = GlobalKey<FormState>();
  FeePlan? _savedPlan;

  // Step 4 — scholarship
  ScholarshipType _schType = ScholarshipType.needBased;
  ScholarshipScope _schScope = ScholarshipScope.tuitionOnly;
  final _schPercent = TextEditingController(text: '25');
  _SchCalc? _schCalc;

  List<String> get _years {
    final y = DateTime.now().year;
    return [for (var i = -1; i <= 2; i++) '${y + i}-${y + i + 1}'];
  }

  Registration get _reg => widget.registration;
  String get _name => '${_reg.firstName} ${_reg.lastName}';

  @override
  void initState() {
    super.initState();
    _academicYear = _years[1];
  }

  @override
  void dispose() {
    _feeControllers.dispose();
    _installments.dispose();
    _schPercent.dispose();
    super.dispose();
  }

  // ── Data builders ──────────────────────────────────────────────────────────

  Future<void> _buildChallan() async {
    // Try to base the challan on the class fee plan; fall back to defaults.
    final result = await ref.read(feePlanRepositoryProvider).fetchClassPlans();
    final plan = result.fold(
      (_) => null,
      (plans) => plans
          .where((p) => p.className == (_reg.className ?? ''))
          .cast<FeePlan?>()
          .firstWhere((_) => true, orElse: () => null),
    );

    final lines = <ChallanLine>[];
    if (plan != null && plan.baseTotal > 0) {
      void add(String label, double v) {
        if (v > 0) lines.add((label: label, amount: v));
      }

      add('Admission Fee', plan.admission);
      add('Annual Fee', plan.annual);
      add('Security Fee', plan.security);
      add('Tuition Fee (1st month)', plan.tuition);
    }
    if (lines.isEmpty) {
      lines.addAll(const [
        (label: 'Admission Fee', amount: 15000),
        (label: 'Annual Fee', amount: 8000),
        (label: 'Security Fee', amount: 5000),
      ]);
    }

    final now = DateTime.now();
    setState(() {
      _challan = AdmissionChallanData(
        schoolName: _schoolName,
        title: 'Admission Payment Challan',
        issueDate: now,
        dueDate: now.add(const Duration(days: 7)),
        billingMonth: formatDate(now).substring(2),
        studentName: _name,
        rollNumber: _reg.id.toUpperCase().replaceFirst('REG', 'R'),
        registrationNumber: _reg.id.toUpperCase(),
        campus: _campus,
        className: _reg.className ?? '—',
        description: 'New admission processing fee for $_name',
        lines: lines,
        challanNo: 'ADM-${_reg.id.toUpperCase()}',
      );
    });
  }

  // ── Step actions ─────────────────────────────────────────────────────────

  Future<void> _approve() async {
    setState(() => _busy = true);
    try {
      final repo = ref.read(studentRepositoryProvider);
      await ref.read(registrationRepositoryProvider).approve(_reg.id, repo);
      ref.invalidate(registrationsProvider);
      ref.invalidate(studentsProvider);
      // Find the freshly-created student by its registration number.
      final students = await repo.getStudents();
      final created = students.cast<Student?>().firstWhere(
        (s) => s?.registrationNumber == _reg.id.toUpperCase(),
        orElse: () => null,
      );
      if (created == null) {
        if (mounted) AppSnackbar.error(context, 'Could not locate the new student record.');
        return;
      }
      setState(() {
        _student = created;
        _step = 2;
      });
      if (mounted) AppSnackbar.success(context, '$_name admitted.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveFeePlan() async {
    if (!_feeFormKey.currentState!.validate()) return;
    final student = _student!;
    final fees = _feeControllers.read();
    if (fees.baseTotal <= 0) {
      AppSnackbar.error(context, 'Enter at least one fee amount.');
      return;
    }
    final installments = int.tryParse(_installments.text.trim()) ?? 1;
    setState(() => _busy = true);
    try {
      final plan = FeePlan(
        id: '',
        schoolId: _schoolId,
        scope: PlanScope.studentPlan,
        className: student.className ?? _reg.className ?? '—',
        studentId: student.id,
        studentName: student.fullName,
        admission: fees.admission,
        annual: fees.annual,
        security: fees.security,
        tuition: fees.tuition,
        lab: fees.lab,
        sport: fees.sport,
        exam: fees.exam,
        other: fees.other,
        lateFee: fees.lateFee,
        installments: installments.clamp(1, 60),
      );
      final saved = await ref.read(feePlanRepositoryProvider).savePlan(plan);
      await saved.fold(
        (f) async => AppSnackbar.error(context, f.message),
        (p) async {
          _savedPlan = p;
          // Generate the installment challans so the fee schedule persists.
          await ref.read(challanRepositoryProvider).generateInstallmentChallans(p);
          if (mounted) {
            AppSnackbar.success(context, 'Fee plan saved ($installments installments).');
            setState(() => _step = 3);
          }
        },
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _calculateScholarship() {
    final pct = double.tryParse(_schPercent.text.trim());
    if (pct == null || pct <= 0 || pct > 100) {
      AppSnackbar.error(context, 'Enter a valid percentage (1–100).');
      return;
    }
    final plan = _savedPlan!;
    final base = switch (_schScope) {
      ScholarshipScope.tuitionOnly => plan.tuition,
      ScholarshipScope.admissionOnly => plan.admission,
      ScholarshipScope.both => plan.tuition + plan.admission,
    };
    final discount = base * pct / 100;
    setState(() {
      _schCalc = _SchCalc(
        totalFee: plan.baseTotal,
        discount: discount,
        netPayable: plan.baseTotal - discount,
        percent: pct,
      );
    });
  }

  Future<void> _approveScholarship() async {
    final student = _student!;
    final calc = _schCalc!;
    setState(() => _busy = true);
    try {
      final scholarship = Scholarship(
        id: '',
        schoolId: _schoolId,
        studentId: student.id,
        studentName: student.fullName,
        className: student.className ?? _reg.className ?? '—',
        type: _schType,
        scope: _schScope,
        percentage: calc.percent,
        status: ScholarshipStatus.approved,
        awardedDate: DateTime.now(),
      );
      final res = await ref.read(scholarshipRepositoryProvider).award(scholarship);
      await res.fold(
        (f) async => AppSnackbar.error(context, f.message),
        (_) async {
          if (mounted) {
            AppSnackbar.success(context, 'Scholarship approved & saved.');
            setState(() => _done = true);
          }
        },
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _skipScholarship() => setState(() => _done = true);

  // ── Build ───────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return PageScaffold(
      title: 'Admission — $_name',
      subtitle: 'Challan → Approval → Fee Plan → Scholarship',
      child: _done
          ? _DonePanel(name: _name)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Stepper(steps: _steps, current: _step),
                const SizedBox(height: 20),
                switch (_step) {
                  0 => _challanStep(),
                  1 => _approvalStep(),
                  2 => _feePlanStep(),
                  _ => _scholarshipStep(),
                },
              ],
            ),
    );
  }

  // Step 1
  Widget _challanStep() {
    if (_challan == null) {
      _buildChallan();
      return const Center(child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator()));
    }
    final data = _challan!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(child: AdmissionChallanCard(data: data)),
        const SizedBox(height: 20),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            AppButton(
              label: 'Print Challan',
              icon: Icons.print_rounded,
              variant: AppButtonVariant.ghost,
              onPressed: () => printChallan(data),
            ),
            AppButton(
              label: 'Download PDF',
              icon: Icons.download_rounded,
              variant: AppButtonVariant.ghost,
              onPressed: () => downloadChallan(data),
            ),
            AppButton(
              label: 'Continue',
              icon: Icons.arrow_forward_rounded,
              onPressed: () => setState(() => _step = 1),
            ),
          ],
        ),
      ],
    );
  }

  // Step 2
  Widget _approvalStep() {
    return _StepCard(
      title: 'Student Approval',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Approving creates the permanent student record for $_name.'),
          const SizedBox(height: 16),
          SizedBox(
            width: 280,
            child: DropdownButtonFormField<String>(
              initialValue: _academicYear,
              decoration: const InputDecoration(
                labelText: 'Academic Year',
                isDense: true,
              ),
              items: [
                for (final y in _years)
                  DropdownMenuItem(value: y, child: Text(y)),
              ],
              onChanged: (v) => setState(() => _academicYear = v!),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              AppButton(
                label: 'Back',
                variant: AppButtonVariant.text,
                onPressed: _busy ? null : () => setState(() => _step = 0),
              ),
              const SizedBox(width: 8),
              AppButton(
                label: 'Approve Student',
                icon: Icons.verified_rounded,
                loading: _busy,
                onPressed: _busy ? null : _approve,
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Step 3
  Widget _feePlanStep() {
    return _StepCard(
      title: 'Student Fee Plan',
      child: Form(
        key: _feeFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FeeCategoryFields(controllers: _feeControllers),
            const SizedBox(height: 16),
            SizedBox(
              width: 200,
              child: AppTextField(
                label: 'Number of Installments',
                controller: _installments,
                keyboardType: TextInputType.number,
                validator: (v) {
                  final n = int.tryParse(v.trim());
                  if (n == null || n < 1 || n > 60) return '1–60';
                  return null;
                },
              ),
            ),
            const SizedBox(height: 20),
            AppButton(
              label: 'Save Fee Plan',
              icon: Icons.save_rounded,
              loading: _busy,
              onPressed: _busy ? null : _saveFeePlan,
            ),
          ],
        ),
      ),
    );
  }

  // Step 4
  Widget _scholarshipStep() {
    final t = Theme.of(context).extension<AppTokens>()!;
    return _StepCard(
      title: 'Scholarship (optional)',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              SizedBox(
                width: 220,
                child: DropdownButtonFormField<ScholarshipType>(
                  initialValue: _schType,
                  decoration: const InputDecoration(
                    labelText: 'Scholarship Type',
                    isDense: true,
                  ),
                  items: [
                    for (final ty in ScholarshipType.values)
                      DropdownMenuItem(value: ty, child: Text(ty.label)),
                  ],
                  onChanged: (v) => setState(() => _schType = v!),
                ),
              ),
              SizedBox(
                width: 220,
                child: DropdownButtonFormField<ScholarshipScope>(
                  initialValue: _schScope,
                  decoration: const InputDecoration(
                    labelText: 'Scholarship On',
                    isDense: true,
                  ),
                  items: [
                    for (final s in ScholarshipScope.values)
                      DropdownMenuItem(value: s, child: Text(s.label)),
                  ],
                  onChanged: (v) => setState(() {
                    _schScope = v!;
                    _schCalc = null;
                  }),
                ),
              ),
              SizedBox(
                width: 160,
                child: AppTextField(
                  label: 'Percentage',
                  controller: _schPercent,
                  keyboardType: TextInputType.number,
                  suffixText: '%',
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_schCalc != null) _schSummary(t, _schCalc!),
          const SizedBox(height: 20),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              AppButton(
                label: 'Back',
                variant: AppButtonVariant.text,
                onPressed: _busy ? null : () => setState(() => _step = 2),
              ),
              AppButton(
                label: _schCalc == null ? 'Calculate' : 'Recalculate',
                icon: Icons.calculate_rounded,
                variant: AppButtonVariant.ghost,
                onPressed: _busy ? null : _calculateScholarship,
              ),
              if (_schCalc != null)
                AppButton(
                  label: 'Approve',
                  icon: Icons.check_circle_rounded,
                  loading: _busy,
                  onPressed: _busy ? null : _approveScholarship,
                ),
              AppButton(
                label: 'Skip',
                variant: AppButtonVariant.text,
                onPressed: _busy ? null : _skipScholarship,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _schSummary(AppTokens t, _SchCalc c) {
    Widget row(String k, String v, {bool strong = false}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(k, style: TextStyle(color: t.gray)),
          Text(
            v,
            style: TextStyle(
              fontWeight: strong ? FontWeight.w800 : FontWeight.w600,
              color: strong ? t.royal : t.text,
            ),
          ),
        ],
      ),
    );
    return Container(
      width: 340,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: t.blueLt,
        borderRadius: BorderRadius.circular(t.radiusSm),
        border: Border.all(color: t.border),
      ),
      child: Column(
        children: [
          row('Scholarship Type', _schType.label),
          row('Scholarship On', _schScope.label),
          row('Scholarship %', '${c.percent.toStringAsFixed(0)}%'),
          const Divider(),
          row('Total Fee', formatPkr(c.totalFee)),
          row('Discount Amount', '- ${formatPkr(c.discount)}'),
          row('Net Payable', formatPkr(c.netPayable), strong: true),
        ],
      ),
    );
  }
}

class _SchCalc {
  const _SchCalc({
    required this.totalFee,
    required this.discount,
    required this.netPayable,
    required this.percent,
  });
  final double totalFee;
  final double discount;
  final double netPayable;
  final double percent;
}

// ── Shared step chrome ──────────────────────────────────────────────────────

class _Stepper extends StatelessWidget {
  const _Stepper({required this.steps, required this.current});
  final List<String> steps;
  final int current;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < steps.length; i++) ...[
            _StepDot(index: i, label: steps[i], current: current, t: t),
            if (i < steps.length - 1)
              Container(
                width: 32,
                height: 2,
                margin: const EdgeInsets.symmetric(horizontal: 8),
                color: i < current ? t.royal : t.border,
              ),
          ],
        ],
      ),
    );
  }
}

class _StepDot extends StatelessWidget {
  const _StepDot({
    required this.index,
    required this.label,
    required this.current,
    required this.t,
  });
  final int index;
  final String label;
  final int current;
  final AppTokens t;

  @override
  Widget build(BuildContext context) {
    final done = index < current;
    final active = index == current;
    final color = done || active ? t.royal : t.gray;
    return Row(
      children: [
        Container(
          width: 26,
          height: 26,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: active ? t.royal : (done ? t.royal.withValues(alpha: 0.15) : t.bg2),
            border: Border.all(color: color),
          ),
          child: done
              ? Icon(Icons.check_rounded, size: 15, color: t.royal)
              : Text(
                  '${index + 1}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: active ? Colors.white : color,
                  ),
                ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: active ? FontWeight.w700 : FontWeight.w500,
            color: active ? t.text : t.gray,
          ),
        ),
      ],
    );
  }
}

class _StepCard extends StatelessWidget {
  const _StepCard({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(maxWidth: 720),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: t.surface,
        border: Border.all(color: t.border),
        borderRadius: BorderRadius.circular(t.radius),
        boxShadow: t.shadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: t.text,
            ),
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

class _DonePanel extends StatelessWidget {
  const _DonePanel({required this.name});
  final String name;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Center(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 480),
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: t.surface,
          border: Border.all(color: t.border),
          borderRadius: BorderRadius.circular(t.radius),
          boxShadow: t.shadow,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.check_circle_rounded, color: t.green, size: 56),
            const SizedBox(height: 16),
            Text(
              'Admission Complete',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: t.text,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '$name has been admitted, the fee plan is saved and challans '
              'generated. All records are stored permanently.',
              textAlign: TextAlign.center,
              style: TextStyle(color: t.gray),
            ),
            const SizedBox(height: 24),
            AppButton(
              label: 'Back to Admission Queue',
              icon: Icons.list_alt_rounded,
              onPressed: () => Navigator.of(context).maybePop(),
            ),
          ],
        ),
      ),
    );
  }
}
