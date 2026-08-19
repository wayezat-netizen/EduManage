/// Guided Admission workflow (audit §B.2, extended). Walks a pending applicant
/// through four steps, in the order the money actually resolves:
///   1. Student Fee Plan — the nine fee categories + installments, pre-filled
///                         from the class plan
///   2. Scholarship      — optional %-discount, priced against that plan
///   3. Fee Challan      — the payable slip, which can only be issued once the
///                         plan and any discount are known
///   4. Approval         — pick Academic Year, approve → creates the Student
///                         and commits the plan, challans and scholarship
///
/// Steps 1–3 are drafts held in memory: none of them can be persisted before
/// approval, because every record they produce is keyed by a student id that
/// does not exist until the applicant is approved. Approval is therefore the
/// single commit point — nothing is written for an applicant who is turned
/// away, and nothing that is written can disagree with the challan the
/// guardian was handed.
///
/// Reached from the Admission queue's "Process" action with the [Registration]
/// passed via `extra`. Reuses the persisted student / registration / fee-plan /
/// scholarship / challan repositories, so every committed step survives a
/// restart.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/school_identity.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../finance/domain/entities/fee_plan.dart';
import '../../../finance/domain/entities/scholarship.dart';
import '../../../finance/presentation/controllers/finance_providers.dart';
import '../../../../core/utils/money_format.dart';
import '../../domain/entities/registration.dart';
import '../../domain/entities/student.dart';
import '../controllers/student_providers.dart';
import '../widgets/admission_challan.dart';

const _schoolId = 'demo-school';
const _schoolName = SchoolIdentity.name;
const _campus = 'Main Campus';

class AdmissionFlowPage extends ConsumerStatefulWidget {
  const AdmissionFlowPage({super.key, required this.registration});

  final Registration registration;

  @override
  ConsumerState<AdmissionFlowPage> createState() => _AdmissionFlowPageState();
}

class _AdmissionFlowPageState extends ConsumerState<AdmissionFlowPage> {
  static const _steps = [
    'Fee Plan',
    'Scholarship',
    'Fee Challan',
    'Approval',
  ];

  int _step = 0;
  bool _busy = false;
  bool _done = false;

  // Step 1 — fee plan (draft until approval)
  final _feeControllers = FeeCategoryControllers();
  final _installments = TextEditingController(text: '3');
  final _feeFormKey = GlobalKey<FormState>();
  FeeCategoryData? _draftFees;
  int _draftInstallments = 3;
  bool _prefilling = true;

  // Step 2 — scholarship (draft until approval; null once explicitly skipped).
  // Scope is fixed: a scholarship discounts tuition and nothing else, so there
  // is no choice to offer here.
  static const _schScope = ScholarshipScope.tuitionOnly;
  ScholarshipType _schType = ScholarshipType.needBased;
  final _schPercent = TextEditingController(text: '25');
  _SchCalc? _schCalc;

  // Step 3 — challan, priced from the draft plan less any scholarship
  AdmissionChallanData? _challan;

