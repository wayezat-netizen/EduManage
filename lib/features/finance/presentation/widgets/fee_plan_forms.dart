/// The create/edit forms for fee plans, shared by the Class Fee Plan /
/// Student Fee Plan screens, the New Classes / New Admission work queues, and
/// Students → Add Student Fee (a row opens the same form pre-targeted at that
/// class/student). Built on [AppFormBuilder]'s schema so the fee grid,
/// class/student picker, and submit/loading/feedback flow are all the one
/// shared pattern instead of a hand-rolled form.
///
/// These are full pages, not dialogs: a nine-field fee grid plus a picker is
/// too much record for a modal, and the project's convention is that admin
/// add/edit forms are pages (see [AppFormPage] and the Staff / Student forms).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/fee_plan.dart';
import '../../domain/entities/finance_refs.dart';
import '../controllers/challan_controller.dart';
import '../controllers/fee_plan_controllers.dart';
import '../controllers/finance_providers.dart';

const _schoolId = 'demo-school';

/// Opens the class-plan form. Pass [existing] to edit, or [forClass] to
/// create a plan for a specific class; pass neither to pick a class inline.
Future<void> showClassPlanForm(
  BuildContext context, {
  FeePlan? existing,
  ClassRef? forClass,
}) => Navigator.of(context).push<void>(
  MaterialPageRoute(
    builder: (_) => _ClassPlanFormPage(existing: existing, forClass: forClass),
  ),
);

/// Opens the student-plan form. Pass [existing] to edit, or [forStudent] to
/// create a plan for a specific student.
Future<void> showStudentPlanForm(
  BuildContext context, {
  FeePlan? existing,
  StudentRef? forStudent,
}) => Navigator.of(context).push<void>(
  MaterialPageRoute(
    builder: (_) =>
        _StudentPlanFormPage(existing: existing, forStudent: forStudent),
  ),
);

/// The fee-category schema shared by both dialogs — 3 fields per row so it
/// reads as the same grid the old `FeeCategoryFields` `Wrap` gave, but
/// expressed as [AppFormFieldSpec]s so [AppFormBuilder] owns the validation,
/// controllers and submit flow.
const _feeCategoryFields = [
  FieldRow([
    MoneySpec('admission', 'Admission Fee'),
    MoneySpec('annual', 'Annual Fee'),
    MoneySpec('security', 'Security Fee'),
  ]),
  FieldRow([
    MoneySpec('tuition', 'Tuition Fee'),
    MoneySpec('lab', 'Lab Fee'),
    MoneySpec('sport', 'Sport Fee'),
  ]),
  FieldRow([
    MoneySpec('exam', 'Exam Fee'),
    MoneySpec('other', 'Other Fee'),
    MoneySpec('lateFee', 'Late Fee / Fine'),
  ]),
];

Map<String, dynamic> _feeCategoryInitialValues(FeePlan? e) => {
  'admission': e?.admission ?? 0,
  'annual': e?.annual ?? 0,
  'security': e?.security ?? 0,
  'tuition': e?.tuition ?? 0,
  'lab': e?.lab ?? 0,
  'sport': e?.sport ?? 0,
  'exam': e?.exam ?? 0,
  'other': e?.other ?? 0,
  'lateFee': e?.lateFee ?? 0,
};

// ── Class plan ───────────────────────────────────────────────────────────────

class _ClassPlanFormPage extends ConsumerStatefulWidget {
  const _ClassPlanFormPage({this.existing, this.forClass});

  final FeePlan? existing;
  final ClassRef? forClass;

  @override
  ConsumerState<_ClassPlanFormPage> createState() => _ClassPlanFormPageState();
}

