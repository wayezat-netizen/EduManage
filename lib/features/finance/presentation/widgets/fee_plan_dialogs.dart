/// The create/edit dialogs for fee plans, shared by the Class Fee Plan /
/// Student Fee Plan screens AND the New Classes / New Admission work queues (a
/// queue row opens the same dialog pre-targeted at that class/student). Built
/// on the shared [FeeCategoryFields] so the fee grid is defined exactly once.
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
}) =>
    showDialog<void>(
      context: context,
      builder: (_) => _ClassPlanDialog(existing: existing, forClass: forClass),
    );

/// Opens the student-plan dialog. Pass [existing] to edit, or [forStudent] to
/// create a plan for a specific student.
Future<void> showStudentPlanDialog(
  BuildContext context, {
  FeePlan? existing,
  StudentRef? forStudent,
}) =>
    showDialog<void>(
      context: context,
      builder: (_) =>
          _StudentPlanDialog(existing: existing, forStudent: forStudent),
    );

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
  late final FeeCategoryControllers _fees;
  late final TextEditingController _increase;
  ClassRef? _selectedClass;
  var _submitting = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _fees = FeeCategoryControllers(
      e == null
          ? const FeeCategoryData()
          : FeeCategoryData(
              admission: e.admission,
              annual: e.annual,
              security: e.security,
              tuition: e.tuition,
              lab: e.lab,
              sport: e.sport,
              exam: e.exam,
              other: e.other,
              lateFee: e.lateFee,
            ),
    );
    _increase = TextEditingController(
      text: e?.increaseFeePercent == null
          ? ''
          : e!.increaseFeePercent!.toStringAsFixed(0),
    );
    if (widget.forClass != null) {
      _selectedClass = widget.forClass;
    }
  }

  @override
  void dispose() {
    _fees.dispose();
    _increase.dispose();
    super.dispose();
  }

  bool get _isEdit => widget.existing != null;

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final existing = widget.existing;
    final className =
        existing?.className ?? _selectedClass?.name ?? '';
    final classId = existing?.classId ?? _selectedClass?.id;
    if (className.isEmpty) return;

    setState(() => _submitting = true);
    final fees = _fees.read();
    final plan = FeePlan(
      id: existing?.id ?? '',
      schoolId: _schoolId,
      scope: PlanScope.classPlan,
      classId: classId,
      className: className,
      admission: fees.admission,
      annual: fees.annual,
      security: fees.security,
      tuition: fees.tuition,
      lab: fees.lab,
      sport: fees.sport,
      exam: fees.exam,
      other: fees.other,
      lateFee: fees.lateFee,
      increaseFeePercent: double.tryParse(_increase.text.trim()),
    );
    await ref.read(classFeePlanControllerProvider.notifier).save(plan);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_isEdit ? 'Edit Class Fee Plan' : 'New Class Fee Plan'),
      content: SizedBox(
        width: responsiveDialogWidth(context),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_isEdit || widget.forClass != null)
                  _FixedTargetField(
                    label: 'Class',
                    value: widget.existing?.className ??
                        widget.forClass?.name ??
                        '',
                  )
                else
                  _ClassPicker(
                    selected: _selectedClass,
                    onChanged: (c) => setState(() => _selectedClass = c),
                  ),
                const SizedBox(height: 16),
                const _SectionLabel('Fee Categories'),
                const SizedBox(height: 12),
                FeeCategoryFields(controllers: _fees),
                const SizedBox(height: 16),
                SizedBox(
                  width: 200,
                  child: TextFormField(
                    controller: _increase,
                    decoration: const InputDecoration(
                      labelText: 'Increase in Fee (%)',
                      suffixText: '%',
                      isDense: true,
                    ),
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _submitting ? null : _submit,
          child: _submitting
              ? const _BtnSpinner()
              : Text(_isEdit ? 'Save' : 'Create'),
        ),
      ],
    );
  }
}

class _ClassPicker extends ConsumerWidget {
  const _ClassPicker({required this.selected, required this.onChanged});

  final ClassRef? selected;
  final ValueChanged<ClassRef?> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final classes = ref.watch(classesWithoutPlanProvider);
    return classes.when(
      loading: () => const LinearProgressIndicator(),
      error: (e, _) => Text('Could not load classes: $e'),
      data: (list) => DropdownButtonFormField<ClassRef>(
        initialValue: selected,
        decoration: const InputDecoration(labelText: 'Class', isDense: true),
        items: [
          for (final c in list)
            DropdownMenuItem(value: c, child: Text(c.name)),
        ],
        onChanged: onChanged,
        validator: (v) => v == null ? 'Select a class' : null,
      ),
    );
  }
}

// ── Student plan ─────────────────────────────────────────────────────────────

class _StudentPlanDialog extends ConsumerStatefulWidget {
  const _StudentPlanDialog({this.existing, this.forStudent});