  // Step 4 — approval
  late String _academicYear;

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
    // The summary panel prices itself off the live inputs, so it has to
    // rebuild on every keystroke rather than only when a step is confirmed.
    _feeControllers.addListener(_onFeesChanged);
    _installments.addListener(_onFeesChanged);
    _prefillFromClassPlan();
  }

  void _onFeesChanged() => setState(() {});

  /// Seed the fee fields from the class's own plan, so the first step opens on
  /// the school's standard fees for this class rather than a blank form.
  Future<void> _prefillFromClassPlan() async {
    FeePlan? plan;
    try {
      final result = await ref.read(feePlanRepositoryProvider).fetchClassPlans();
      plan = result.fold(
        (_) => null,
        (plans) => plans
            .where((p) => p.className == (_reg.className ?? ''))
            .cast<FeePlan?>()
            .firstWhere((_) => true, orElse: () => null),
      );
    } catch (_) {
      // No class plan reachable — open on a blank form rather than trapping
      // the operator on a spinner.
      plan = null;
    }
    if (!mounted) return;
    if (plan != null) {
      _feeControllers.load(
        FeeCategoryData(
          admission: plan.admission,
          annual: plan.annual,
          security: plan.security,
          tuition: plan.tuition,
          lab: plan.lab,
          sport: plan.sport,
          exam: plan.exam,
          other: plan.other,
          lateFee: plan.lateFee,
        ),
      );
      _installments.text = '${plan.installments}';
    }
    setState(() => _prefilling = false);
  }

  @override
  void dispose() {
    _feeControllers.removeListener(_onFeesChanged);
    _installments.removeListener(_onFeesChanged);
    _feeControllers.dispose();
    _installments.dispose();
    _schPercent.dispose();
    super.dispose();
  }

  // ── Step actions ─────────────────────────────────────────────────────────

  /// Step 1 → 2. Captures the plan as a draft; nothing is written yet, because
  /// a student fee plan needs a student id that only approval can produce.
  void _confirmFeePlan() {
    if (!_feeFormKey.currentState!.validate()) return;
    final fees = _feeControllers.read();
    if (fees.baseTotal <= 0) {
      AppSnackbar.error(context, 'Enter at least one fee amount.');
      return;
    }
    setState(() {
      _draftFees = fees;
      _draftInstallments = (int.tryParse(_installments.text.trim()) ?? 1).clamp(
        1,
        60,
      );
      // A changed plan invalidates anything priced off the old one.
      _schCalc = null;
      _challan = null;
      _step = 1;
    });
  }

  void _calculateScholarship() {
    final pct = double.tryParse(_schPercent.text.trim());
    if (pct == null || pct <= 0 || pct > 100) {
      AppSnackbar.error(context, 'Enter a valid percentage (1–100).');
      return;
    }
    final fees = _draftFees!;
    if (fees.tuition <= 0) {
      AppSnackbar.error(
        context,
        'This plan has no tuition fee, so a scholarship has nothing to '
        'discount.',
      );
      return;
    }
    // Scholarships discount tuition only — the joining fees are never
    // reduced, so the school still recovers admission/security/annual in full.
    final discount = fees.tuition * pct / 100;
    setState(() {
      _schCalc = _SchCalc(
        totalFee: fees.baseTotal,
        discount: discount,
        netPayable: fees.baseTotal - discount,
        percent: pct,
      );
      _challan = null; // re-price the slip on the next step
    });
  }

  /// The billing schedule the drafted plan produces, with any scholarship
  /// applied. Same domain call the challan repository makes on approval, so
  /// what's previewed is exactly what gets issued.
  InstallmentSchedule get _draftSchedule {
    // Before step 1 is confirmed, price off the live inputs so the panel
    // tracks what is being typed; after, off the captured draft.
    final fees = _draftFees ?? _feeControllers.read();
    final count = _draftFees != null
        ? _draftInstallments
        : (int.tryParse(_installments.text.trim()) ?? 1).clamp(1, 60);
    return InstallmentSchedule.from(
      oneTime: fees.baseTotal - fees.tuition,
      tuition: fees.tuition,
      count: count,
      tuitionDiscountPercent: _schCalc?.percent ?? 0,
    );
  }

  /// Step 2 → 3, with or without a discount.
  void _toChallan({required bool keepScholarship}) {
    setState(() {
      if (!keepScholarship) _schCalc = null;
      _challan = _buildChallan();
      _step = 2;
    });
  }

  /// The **joining challan** — instalment 1 of the schedule: every non-tuition
  /// fee in full, plus the first month's share of tuition after any
  /// scholarship. Later instalments bill tuition alone and are issued as
  /// challan rows on approval.
  AdmissionChallanData _buildChallan() {
    final fees = _draftFees!;
    final schedule = _draftSchedule;
    final n = schedule.count;
    final lines = <ChallanLine>[];
    void add(String label, double v) {
      if (v > 0) lines.add((label: label, amount: v));
    }

    add('Admission Fee', fees.admission);
    add('Annual Fee', fees.annual);
    add('Security Fee', fees.security);
    add('Lab Fee', fees.lab);
    add('Sport Fee', fees.sport);
    add('Exam Fee', fees.exam);
    add('Other Fee', fees.other);

    final calc = _schCalc;
    // Tuition is billed one instalment at a time, and the scholarship is
    // shown against it so the family can see why the monthly figure is lower.
    if (schedule.tuitionGross > 0) {
      add('Tuition Fee (1 of $n)', schedule.tuitionGross / n);
      if (calc != null && calc.discount > 0) {
        lines.add((
          label:
              'Scholarship ${calc.percent.toStringAsFixed(0)}% on tuition '
              '(1 of $n)',
          amount: -(calc.discount / n),
        ));
      }
    }

    final now = DateTime.now();
    return AdmissionChallanData(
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
      description: n == 1
          ? 'Full year fees for $_name, billed in a single challan.'
          : 'Joining fees + tuition instalment 1 of $n for $_name. '
                'Instalments 2–$n bill tuition only '
                '(${formatPkr(schedule.perMonthTuition)} each).',
      lines: lines,
      challanNo: 'ADM-${_reg.id.toUpperCase()}',
    );
  }

  /// Step 4 — the only write in the whole flow. Approves the applicant, then
  /// commits the drafted plan, its instalment challans and any scholarship
  /// against the student record approval just created.
  Future<void> _approve() async {
    setState(() => _busy = true);
    try {
      final repo = ref.read(studentRepositoryProvider);
      // Snapshot first: the created row is identified by *being new*, not by
      // its registration number. The school database has no registration
      // number column, so matching on one found nothing there and the whole
      // approval stopped at "could not locate the new student record".
      final before = {for (final s in await repo.getStudents()) s.id};
      await ref.read(registrationRepositoryProvider).approve(_reg.id, repo);
      ref.invalidate(registrationsProvider);
      ref.invalidate(studentsProvider);

      final students = await repo.getStudents();
      final created =
          students.cast<Student?>().firstWhere(
            (s) => s != null && !before.contains(s.id),
            orElse: () => null,
          ) ??
          // Nothing new: the roster may already hold this applicant (a repeat
          // approval), so fall back to the registration number the offline
          // store does write.
          students.cast<Student?>().firstWhere(
            (s) => s?.registrationNumber == _reg.id.toUpperCase(),
            orElse: () => null,
          );
      if (created == null) {
        if (mounted) {
          AppSnackbar.error(context, 'Could not locate the new student record.');
        }
        return;
      }
      final planSaved = await _commitFeePlan(created);
      if (!planSaved) return;
      await _commitScholarship(created);

      if (mounted) {
        AppSnackbar.success(context, '$_name admitted.');
        setState(() => _done = true);
      }
    } catch (e) {
      // Anything the write path throws — a refused insert, an RLS denial —
      // must say so. It used to escape the try/finally and leave the button
      // simply stopping with no explanation.
      if (mounted) AppSnackbar.error(context, 'Approval failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool> _commitFeePlan(Student student) async {
    final fees = _draftFees!;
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
      installments: _draftInstallments,
    );
    final saved = await ref.read(feePlanRepositoryProvider).savePlan(plan);
    return saved.fold(
      (f) {
        if (mounted) AppSnackbar.error(context, f.message);
        return false;
      },
      (p) async {
        // Issue the challan rows: joining fees + first tuition share on the
        // first, tuition alone after. The scholarship rides along so the
        // issued rows match the slip the guardian was handed at step 3.
        await ref
            .read(challanRepositoryProvider)
            .generateInstallmentChallans(
              p,
              tuitionDiscountPercent: _schCalc?.percent ?? 0,
            );
        return true;
      },
    );
  }

  Future<void> _commitScholarship(Student student) async {
    final calc = _schCalc;
    if (calc == null) return;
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
    res.fold((f) {
      if (mounted) AppSnackbar.error(context, f.message);
    }, (_) {});
  }

  // ── Build ───────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return PageScaffold(
      title: 'Admission — $_name',
      // The header band's progress rail already names the four steps.
      subtitle: '',
      child: _done
          ? _DonePanel(name: _name)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _FlowHeader(
                  name: _name,
                  className: _reg.className,
                  registrationNumber: _reg.id.toUpperCase(),
                  steps: _steps,
                  current: _step,
                ),
                const SizedBox(height: 18),
                LayoutBuilder(
                  builder: (context, c) {
                    // The summary panel only earns its column once the step
                    // beside it still has room to breathe.
                    final wide = c.maxWidth >= 1100;
                    final step = _animatedStep();
                    final summary = _SummaryPanel(
                      schedule: _draftSchedule,
                      scholarship: _schCalc,
                      challanIssued: _challan != null,
                      step: _step,
                    );
                    if (!wide) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [step, const SizedBox(height: 16), summary],
                      );
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: step),
                        const SizedBox(width: 18),
                        SizedBox(width: 300, child: summary),
                      ],
                    );
                  },
                ),
              ],
            ),
    );
  }

  /// Steps cross-fade and glide in, so moving through the flow reads as one
  /// continuous form rather than four unrelated screens snapping into place.
  Widget _animatedStep() {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 260),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween(
            begin: const Offset(0.03, 0),
            end: Offset.zero,
          ).animate(animation),
          child: child,
        ),
      ),
      layoutBuilder: (current, previous) => Stack(
        alignment: Alignment.topLeft,
        children: [...previous, ?current],
      ),
      child: KeyedSubtree(
        key: ValueKey(_step),
        child: switch (_step) {
          0 => _feePlanStep(),
          1 => _scholarshipStep(),
          2 => _challanStep(),
          _ => _approvalStep(),
        },
      ),
    );
  }

  // Step 1 — the plan everything downstream is priced from.
  Widget _feePlanStep() {
    if (_prefilling) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: CircularProgressIndicator(),
        ),
      );
    }
    return _StepCard(
      title: 'Student Fee Plan',
      subtitle:
          'Pre-filled from the ${_reg.className ?? "class"} plan — adjust for '
          'this student if needed.',
      child: Form(
        key: _feeFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FeeCategoryFields(
              controllers: _feeControllers,
              // Instalments rides in the same grid so it is exactly the size
              // of a fee cell and sits in the next column, not adrift below.
              trailing: [
                AppTextField(
                  label: 'Installments',
                  controller: _installments,
                  keyboardType: TextInputType.number,
                  validator: (v) {
                    final n = int.tryParse(v.trim());
                    if (n == null || n < 1 || n > 60) return '1–60';
                    return null;
                  },
                ),
              ],
            ),
            const SizedBox(height: 20),
            _StepActions(
              children: [
                AppButton(
                  label: 'Continue to Scholarship',
                  icon: Icons.arrow_forward_rounded,
                  onPressed: _confirmFeePlan,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // Step 2 — optional discount, priced against the step-1 plan.
  Widget _scholarshipStep() {
    final t = Theme.of(context).extension<AppTokens>()!;
    return _StepCard(
      title: 'Scholarship (optional)',
      subtitle:
          'Discounts tuition only — joining fees (admission, annual, '
          'security…) are always charged in full.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _EqualFieldRow(
            columns: 3,
            children: [
              DropdownButtonFormField<ScholarshipType>(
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
              AppTextField(
                label: 'Percentage of tuition',
                controller: _schPercent,
                keyboardType: TextInputType.number,
                suffixText: '%',
              ),
            ],
          ),
          if (_schCalc != null) ...[
            const SizedBox(height: 16),
            Center(child: _schSummary(t, _schCalc!)),
          ],
          const SizedBox(height: 20),
          _StepActions(
            children: [
              AppButton(
                label: 'Back',
                variant: AppButtonVariant.text,
                onPressed: () => setState(() => _step = 0),
              ),
              AppButton(
                label: 'No Scholarship',
                variant: AppButtonVariant.text,
                onPressed: () => _toChallan(keepScholarship: false),
              ),
              AppButton(
                label: _schCalc == null ? 'Calculate' : 'Recalculate',
                icon: Icons.calculate_rounded,
                variant: AppButtonVariant.ghost,
                onPressed: _calculateScholarship,
              ),
              if (_schCalc != null)
                AppButton(
                  label: 'Apply & Continue',
                  icon: Icons.arrow_forward_rounded,
                  onPressed: () => _toChallan(keepScholarship: true),
                ),
            ],
          ),
        ],
      ),
    );
  }

  // Step 3 — the slip the guardian is handed, priced from steps 1–2.
  Widget _challanStep() {
    final data = _challan!;
    return Column(
      // Stretch, or the column shrink-wraps to the slip's width and the action
      // bar has no room to right-align in.
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(child: AdmissionChallanCard(data: data, compact: true)),
        const SizedBox(height: 20),
        _StepActions(
          children: [
            AppButton(
              label: 'Back',
              variant: AppButtonVariant.text,
              onPressed: () => setState(() => _step = 1),
            ),
            AppButton(
              label: 'Print Challan',
              icon: Icons.print_rounded,
              variant: AppButtonVariant.ghost,
              onPressed: () => guardedAction(context, () => printChallan(data), failureMessage: 'Could not print the challan'),
            ),
            AppButton(
              label: 'Download PDF',
              icon: Icons.download_rounded,
              variant: AppButtonVariant.ghost,
              onPressed: () => guardedAction(context, () => downloadChallan(data), failureMessage: 'Could not download the challan'),
            ),
            AppButton(
              label: 'Continue to Approval',
              icon: Icons.arrow_forward_rounded,
              onPressed: () => setState(() => _step = 3),
            ),
          ],
        ),
      ],
    );
  }

  // Step 4 — the commit point.
  Widget _approvalStep() {
    final t = Theme.of(context).extension<AppTokens>()!;
    final calc = _schCalc;
    final schedule = _draftSchedule;
    return _StepCard(
      title: 'Approval',
      subtitle: 'The last step — everything above is committed on approval.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Approving creates the permanent student record for $_name, saves '
            'the fee plan, issues its instalment challans'
            '${calc == null ? "" : " and awards the scholarship"}.',
            style: TextStyle(color: t.gray),
          ),
          const SizedBox(height: 14),
          // The billing schedule spelled out, so approval is signed off against
          // the actual challans rather than a single blended total.
          _summaryRow(
            t,
            'Joining fees',
            formatPkr(schedule.oneTime),
          ),
          _summaryRow(
            t,
            'Tuition (year)',
            calc == null
                ? formatPkr(schedule.tuitionGross)
                : '${formatPkr(schedule.tuitionPayable)}  '
                      '(was ${formatPkr(schedule.tuitionGross)})',
          ),
          _summaryRow(
            t,
            'Scholarship',
            calc == null
                ? 'None'
                : '${calc.percent.toStringAsFixed(0)}% of tuition '
                      '(− ${formatPkr(schedule.tuitionDiscount)})',
          ),
          _summaryRow(
            t,
            'Challan 1',
            '${formatPkr(schedule.amounts.first)}  '
                '(joining fees + tuition 1 of ${schedule.count})',
          ),
          if (schedule.count > 1)
            _summaryRow(
              t,
              'Challans 2–${schedule.count}',
              '${formatPkr(schedule.perMonthTuition)} each  (tuition only)',
            ),
          _summaryRow(
            t,
            'Total payable',
            formatPkr(schedule.total),
            strong: true,
          ),
          const SizedBox(height: 16),
          _EqualFieldRow(
            columns: 3,
            children: [
              DropdownButtonFormField<String>(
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
            ],
          ),
          const SizedBox(height: 20),
          _StepActions(
            children: [
              AppButton(
                label: 'Back',
                variant: AppButtonVariant.text,
                onPressed: _busy ? null : () => setState(() => _step = 2),
              ),
              AppButton(
                label: 'Approve Admission',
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

  Widget _summaryRow(AppTokens t, String k, String v, {bool strong = false}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          children: [
            SizedBox(
              width: 150,
              child: Text(k, style: TextStyle(fontSize: 12.5, color: t.gray)),
            ),
            Expanded(
              child: Text(
                v,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: strong ? FontWeight.w800 : FontWeight.w600,
                  color: strong ? t.royal : t.text,
                ),
              ),
            ),
          ],
        ),
      );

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
      child: Builder(
        builder: (context) {
          final s = _draftSchedule;
          return Column(
            children: [
              row('Scholarship Type', _schType.label),
              row('Applies to', 'Tuition fee only'),
              row('Scholarship %', '${c.percent.toStringAsFixed(0)}%'),
              const Divider(),
              row('Tuition (year)', formatPkr(s.tuitionGross)),
              row('Discount', '- ${formatPkr(s.tuitionDiscount)}'),
              row('Tuition payable', formatPkr(s.tuitionPayable)),
              const Divider(),
              // The number that actually changes for the family each month.
              row(
                'Tuition per month',
                formatPkr(
                  s.count > 1 ? s.perMonthTuition : s.tuitionPayable,
                ),
              ),
              row('Joining fees', formatPkr(s.oneTime)),
              row('Total payable', formatPkr(s.total), strong: true),
            ],
          );
        },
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

/// The hero band: who is being admitted, and how far through the flow they
/// are. A deep-navy gradient panel so the workflow reads as its own focused
/// task rather than another list screen in the shell.
class _FlowHeader extends StatelessWidget {
  const _FlowHeader({
    required this.name,
    required this.className,
    required this.registrationNumber,
    required this.steps,
    required this.current,
  });

  final String name;
  final String? className;
  final String registrationNumber;
  final List<String> steps;
  final int current;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final initials = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .take(2)
        .map((w) => w[0].toUpperCase())
        .join();

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: t.featureGradient,
        ),
        borderRadius: BorderRadius.circular(t.radiusLg),
        boxShadow: t.shadowMd,
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.22),
                  ),
                ),
                child: Text(
                  initials.isEmpty ? '?' : initials,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // Name and chips share one line so the band stays shallow.
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    _HeaderChip(
                      icon: Icons.class_outlined,
                      label: className ?? 'Class not set',
                    ),
                    const SizedBox(width: 8),
                    _HeaderChip(
                      icon: Icons.tag_rounded,
                      label: registrationNumber,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'STEP ${current + 1} OF ${steps.length}  ·  ${steps[current]}',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.9),
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.4,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _ProgressRail(steps: steps, current: current),
        ],
      ),
    );
  }
}

