/// Award-scholarship dialog (audit §B.4 step 1). Captures student, type, scope,
/// and either a percentage or a flat amount (mutually exclusive). New awards
/// start as [ScholarshipStatus.pending] and are approved on the Scholarships
/// Given queue.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/finance_refs.dart';
import '../../domain/entities/scholarship.dart';
import '../controllers/fee_plan_controllers.dart';
import '../controllers/scholarship_controller.dart';

const _schoolId = 'demo-school';

Future<void> showAwardScholarshipDialog(BuildContext context) =>
    showDialog<void>(
      context: context,
      builder: (_) => const _AwardScholarshipDialog(),
    );

enum _AwardMode { percentage, amount }

class _AwardScholarshipDialog extends ConsumerStatefulWidget {
  const _AwardScholarshipDialog();

  @override
  ConsumerState<_AwardScholarshipDialog> createState() =>
      _AwardScholarshipDialogState();
}

class _AwardScholarshipDialogState
    extends ConsumerState<_AwardScholarshipDialog> {
  final _formKey = GlobalKey<FormState>();
  final _value = TextEditingController();
  StudentRef? _student;
  ScholarshipType _type = ScholarshipType.needBased;
  ScholarshipScope _scope = ScholarshipScope.tuitionOnly;
  _AwardMode _mode = _AwardMode.percentage;
  var _submitting = false;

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

  @override
  Widget build(BuildContext context) {
    final students = ref.watch(studentsProvider);
    return AppDialog(
      title: 'Award Scholarship',
      width: 420,
      content: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                students.when(
                  loading: () => const LinearProgressIndicator(),
                  error: (e, _) => Text('Could not load students: $e'),
                  data: (list) => DropdownButtonFormField<StudentRef>(
                    initialValue: _student,
                    decoration: const InputDecoration(
                      labelText: 'Student',
                      isDense: true,
                    ),
                    items: [
                      for (final s in list)
                        DropdownMenuItem(
                          value: s,
                          child: Text('${s.name} — ${s.className}'),
                        ),
                    ],
                    onChanged: (s) => setState(() => _student = s),
                    validator: (v) => v == null ? 'Select a student' : null,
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
                      DropdownMenuItem(value: t, child: Text(t.label)),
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
                      DropdownMenuItem(value: s, child: Text(s.label)),
                  ],
                  onChanged: (s) => setState(() => _scope = s!),
                ),
                const SizedBox(height: 16),
                SegmentedButton<_AwardMode>(
                  segments: const [
                    ButtonSegment(
                      value: _AwardMode.percentage,
                      label: Text('Percentage'),
                      icon: Icon(Icons.percent_rounded),
                    ),
                    ButtonSegment(
                      value: _AwardMode.amount,
                      label: Text('Flat Amount'),
                      icon: Icon(Icons.payments_rounded),
                    ),
                  ],
                  selected: {_mode},
                  onSelectionChanged: (s) => setState(() => _mode = s.first),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _value,
                  decoration: InputDecoration(
                    labelText: _mode == _AwardMode.percentage
                        ? 'Percentage'
                        : 'Amount',
                    prefixText:
                        _mode == _AwardMode.amount ? 'Rs ' : null,
                    suffixText:
                        _mode == _AwardMode.percentage ? '%' : null,
                    isDense: true,
                  ),
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  validator: (v) {
                    final n = double.tryParse((v ?? '').trim());
                    if (n == null || n <= 0) return 'Enter a valid value';
                    if (_mode == _AwardMode.percentage && n > 100) {
                      return 'Max 100%';
                    }
                    return null;
                  },
                ),
              ],
            ),
          ),
        ),
      actions: [
        AppButton(
          label: 'Cancel',
          variant: AppButtonVariant.text,
          onPressed: _submitting ? null : () => Navigator.of(context).pop(),
        ),
        AppButton(
          label: 'Award',
          loading: _submitting,
          onPressed: _submitting ? null : _submit,
        ),
      ],
    );
  }
}