class _ClassPlanFormPageState extends ConsumerState<_ClassPlanFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _builderKey = GlobalKey<AppFormBuilderState>();
  var _submitting = false;

  bool get _isEdit => widget.existing != null;
  bool get _hasFixedTarget => _isEdit || widget.forClass != null;

  List<AppFormFieldSpec> _fields(
    AsyncValue<List<(Object, String)>>? classesAsync,
  ) => [
    if (!_hasFixedTarget)
      DropdownSpec(
        'classId',
        'Class',
        required: true,
        itemsAsync: classesAsync,
      ),
    const SectionHeader('Fee Categories'),
    ..._feeCategoryFields,
    const TextSpec(
      'increaseFeePercent',
      'Increase in Fee (%)',
      keyboardType: TextInputType.numberWithOptions(decimal: true),
    ),
  ];

  Map<String, dynamic> get _initialValues => {
    ..._feeCategoryInitialValues(widget.existing),
    'increaseFeePercent':
        widget.existing?.increaseFeePercent?.toStringAsFixed(0) ?? '',
  };

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final values = _builderKey.currentState!.values;
    final existing = widget.existing;

    ClassRef? picked;
    if (!_hasFixedTarget) {
      picked = values['classId'] as ClassRef?;
      if (picked == null) return;
    }
    final className =
        existing?.className ?? widget.forClass?.name ?? picked?.name ?? '';
    final classId = existing?.classId ?? widget.forClass?.id ?? picked?.id;
    if (className.isEmpty) return;

    setState(() => _submitting = true);
    final plan = FeePlan(
      id: existing?.id ?? '',
      schoolId: _schoolId,
      scope: PlanScope.classPlan,
      classId: classId,
      className: className,
      admission: values['admission'] as double,
      annual: values['annual'] as double,
      security: values['security'] as double,
      tuition: values['tuition'] as double,
      lab: values['lab'] as double,
      sport: values['sport'] as double,
      exam: values['exam'] as double,
      other: values['other'] as double,
      lateFee: values['lateFee'] as double,
      increaseFeePercent: double.tryParse(
        values['increaseFeePercent'] as String? ?? '',
      ),
    );
    try {
      await ref.read(classFeePlanControllerProvider.notifier).save(plan);
      if (!mounted) return;
      AppSnackbar.success(context, 'Fee plan saved.');
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      AppSnackbar.error(context, 'Could not save the fee plan: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final classesAsync = _hasFixedTarget
        ? null
        : ref
              .watch(classesWithoutPlanProvider)
              .whenData((list) => [for (final c in list) (c, c.name)]);

    return _PlanFormScaffold(
      title: _isEdit ? 'Edit Class Fee Plan' : 'New Class Fee Plan',
      subtitle: 'Fee categories charged to every student in the class.',
      breadcrumbs: const ['Finance', 'Class Fee Plan'],
      submitLabel: _isEdit ? 'Save' : 'Create',
      submitting: _submitting,
      onSubmit: _submit,
      children: [
        if (_hasFixedTarget) ...[
          _FixedTargetField(
            label: 'Class',
            value: widget.existing?.className ?? widget.forClass?.name ?? '',
          ),
          const SizedBox(height: 16),
        ],
        AppFormBuilder(
          key: _builderKey,
          formKey: _formKey,
          fields: _fields(classesAsync),
          initialValues: _initialValues,
        ),
      ],
    );
  }
}

// ── Student plan ─────────────────────────────────────────────────────────────

class _StudentPlanFormPage extends ConsumerStatefulWidget {
  const _StudentPlanFormPage({this.existing, this.forStudent});

  final FeePlan? existing;
  final StudentRef? forStudent;

  @override
  ConsumerState<_StudentPlanFormPage> createState() =>
      _StudentPlanFormPageState();
}

