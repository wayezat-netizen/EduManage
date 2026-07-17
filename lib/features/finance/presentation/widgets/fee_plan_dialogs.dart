/// The create/edit dialogs for fee plans, shared by the Class Fee Plan /
/// Student Fee Plan screens AND the New Classes / New Admission work queues (a
/// queue row opens the same dialog pre-targeted at that class/student). Built
/// on the shared [FeeCategoryFields]... no — built on [AppFormBuilder]'s
/// schema so the fee grid, class/student picker, and submit/loading/feedback
/// flow are all the one shared pattern instead of a hand-rolled dialog.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/fee_plan.dart';
import '../../domain/entities/finance_refs.dart';
import '../controllers/challan_controller.dart';
import '../controllers/fee_plan_controllers.dart';

const _schoolId = 'demo-school';

/// Opens the class-plan dialog. Pass [existing] to edit, or [forClass] to
/// create a plan for a specific class; pass neither to pick a class inline.
Future<void> showClassPlanDialog(
  BuildContext context, {
  FeePlan? existing,
  ClassRef? forClass,
}) => showDialog<void>(
  context: context,
  builder: (_) => _ClassPlanDialog(existing: existing, forClass: forClass),
);

/// Opens the student-plan dialog. Pass [existing] to edit, or [forStudent] to
/// create a plan for a specific student.
Future<void> showStudentPlanDialog(
  BuildContext context, {
  FeePlan? existing,
  StudentRef? forStudent,
}) => showDialog<void>(
  context: context,
  builder: (_) =>
      _StudentPlanDialog(existing: existing, forStudent: forStudent),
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

class _ClassPlanDialog extends ConsumerStatefulWidget {
  const _ClassPlanDialog({this.existing, this.forClass});

  final FeePlan? existing;
  final ClassRef? forClass;

  @override
  ConsumerState<_ClassPlanDialog> createState() => _ClassPlanDialogState();
}

class _ClassPlanDialogState extends ConsumerState<_ClassPlanDialog> {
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

    return AppDialog(
      title: _isEdit ? 'Edit Class Fee Plan' : 'New Class Fee Plan',
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_hasFixedTarget) ...[
              _FixedTargetField(
                label: 'Class',
                value:
                    widget.existing?.className ?? widget.forClass?.name ?? '',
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
        ),
      ),
      actions: [
        AppButton(
          label: 'Cancel',
          variant: AppButtonVariant.text,
          onPressed: _submitting ? null : () => Navigator.of(context).pop(),
        ),
        AppButton(
          label: _isEdit ? 'Save' : 'Create',
          loading: _submitting,
          onPressed: _submitting ? null : _submit,
        ),
      ],
    );
  }
}

// ── Student plan ─────────────────────────────────────────────────────────────

class _StudentPlanDialog extends ConsumerStatefulWidget {
  const _StudentPlanDialog({this.existing, this.forStudent});

  final FeePlan? existing;
  final StudentRef? forStudent;

  @override
  ConsumerState<_StudentPlanDialog> createState() => _StudentPlanDialogState();
}

class _StudentPlanDialogState extends ConsumerState<_StudentPlanDialog> {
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
      if (saved != null && saved.installments != null) {
        await ref
            .read(challanControllerProvider.notifier)
            .generateInstallmentChallans(saved);
      }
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
    final studentsAsync = _hasFixedTarget
        ? null
        : ref
              .watch(studentsWithoutPlanProvider)
              .whenData(
                (list) => [
                  for (final s in list) (s, '${s.name} — ${s.className}'),
                ],
              );

    return AppDialog(
      title: _isEdit ? 'Edit Student Fee Plan' : 'New Student Fee Plan',
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_hasFixedTarget) ...[
              _FixedTargetField(
                label: 'Student',
                value:
                    widget.existing?.studentName ??
                    widget.forStudent?.name ??
                    '',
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
        ),
      ),
      actions: [
        AppButton(
          label: 'Cancel',
          variant: AppButtonVariant.text,
          onPressed: _submitting ? null : () => Navigator.of(context).pop(),
        ),
        AppButton(
          label: _isEdit ? 'Save' : 'Create',
          loading: _submitting,
          onPressed: _submitting ? null : _submit,
        ),
      ],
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