class _HeaderChip extends StatelessWidget {
  const _HeaderChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: Colors.white.withValues(alpha: 0.8)),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.92),
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Four segments that fill as the flow advances. Each segment animates rather
/// than snapping, so a completed step is visibly *earned*.
class _ProgressRail extends StatelessWidget {
  const _ProgressRail({required this.steps, required this.current});

  final List<String> steps;
  final int current;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < steps.length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(child: _RailSegment(index: i, label: steps[i], current: current)),
        ],
      ],
    );
  }
}

class _RailSegment extends StatelessWidget {
  const _RailSegment({
    required this.index,
    required this.label,
    required this.current,
  });

  final int index;
  final String label;
  final int current;

  @override
  Widget build(BuildContext context) {
    final done = index < current;
    final active = index == current;
    final reached = done || active;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOut,
          height: 3,
          decoration: BoxDecoration(
            color: reached
                ? Colors.white.withValues(alpha: active ? 0.95 : 0.55)
                : Colors.white.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(999),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 320),
              width: 16,
              height: 16,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: done
                    ? Colors.white
                    : Colors.white.withValues(alpha: active ? 0.22 : 0.10),
                border: Border.all(
                  color: Colors.white.withValues(alpha: reached ? 0.9 : 0.25),
                ),
              ),
              child: done
                  ? Icon(
                      Icons.check_rounded,
                      size: 12,
                      color: Theme.of(
                        context,
                      ).extension<AppTokens>()!.navyDeep,
                    )
                  : Text(
                      '${index + 1}',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: Colors.white.withValues(
                          alpha: reached ? 0.95 : 0.45,
                        ),
                      ),
                    ),
            ),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                  color: Colors.white.withValues(
                    alpha: reached ? 0.95 : 0.45,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// The running total, alive beside the form: it re-prices on every keystroke
/// so the operator can see what the guardian will owe before committing to
/// anything. Also the flow's memory — what each finished step decided.
class _SummaryPanel extends StatelessWidget {
  const _SummaryPanel({
    required this.schedule,
    required this.scholarship,
    required this.challanIssued,
    required this.step,
  });

  final InstallmentSchedule schedule;
  final _SchCalc? scholarship;
  final bool challanIssued;
  final int step;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final net = schedule.total;
    final installments = schedule.count;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: t.surface,
        border: Border.all(color: t.border),
        borderRadius: BorderRadius.circular(t.radiusLg),
        boxShadow: t.shadowMd,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(Icons.receipt_long_rounded, size: 16, color: t.royal),
              const SizedBox(width: 8),
              Text(
                'Admission Summary',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: t.text,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // The headline number, in the brand's own tint band.
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: t.accentGradientDeep,
              ),
              borderRadius: BorderRadius.circular(t.radius),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'NET PAYABLE',
                  style: TextStyle(
                    fontSize: 10,
                    letterSpacing: 1.1,
                    fontWeight: FontWeight.w700,
                    color: Colors.white.withValues(alpha: 0.72),
                  ),
                ),
                const SizedBox(height: 4),
                // Ticks up as the fees are typed, instead of jumping.
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: net),
                  duration: const Duration(milliseconds: 380),
                  curve: Curves.easeOutCubic,
                  builder: (context, value, _) => Text(
                    formatPkr(value),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: -0.5,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  installments > 1
                      ? '${formatPkr(schedule.amounts.first)} now, then '
                            '${formatPkr(schedule.perMonthTuition)} × '
                            '${installments - 1}'
                      : 'One challan',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: Colors.white.withValues(alpha: 0.8),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _SummaryLine(
            label: 'Joining fees',
            value: formatPkr(schedule.oneTime),
          ),
          _SummaryLine(
            label: 'Tuition (year)',
            value: formatPkr(schedule.tuitionGross),
          ),
          _SummaryLine(
            label: 'Scholarship',
            value: scholarship == null
                ? '—'
                : '- ${formatPkr(schedule.tuitionDiscount)}',
            tint: scholarship == null ? null : t.green,
          ),
          _SummaryLine(
            label: 'Instalments',
            value: '$installments',
          ),
          const SizedBox(height: 16),
          Divider(color: t.border, height: 1),
          const SizedBox(height: 14),
          _ChecklistItem(
            label: 'Fee plan set',
            done: step > 0,
            active: step == 0,
          ),
          _ChecklistItem(
            label: scholarship == null && step > 1
                ? 'No scholarship'
                : 'Scholarship'
                      '${scholarship == null ? "" : " · ${scholarship!.percent.toStringAsFixed(0)}% of tuition"}',
            done: step > 1,
            active: step == 1,
          ),
          _ChecklistItem(
            label: 'Challan issued',
            done: step > 2 && challanIssued,
            active: step == 2,
          ),
          _ChecklistItem(
            label: 'Approved',
            done: false,
            active: step == 3,
            last: true,
          ),
        ],
      ),
    );
  }
}

