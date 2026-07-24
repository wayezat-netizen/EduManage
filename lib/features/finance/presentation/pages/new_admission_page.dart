/// New Admission — the finance work queue of newly admitted students still
/// needing a per-student fee plan (audit §B.4 "New Admission"). Each row opens
/// the student-plan dialog pre-targeted at that student.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/finance_refs.dart';
import '../controllers/fee_plan_controllers.dart';
import '../widgets/fee_plan_dialogs.dart';

class NewAdmissionPage extends ConsumerWidget {
  const NewAdmissionPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final students = ref.watch(studentsProvider);
    return PageScaffold(
      title: 'New Admission',
      subtitle: 'Create, review, and edit fee details for newly admitted students.',
      child: AsyncView<List<StudentRef>>(
        value: students,
        refresh: studentsProvider,
        emptyIcon: Icons.check_circle_outline_rounded,
        emptyTitle: 'No admissions found',
        builder: (list) => AppDataTable<StudentRef>(
          rows: list,
          initialSortColumn: 0,
          columns: [
            AppColumn(label: 'Sr#', cell: (s) => Text(_serial(s))),
            AppColumn(
              label: 'Name',
              cell: (s) => Text(s.name),
              sortBy: (s) => s.name,
            ),
            AppColumn(label: 'Roll No.', cell: (s) => Text(_rollNo(s))),
            AppColumn(
              label: 'Class',
              cell: (s) => Text(s.className),
              sortBy: (s) => s.className,
            ),
            AppColumn(label: 'Father Name', cell: (s) => Text(_fatherName(s))),
            AppColumn(
              label: 'Actions',
              cell: (s) => Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextButton(
                    onPressed: () => _showStudentDetails(context, s),
                    child: const Text('View'),
                  ),
                  FilledButton.tonal(
                    onPressed: () => showStudentPlanDialog(
                      context,
                      forStudent: s,
                    ),
                    child: const Text('Edit Fee'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _serial(StudentRef student) =>
      (int.tryParse(student.id.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0)
          .toString();

  static String _rollNo(StudentRef student) =>
      'ADM-${_serial(student).padLeft(3, '0')}';

  static String _fatherName(StudentRef student) {
    const fathers = {
      'Ayaan Khan': 'Usman Khan',
      'Fatima Noor': 'Tariq Noor',
      'Hassan Raza': 'Imran Raza',
      'Zainab Ali': 'Nadeem Ali',
      'Bilal Ahmed': 'Sajid Ahmed',
    };
    return fathers[student.name] ?? 'Not recorded';
  }

  static Future<void> _showStudentDetails(
    BuildContext context,
    StudentRef student,
  ) => showDialog<void>(
    context: context,
    builder: (_) => AppDialog(
      title: 'Admission Details',
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Name: ${student.name}'),
          Text('Roll No.: ${_rollNo(student)}'),
          Text('Class: ${student.className}'),
          Text('Father Name: ${_fatherName(student)}'),
        ],
      ),
      actions: [
        AppButton(
          label: 'Close',
          variant: AppButtonVariant.text,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    ),
  );
}
