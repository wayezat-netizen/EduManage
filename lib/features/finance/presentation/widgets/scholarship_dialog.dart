/// Award-scholarship form (audit §B.4 step 1). Captures student, type, scope,
/// and either a percentage or a flat amount (mutually exclusive). New awards
/// start as [ScholarshipStatus.pending] and are approved on the Scholarships
/// Given queue.
///
/// A full page, not a modal — it is an admin add form with a two-stage
/// calculate/review flow, and the rest of the finance module's forms are
/// pages. Reached through `fee_workflow.dart` like every other fee write.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/finance_refs.dart';
import '../../domain/entities/fee_plan.dart';
import '../../domain/entities/scholarship.dart';
import '../controllers/fee_plan_controllers.dart';
import '../controllers/scholarship_controller.dart';

const _schoolId = 'demo-school';

Future<void> showAwardScholarshipDialog(BuildContext context) => Navigator.of(
  context,
).push<void>(MaterialPageRoute(builder: (_) => const _AwardScholarshipPage()));

enum _AwardMode { percentage, amount }

class _AwardScholarshipPage extends ConsumerStatefulWidget {
  const _AwardScholarshipPage();

  @override
  ConsumerState<_AwardScholarshipPage> createState() =>
      _AwardScholarshipPageState();
}

class _AwardScholarshipPageState extends ConsumerState<_AwardScholarshipPage> {
  final _formKey = GlobalKey<FormState>();
  final _value = TextEditingController();
  StudentRef? _student;
  ScholarshipType _type = ScholarshipType.needBased;
  ScholarshipScope _scope = ScholarshipScope.tuitionOnly;
  _AwardMode _mode = _AwardMode.percentage;
  var _submitting = false;
  var _reviewing = false;
  double _totalFee = 0;
  double _discountedAmount = 0;

  @override
  void dispose() {
    _value.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final student = _student;
    if (student == null) return;
    setState(() => _submitting = true);
    final amount = double.parse(_value.text.trim());
    final scholarship = Scholarship(
      id: '',
      schoolId: _schoolId,
      studentId: student.id,
      studentName: student.name,
      className: student.className,
      type: _type,
      scope: _scope,
      percentage: _mode == _AwardMode.percentage ? amount : null,
      amount: _mode == _AwardMode.amount ? amount : null,
      status: ScholarshipStatus.pending,
      awardedDate: DateTime.now(),
    );
    try {
      await ref.read(scholarshipControllerProvider.notifier).award(scholarship);
      if (!mounted) return;
      AppSnackbar.success(context, 'Scholarship awarded.');
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      AppSnackbar.error(context, 'Could not award scholarship: $e');
    }
  }