class _SummaryLine extends StatelessWidget {
  const _SummaryLine({required this.label, required this.value, this.tint});

  final String label;
  final String value;
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // The label yields first — the amount is the part that must stay
          // readable in a 300px panel.
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12.5, color: t.gray),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            value,
            maxLines: 1,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: tint ?? t.text,
            ),
          ),
        ],
      ),
    );
  }
}

/// One line of the flow's progress checklist, with a connecting spine so the
/// four states read as a sequence rather than four loose ticks.
class _ChecklistItem extends StatelessWidget {
  const _ChecklistItem({
    required this.label,
    required this.done,
    required this.active,
    this.last = false,
  });

  final String label;
  final bool done;
  final bool active;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final color = done
        ? t.green
        : active
        ? t.royal
        : t.grayLt;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 280),
                width: 16,
                height: 16,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: done
                      ? t.green
                      : active
                      ? t.royal.withValues(alpha: 0.12)
                      : Colors.transparent,
                  border: Border.all(color: color, width: 1.4),
                ),
                child: done
                    ? const Icon(
                        Icons.check_rounded,
                        size: 10,
                        color: Colors.white,
                      )
                    : null,
              ),
              if (!last)
                Expanded(
                  child: Container(width: 1.4, color: t.border),
                ),
            ],
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: last ? 0 : 14),
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                  color: active || done ? t.text : t.gray,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A row of fields that all get exactly the same width, wrapping to further
/// rows when the card is too narrow to give each one a readable column.
class _EqualFieldRow extends StatelessWidget {
  const _EqualFieldRow({required this.children, this.columns});

