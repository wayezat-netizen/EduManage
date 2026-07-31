/// New Admission — the finance work queue of newly admitted students still
/// needing a per-student fee plan (audit §B.4 "New Admission"). Each row opens
/// the student-plan dialog pre-targeted at that student.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/finance_refs.dart';
import '../controllers/fee_plan_controllers.dart';
import '../widgets/fee_plan_forms.dart';

class NewAdmissionPage extends ConsumerWidget {
  const NewAdmissionPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final students = ref.watch(studentsProvider);
    return PageScaffold(
      title: 'New Admission',
      subtitle:
          'Create, review, and edit fee details for newly admitted students.',
      icon: Icons.person_add_rounded,
      child: AsyncView<List<StudentRef>>(
        value: students,
        refresh: studentsProvider,
        emptyIcon: Icons.check_circle_outline_rounded,
        emptyTitle: 'No admissions found',
        builder: (list) => AppDataTable<StudentRef>(
          rows: list,
          initialSortColumn: 0,
          itemLabel: 'students',
          emptyIcon: Icons.check_circle_outline_rounded,
          emptyTitle: 'No admissions found',
          columns: [
            AppColumn(
              label: 'Sr#',
              cell: (s) => ValueCell(_serial(s), muted: true),
            ),
            AppColumn(
              label: 'Name',
              // An initials avatar makes a long roster scannable by face
              // rather than by reading every row's first column.
              // No Flexible here: a flexible child makes the row's intrinsic
              // width unmeasurable, and DataTable sizes its columns from
              // exactly that measurement. NameCell caps its own width.
              cell: (s) => Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Avatar.forName(s.name, size: 32),
                  const SizedBox(width: 10),
                  NameCell(s.name, subtitle: _rollNo(s)),
                ],
              ),
              sortBy: (s) => s.name,
            ),
            AppColumn(label: 'Roll No.', cell: (s) => ValueCell(_rollNo(s))),
            AppColumn(
              label: 'Class',
              cell: (s) => TagCell(s.className),
              sortBy: (s) => s.className,
            ),
            AppColumn(
              label: 'Father Name',
              cell: (s) => ValueCell(_fatherName(s)),
            ),
            AppColumn(
              label: 'Actions',
              cell: (s) => Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextButton(
                    onPressed: () => _showStudentDetails(context, s),
                    child: const Text('View'),
                  ),
                  const SizedBox(width: 4),
                  AppButton(
                    label: 'Edit Fee',
                    icon: Icons.payments_rounded,
                    variant: AppButtonVariant.ghost,
                    onPressed: () =>
                        showStudentPlanForm(context, forStudent: s),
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
      icon: Icons.badge_rounded,
      // The same four facts, laid out as a labelled record with the student's
      // avatar on top, rather than four sentences to read through.
      content: Column(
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
          _DetailRow('Roll No.', _rollNo(student)),
          _DetailRow('Class', student.className),
          _DetailRow('Father Name', _fatherName(student)),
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

/// One `label · value` line of the admission details dialog.
class _DetailRow extends StatelessWidget {
  const _DetailRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          SizedBox(
            width: 110,
            child: Text(label, style: TextStyle(fontSize: 12.5, color: t.gray)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: t.text,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