  Future<void> _calculate() async {
    if (!_formKey.currentState!.validate() || _student == null) return;
    final studentPlans = await ref.read(
      studentFeePlanControllerProvider.future,
    );
    final classPlans = await ref.read(classFeePlanControllerProvider.future);
    // A student-specific plan overrides the class plan.  Students without an
    // override still inherit their class fee, so their scholarship must never
    // calculate as Rs 0 simply because no individual plan has been created.
    final plan = studentPlans.cast<FeePlan?>().firstWhere(
      (item) => item?.studentId == _student!.id,
      orElse: () => classPlans.cast<FeePlan?>().firstWhere(
        (item) => item?.className == _student!.className,
        orElse: () => null,
      ),
    );
    final total = plan?.baseTotal ?? 0;
    final discountable = switch (_scope) {
      ScholarshipScope.tuitionOnly => plan?.tuition ?? 0,
      ScholarshipScope.admissionOnly => plan?.admission ?? 0,
      ScholarshipScope.both => (plan?.tuition ?? 0) + (plan?.admission ?? 0),
    };
    final value = double.parse(_value.text.trim());
    setState(() {
      _totalFee = total;
      _discountedAmount = _mode == _AwardMode.percentage
          ? discountable * value / 100
          : value.clamp(0, discountable).toDouble();
      _reviewing = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final students = ref.watch(studentsProvider);
    return Scaffold(
      backgroundColor: t.bg,
      body: SafeArea(
        child: PageScaffold(
          title: _reviewing
              ? 'Review Scholarship Calculation'
              : _mode == _AwardMode.percentage
              ? 'Award Scholarship by Percentage'
              : 'Award Scholarship by Amount',
          subtitle: _reviewing
              ? 'Check the calculation before the award is recorded.'
              : 'New awards start as pending and are approved on the '
                    'Scholarships Given queue.',
          breadcrumbs: const ['Finance', 'Scholarships', 'Award'],
          icon: Icons.school_rounded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppCard(
                child: Form(
                  key: _formKey,
                  child: SingleChildScrollView(
                    child: _reviewing
                        ? _ScholarshipReview(
                            student: _student!,
                            type: _type,
                            scope: _scope,
                            percentage: _mode == _AwardMode.percentage
                                ? _value.text.trim()
                                : null,
                            totalFee: _totalFee,
                            discountedAmount: _discountedAmount,
                          )
                        : Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              students.when(
                                loading: () => const LinearProgressIndicator(),
                                error: (e, _) =>
                                    Text('Could not load students: $e'),
                                data: (list) =>
                                    DropdownButtonFormField<StudentRef>(
                                      initialValue: _student,
                                      decoration: const InputDecoration(
                                        labelText: 'Student',
                                        isDense: true,
                                      ),
                                      items: [
                                        for (final s in list)
                                          DropdownMenuItem(
                                            value: s,
                                            child: Text(
                                              '${s.name} — ${s.className}',
                                            ),
                                          ),
                                      ],
                                      onChanged: (s) =>
                                          setState(() => _student = s),
                                      validator: (v) =>
                                          v == null ? 'Select a student' : null,
                                    ),
                              ),
                              const SizedBox(height: 12),
                              DropdownButtonFormField<ScholarshipType>(
                                initialValue: _type,
                                decoration: const InputDecoration(
                                  labelText: 'Type',
                                  isDense: true,
                                ),
                                items: [
                                  for (final t in ScholarshipType.values)
                                    DropdownMenuItem(
                                      value: t,
                                      child: Text(t.label),
                                    ),
                                ],
                                onChanged: (t) => setState(() => _type = t!),
                              ),
                              const SizedBox(height: 12),
                              DropdownButtonFormField<ScholarshipScope>(
                                initialValue: _scope,
                                decoration: const InputDecoration(
                                  labelText: 'Applies to',
                                  isDense: true,
                                ),
                                items: [
                                  for (final s in ScholarshipScope.values)
                                    DropdownMenuItem(
                                      value: s,
                                      child: Text(s.label),
                                    ),
                                ],
                                onChanged: (s) => setState(() => _scope = s!),
                              ),
                              const SizedBox(height: 16),
                              SegmentedButton<_AwardMode>(
                                showSelectedIcon: false,
                                segments: const [
                                  ButtonSegment(
                                    value: _AwardMode.percentage,
                                    label: Text('Percentage'),
                                    icon: Icon(Icons.percent_rounded, size: 18),
                                  ),
                                  ButtonSegment(
                                    value: _AwardMode.amount,
                                    label: Text('Flat Amount'),
                                    icon: Icon(
                                      Icons.payments_rounded,
                                      size: 18,
                                    ),
                                  ),
                                ],
                                selected: {_mode},
                                onSelectionChanged: (s) =>
                                    setState(() => _mode = s.first),
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _value,
                                decoration: InputDecoration(
                                  labelText: _mode == _AwardMode.percentage
                                      ? 'Percentage'
                                      : 'Amount',
                                  prefixText: _mode == _AwardMode.amount
                                      ? 'Rs '
                                      : null,
                                  suffixText: _mode == _AwardMode.percentage
                                      ? '%'
                                      : null,
                                  isDense: true,
                                ),
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                validator: (v) {
                                  final n = double.tryParse((v ?? '').trim());
                                  if (n == null || n <= 0) {
                                    return 'Enter a valid value';
                                  }
                                  if (_mode == _AwardMode.percentage &&
                                      n > 100) {
                                    return 'Max 100%';
                                  }
                                  return null;
                                },
                              ),
                            ],
                          ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                children: [
                  AppButton(
                    label: _reviewing ? 'Recalculate' : 'Cancel',
                    variant: AppButtonVariant.text,
                    onPressed: _submitting
                        ? null
                        : () {
                            if (_reviewing) {
                              setState(() => _reviewing = false);
                            } else {
                              Navigator.of(context).pop();
                            }
                          },
                  ),
                  AppButton(
                    label: _reviewing ? 'Approve Award' : 'Calculate',
                    loading: _submitting,
                    onPressed: _submitting
                        ? null
                        : (_reviewing ? _submit : _calculate),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScholarshipReview extends StatelessWidget {
  const _ScholarshipReview({
    required this.student,
    required this.type,
    required this.scope,
    required this.percentage,
    required this.totalFee,
    required this.discountedAmount,
  });

  final StudentRef student;
  final ScholarshipType type;
  final ScholarshipScope scope;
  final String? percentage;
  final double totalFee;
  final double discountedAmount;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    // The same seven facts as before, but read as a record: who the award is
    // for on top, then the arithmetic, with the figure that will actually be
    // billed given its own tinted band. Nothing is recalculated here.
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Avatar.forName(student.name, size: 44),
            const SizedBox(width: 12),
            Expanded(
              child: NameCell(student.name, subtitle: student.className),
            ),
          ],
        ),
        const Divider(height: 26),
        _ReviewRow('Scholarship type', type.label),
        _ReviewRow('Scholarship on', scope.label),
        _ReviewRow('Percentage', percentage ?? 'Flat amount'),
        const Divider(height: 26),
        _ReviewRow('Total fee', 'Rs ${totalFee.toStringAsFixed(0)}'),
        _ReviewRow(
          'Discounted amount',
          '− Rs ${discountedAmount.toStringAsFixed(0)}',
          tint: t.green,
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: t.blueLt,
            borderRadius: BorderRadius.circular(t.radius),
            border: Border.all(color: t.royal.withValues(alpha: 0.20)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Net amount',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: t.text,
                  ),
                ),
              ),
              Text(
                'Rs ${(totalFee - discountedAmount).toStringAsFixed(0)}',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                  color: t.royal,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
        if (totalFee == 0) ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: t.amberLt,
              borderRadius: BorderRadius.circular(t.radius),
              border: Border.all(color: t.amber.withValues(alpha: 0.35)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.warning_amber_rounded, size: 18, color: t.amber),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'No student fee plan exists yet. Create the fee plan '
                    'first so the calculation can use its total.',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: t.text,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// One `label · value` line of the award review.
class _ReviewRow extends StatelessWidget {
  const _ReviewRow(this.label, this.value, {this.tint});

  final String label;
  final String value;
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: TextStyle(fontSize: 12.5, color: t.gray)),
          ),
          const SizedBox(width: 12),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: tint ?? t.text,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