  final FeePlan? existing;
  final StudentRef? forStudent;

  @override
  ConsumerState<_StudentPlanDialog> createState() =>
      _StudentPlanDialogState();
}

class _StudentPlanDialogState extends ConsumerState<_StudentPlanDialog> {
  final _formKey = GlobalKey<FormState>();
  late final FeeCategoryControllers _fees;
  late final TextEditingController _installments;
  StudentRef? _selectedStudent;
  var _submitting = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _fees = FeeCategoryControllers(
      e == null
          ? const FeeCategoryData()
          : FeeCategoryData(
              admission: e.admission,
              annual: e.annual,
              security: e.security,
              tuition: e.tuition,
              lab: e.lab,
              sport: e.sport,
              exam: e.exam,
              other: e.other,
              lateFee: e.lateFee,
            ),
    );
    _installments = TextEditingController(
      text: e?.installments?.toString() ?? '',
    );
    if (widget.forStudent != null) {
      _selectedStudent = widget.forStudent;
    }
  }

  @override
  void dispose() {
    _fees.dispose();
    _installments.dispose();
    super.dispose();
  }

  bool get _isEdit => widget.existing != null;

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final existing = widget.existing;
    final studentName =
        existing?.studentName ?? _selectedStudent?.name;
    final studentId = existing?.studentId ?? _selectedStudent?.id;
    final className =
        existing?.className ?? _selectedStudent?.className ?? '';
    if (studentId == null || studentName == null) return;

    setState(() => _submitting = true);
    final fees = _fees.read();
    final plan = FeePlan(
      id: existing?.id ?? '',
      schoolId: _schoolId,
      scope: PlanScope.studentPlan,
      classId: existing?.classId,
      className: className,
      studentId: studentId,
      studentName: studentName,
      admission: fees.admission,
      annual: fees.annual,
      security: fees.security,
      tuition: fees.tuition,
      lab: fees.lab,
      sport: fees.sport,
      exam: fees.exam,
      other: fees.other,
      lateFee: fees.lateFee,
      installments: int.tryParse(_installments.text.trim()),
    );
    final saved =
        await ref.read(studentFeePlanControllerProvider.notifier).save(plan);
    // Saving a plan with an installment count auto-generates its challan rows
    // (audit §B.4: "each installment auto-generates its own challan row").
    if (saved != null && saved.installments != null) {
      await ref
          .read(challanControllerProvider.notifier)
          .generateInstallmentChallans(saved);
    }
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_isEdit ? 'Edit Student Fee Plan' : 'New Student Fee Plan'),
      content: SizedBox(
        width: responsiveDialogWidth(context),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_isEdit || widget.forStudent != null)
                  _FixedTargetField(
                    label: 'Student',
                    value: widget.existing?.studentName ??
                        widget.forStudent?.name ??
                        '',
                    sub: widget.existing?.className ??
                        widget.forStudent?.className,
                  )
                else
                  _StudentPicker(
                    selected: _selectedStudent,
                    onChanged: (s) => setState(() => _selectedStudent = s),
                  ),
                const SizedBox(height: 16),
                const _SectionLabel('Fee Categories'),
                const SizedBox(height: 12),
                FeeCategoryFields(controllers: _fees),
                const SizedBox(height: 16),
                SizedBox(
                  width: 200,
                  child: TextFormField(
                    controller: _installments,
                    decoration: const InputDecoration(
                      labelText: 'No. of Installments',
                      isDense: true,
                    ),
                    keyboardType: TextInputType.number,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _submitting ? null : _submit,
          child: _submitting
              ? const _BtnSpinner()
              : Text(_isEdit ? 'Save' : 'Create'),
        ),
      ],
    );
  }
}

class _StudentPicker extends ConsumerWidget {
  const _StudentPicker({required this.selected, required this.onChanged});

  final StudentRef? selected;
  final ValueChanged<StudentRef?> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final students = ref.watch(studentsWithoutPlanProvider);
    return students.when(
      loading: () => const LinearProgressIndicator(),
      error: (e, _) => Text('Could not load students: $e'),
      data: (list) => DropdownButtonFormField<StudentRef>(
        initialValue: selected,
        decoration: const InputDecoration(labelText: 'Student', isDense: true),
        items: [
          for (final s in list)
            DropdownMenuItem(
              value: s,
              child: Text('${s.name} — ${s.className}'),
            ),
        ],
        onChanged: onChanged,
        validator: (v) => v == null ? 'Select a student' : null,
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

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
    );
  }
}

class _BtnSpinner extends StatelessWidget {
  const _BtnSpinner();

  @override
  Widget build(BuildContext context) => const SizedBox(
        width: 16,
        height: 16,
        child: CircularProgressIndicator(strokeWidth: 2),
      );
}