  final List<Widget> children;

  /// Force a column count. Use it when a step has fewer fields than the grid
  /// it should line up with, so a lone field stays one cell wide instead of
  /// stretching the full card.
  final int? columns;

  static const _gap = 12.0;
  static const _minCellWidth = 200.0;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final columns =
            this.columns ??
            (c.maxWidth / (_minCellWidth + _gap)).floor().clamp(
              1,
              children.length,
            );
        final cellWidth = (c.maxWidth - _gap * (columns - 1)) / columns;
        return Wrap(
          spacing: _gap,
          runSpacing: _gap,
          children: [
            for (final child in children)
              SizedBox(width: cellWidth, child: child),
          ],
        );
      },
    );
  }
}

/// The action bar every step ends with: right-aligned at the foot of the card,
/// so the primary action always sits in the same corner as the operator moves
/// through the flow.
class _StepActions extends StatelessWidget {
  const _StepActions({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.end,
      spacing: 8,
      runSpacing: 8,
      children: children,
    );
  }
}

class _StepCard extends StatelessWidget {
  const _StepCard({required this.title, required this.child, this.subtitle});
  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    // Fills the page width — PageScaffold already centres and caps the content
    // column at kPageMaxWidth, so the card fills the screen without running to
    // unreadable widths on an ultrawide monitor.
    return Container(
      width: double.infinity,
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
          if (subtitle != null) ...[
            const SizedBox(height: 3),
            Text(subtitle!, style: TextStyle(fontSize: 12.5, color: t.gray)),
          ],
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
            // The badge scales and fades in on arrival — a small beat of
            // arrival, so completing the flow feels like landing somewhere.
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 480),
              curve: Curves.elasticOut,
              builder: (context, v, child) =>
                  Transform.scale(scale: v.clamp(0, 1.2), child: child),
              child: Container(
                width: 72,
                height: 72,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: t.gradientGreen,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: t.green.withValues(alpha: 0.32),
                      blurRadius: 22,
                      offset: const Offset(0, 8),
                      spreadRadius: -4,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.check_rounded,
                  color: Colors.white,
                  size: 38,
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Admission Complete',
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w800,
                color: t.text,
                letterSpacing: -0.3,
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