class _StudentPlanFormPageState extends ConsumerState<_StudentPlanFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _builderKey = GlobalKey<AppFormBuilderState>();
  var _submitting = false;

  bool get _isEdit => widget.existing != null;
  bool get _hasFixedTarget => _isEdit || widget.forStudent != null;

  List<AppFormFieldSpec> _fields(
    AsyncValue<List<(Object, String)>>? studentsAsync,
  ) => [
    if (!_hasFixedTarget)
      DropdownSpec(
        'studentId',
        'Student',
        required: true,
        itemsAsync: studentsAsync,
      ),
    const SectionHeader('Fee Categories'),
    ..._feeCategoryFields,
    const TextSpec(
      'installments',
      'No. of Installments',
      keyboardType: TextInputType.number,
    ),
  ];

  Map<String, dynamic> get _initialValues => {
    ..._feeCategoryInitialValues(widget.existing),
    'installments': widget.existing?.installments?.toString() ?? '',
  };

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final values = _builderKey.currentState!.values;
    final existing = widget.existing;

    StudentRef? picked;
    if (!_hasFixedTarget) {
      picked = values['studentId'] as StudentRef?;
      if (picked == null) return;
    }
    final studentName =
        existing?.studentName ?? widget.forStudent?.name ?? picked?.name;
    final studentId =
        existing?.studentId ?? widget.forStudent?.id ?? picked?.id;
    final className =
        existing?.className ??
        widget.forStudent?.className ??
        picked?.className ??
        '';
    if (studentId == null || studentName == null) return;

    setState(() => _submitting = true);
    final plan = FeePlan(
      id: existing?.id ?? '',
      schoolId: _schoolId,
      scope: PlanScope.studentPlan,
      classId: existing?.classId,
      className: className,
      studentId: studentId,
      studentName: studentName,
      admission: values['admission'] as double,
      annual: values['annual'] as double,
      security: values['security'] as double,
      tuition: values['tuition'] as double,
      lab: values['lab'] as double,
      sport: values['sport'] as double,
      exam: values['exam'] as double,
      other: values['other'] as double,
      lateFee: values['lateFee'] as double,
      installments: int.tryParse(values['installments'] as String? ?? ''),
    );
    try {
      final saved = await ref
          .read(studentFeePlanControllerProvider.notifier)
          .save(plan);
      // Saving a plan with an installment count auto-generates its challan
      // rows (audit §B.4: "each installment auto-generates its own challan row").
      var discount = 0.0;
      if (saved != null) {
        // The student's approved scholarship has to follow them here too.
        // Without this, re-saving a plan from Finance quietly re-issued every
        // challan at full price and undid the award granted at admission.
        discount = await ref.read(
          tuitionDiscountProvider(saved.studentId!).future,
        );
        await ref
            .read(challanControllerProvider.notifier)
            .generateInstallmentChallans(
              saved,
              tuitionDiscountPercent: discount,
            );
      }
      if (!mounted) return;
      AppSnackbar.success(
        context,
        discount > 0
            ? 'Fee plan saved · challans issued with a '
                  '${discount.toStringAsFixed(0)}% tuition scholarship.'
            : 'Fee plan saved and challan created.',
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      AppSnackbar.error(context, 'Could not save the fee plan: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final studentsAsync = _hasFixedTarget
        ? null
        : ref
              .watch(studentsWithoutPlanProvider)
              .whenData(
                (list) => [
                  for (final s in list) (s, '${s.name} — ${s.className}'),
                ],
              );

    return _PlanFormScaffold(
      title: _isEdit ? 'Edit Student Fee Plan' : 'New Student Fee Plan',
      subtitle:
          'Overrides the class plan for this student, and issues one challan '
          'per instalment on save.',
      breadcrumbs: const ['Finance', 'Student Fee Plan'],
      submitLabel: _isEdit ? 'Save' : 'Create',
      submitting: _submitting,
      onSubmit: _submit,
      children: [
        if (_hasFixedTarget) ...[
          _FixedTargetField(
            label: 'Student',
            value:
                widget.existing?.studentName ?? widget.forStudent?.name ?? '',
            sub: widget.existing?.className ?? widget.forStudent?.className,
          ),
          const SizedBox(height: 16),
        ],
        AppFormBuilder(
          key: _builderKey,
          formKey: _formKey,
          fields: _fields(studentsAsync),
          initialValues: _initialValues,
        ),
      ],
    );
  }
}

/// Page chrome shared by both fee-plan forms: standard [PageScaffold] header,
/// the form in one card, and a right-aligned Cancel / Save bar at the foot —
/// the same shape the Staff and Student form pages use.
class _PlanFormScaffold extends StatelessWidget {
  const _PlanFormScaffold({
    required this.title,
    required this.subtitle,
    required this.breadcrumbs,
    required this.submitLabel,
    required this.submitting,
    required this.onSubmit,
    required this.children,
  });

  final String title;
  final String subtitle;
  final List<String> breadcrumbs;
  final String submitLabel;
  final bool submitting;
  final VoidCallback onSubmit;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Scaffold(
      backgroundColor: t.bg,
      body: SafeArea(
        child: PageScaffold(
          title: title,
          subtitle: subtitle,
          breadcrumbs: breadcrumbs,
          icon: Icons.payments_rounded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: children,
                ),
              ),
              const SizedBox(height: 20),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                runSpacing: 8,
                children: [
                  AppButton(
                    label: 'Cancel',
                    variant: AppButtonVariant.text,
                    onPressed: submitting
                        ? null
                        : () => Navigator.of(context).pop(),
                  ),
                  AppButton(
                    label: submitLabel,
                    loading: submitting,
                    onPressed: submitting ? null : onSubmit,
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

// ── Small shared bits ────────────────────────────────────────────────────────

class _FixedTargetField extends StatelessWidget {
  const _FixedTargetField({required this.label, required this.value, this.sub});

  final String label;
  final String value;
  final String? sub;

  @override
  Widget build(BuildContext context) {
    return InputDecorator(
      decoration: InputDecoration(labelText: label, isDense: true),
      child: Text(sub == null ? value : '$value — $sub'),
    );
  }
}
