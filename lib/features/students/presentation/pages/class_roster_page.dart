/// Class Roster — every student placed in one class, with the lifecycle
/// actions (edit, expel/left, freeze, graduate, transfer) an admin or class
/// teacher performs from the list.
///
/// Pushed as its own route from the Teacher module's Classes page, so it wraps
/// its body in a [Scaffold]; the body itself is a plain [PageScaffold] and an
/// [AppDataTable], the same chrome and the same table primitive as every other
/// list screen in the app.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../data/repositories/mock/mock_student_data.dart';
import '../../domain/entities/student.dart';
import '../../domain/repositories/student_repository.dart';
import '../controllers/student_providers.dart';
import '../widgets/student_form_dialog.dart';
import 'student_detail_page.dart';

class ClassRosterPage extends ConsumerWidget {
  const ClassRosterPage({
    super.key,
    required this.classId,
    required this.className,
  });

  final String classId;
  final String className;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final rosterAsync = ref.watch(classRosterProvider(classId));

    return Scaffold(
      backgroundColor: t.bg,
      body: SafeArea(
        child: PageScaffold(
          title: className,
          subtitle: 'Enrolled students, their placement and lifecycle actions.',
          breadcrumbs: ['Classes', className],
          icon: Icons.groups_rounded,
          actions: [
            OutlinedButton.icon(
              onPressed: () => Navigator.of(context).maybePop(),
              icon: const Icon(Icons.arrow_back_rounded, size: 18),
              label: const Text('Back'),
            ),
          ],
          child: AsyncView<List<Student>>(
            value: rosterAsync,
            refresh: classRosterProvider(classId),
            emptyIcon: Icons.person_off_rounded,
            emptyTitle: 'No students in this class',
            emptyMessage:
                'Nobody is placed in this class yet. Students appear here once '
                'they are admitted and assigned to it.',
            builder: (students) => AppDataTable<Student>(
              rows: students,
              rowsPerPage: 12,
              initialSortColumn: 0,
              itemLabel: 'students',
              emptyIcon: Icons.person_off_rounded,
              emptyTitle: 'No students in this class',
              columns: _columns(context, ref, t),
            ),
          ),
        ),
      ),
    );
  }

  List<AppColumn<Student>> _columns(
    BuildContext context,
    WidgetRef ref,
    AppTokens t,
  ) => [
    AppColumn(
      label: 'Name',
      sortBy: (s) => s.fullName.toLowerCase(),
      cell: (s) => InkWell(
        onTap: () => Navigator.of(
          context,
        ).push<void>(appPageRoute((_) => StudentDetailPage(student: s))),
        borderRadius: BorderRadius.circular(t.radiusSm),
        child: NameCell(
          s.fullName,
          subtitle: s.registrationNumber,
          icon: Icons.person_rounded,
        ),
      ),
    ),
    AppColumn(
      label: 'Roll #',
      sortBy: (s) => s.rollNumber ?? '',
      cell: (s) => ValueCell(s.rollNumber),
    ),
    AppColumn(
      label: 'Father',
      sortBy: (s) => s.fatherName ?? '',
      cell: (s) => ValueCell(s.fatherName),
    ),
    AppColumn(
      label: 'Guardian Phone',
      sortBy: (s) => s.guardianPhone ?? '',
      cell: (s) => ValueCell(s.guardianPhone, maxWidth: 180),
    ),
    AppColumn(
      label: 'Status',
      sortBy: (s) => s.status,
      cell: (s) => StatusBadge.forStatus(s.status),
    ),
    AppColumn(
      label: 'Actions',
      cell: (s) => RowActions([
        RowAction(
          icon: Icons.visibility_outlined,
          tooltip: 'View full record',
          onPressed: () => Navigator.of(
            context,
          ).push<void>(appPageRoute((_) => StudentDetailPage(student: s))),
        ),
        RowAction(
          icon: Icons.edit_outlined,
          tooltip: 'Edit student',
          onPressed: () => _editStudent(context, ref, s),
        ),
        RowAction(
          icon: Icons.swap_horiz_rounded,
          tooltip: 'Transfer to another class',
          onPressed: () => _showTransferDialog(context, ref, s),
        ),
        RowAction(
          icon: Icons.ac_unit_rounded,
          tooltip: 'Freeze record',
          onPressed: () => _confirmAndSetStatus(
            context,
            ref,
            s,
            newStatus: StudentStatus.frozen,
            title: 'Freeze record',
            message:
                'Put ${s.fullName} on a temporary hold? They stay on the roster '
                'but are excluded from active lists.',
            reasonPrompt: true,
          ),
        ),
        RowAction(
          icon: Icons.school_outlined,
          tooltip: 'Mark as graduated',
          onPressed: () => _confirmAndSetStatus(
            context,
            ref,
            s,
            newStatus: StudentStatus.graduated,
            title: 'Mark as graduated',
            message: 'Mark ${s.fullName} as graduated?',
            askGraduationYear: true,
          ),
        ),
        RowAction(
          icon: Icons.person_remove_outlined,
          tooltip: 'Expel / mark as left',
          danger: true,
          onPressed: () => _confirmAndSetStatus(
            context,
            ref,
            s,
            newStatus: StudentStatus.expelled,
            title: 'Confirm expel / left',
            message:
                'Mark ${s.fullName} as left or expelled? This removes them from '
                'the active roster.',
            reasonPrompt: true,
          ),
        ),
      ]),
    ),
  ];

  Future<void> _editStudent(
    BuildContext context,
    WidgetRef ref,
    Student student,
  ) async {
    await Navigator.of(
      context,
    ).push<void>(appPageRoute((_) => StudentFormDialog(existing: student)));
    ref.invalidate(classRosterProvider(classId));
  }

  Future<void> _confirmAndSetStatus(
    BuildContext context,
    WidgetRef ref,
    Student student, {
    required String newStatus,
    required String title,
    required String message,
    bool reasonPrompt = false,
    bool askGraduationYear = false,
  }) async {
    final reasonController = TextEditingController();
    final yearController = TextEditingController(
      text: DateTime.now().year.toString(),
    );

    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(title),
          content: SizedBox(
            width: responsiveDialogWidth(ctx, 420),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(message),
                if (reasonPrompt) ...[
                  const SizedBox(height: 14),
                  TextField(
                    controller: reasonController,
                    autofocus: true,
                    decoration: const InputDecoration(labelText: 'Reason'),
                  ),
                ],
                if (askGraduationYear) ...[
                  const SizedBox(height: 14),
                  TextField(
                    controller: yearController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Graduation Year',
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Confirm'),
            ),
          ],
        ),
      );

      if (confirmed != true) return;

      final repo = ref.read(studentRepositoryProvider);
      try {
        await repo.setStatus(
          id: student.id,
          status: newStatus,
          expulsionReason: newStatus == StudentStatus.expelled
              ? reasonController.text
              : null,
          freezeReason: newStatus == StudentStatus.frozen
              ? reasonController.text
              : null,
          graduationYear: newStatus == StudentStatus.graduated
              ? int.tryParse(yearController.text)
              : null,
        );
        ref.invalidate(classRosterProvider(classId));
        ref.invalidate(studentsProvider);
        if (context.mounted) AppSnackbar.success(context, 'Status updated.');
      } catch (e) {
        if (context.mounted) {
          AppSnackbar.error(context, 'Could not update status: $e');
        }
      }
    } finally {
      // Owned here, so disposed here — whatever path the dialog exits by.
      reasonController.dispose();
      yearController.dispose();
    }
  }

  /// Rebuilds a [StudentInput] from an existing [Student] so `updateStudent`
  /// can be called for non-lifecycle edits (here: just changing classId).
  StudentInput _toInput(Student s, {String? classId}) {
    return StudentInput(
      fullName: s.fullName,
      firstName: s.firstName,
      lastName: s.lastName,
      bFormCnic: s.bFormCnic,
      nationality: s.nationality,
      email: s.email,
      gender: s.gender,
      dateOfBirth: s.dateOfBirth,
      rollNumber: s.rollNumber,
      registrationNumber: s.registrationNumber,
      classId: classId ?? s.classId,
      sectionId: s.sectionId,
      admissionDate: s.admissionDate,
      entryTestDate: s.entryTestDate,
      entryTestResult: s.entryTestResult,
      marksPercent: s.marksPercent,
      hasScholarship: s.hasScholarship,
      isHostelStudent: s.isHostelStudent,
      fatherName: s.fatherName,
      fatherCnic: s.fatherCnic,
      fatherJob: s.fatherJob,
      motherName: s.motherName,
      motherJob: s.motherJob,
      guardianPhone: s.guardianPhone,
      address: s.address,
    );
  }

  Future<void> _showTransferDialog(
    BuildContext context,
    WidgetRef ref,
    Student student,
  ) async {
    final classesAsync = ref.read(classesListProvider);
    final classes = classesAsync.asData?.value ?? [];

    String? targetClassId;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text('Transfer ${student.fullName}'),
          content: SizedBox(
            width: responsiveDialogWidth(ctx, 420),
            child: DropdownButtonFormField<String>(
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'New class'),
              items: classes
                  .where((c) => c['id'] != classId)
                  .map(
                    (c) => DropdownMenuItem<String>(
                      value: c['id'] as String,
                      child: Text(c['name'] as String),
                    ),
                  )
                  .toList(),
              onChanged: (val) => setState(() => targetClassId = val),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: targetClassId == null
                  ? null
                  : () => Navigator.pop(ctx, true),
              child: const Text('Transfer'),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true || targetClassId == null) return;

    final repo = ref.read(studentRepositoryProvider);
    try {
      await repo.updateStudent(
        id: student.id,
        input: _toInput(student, classId: targetClassId),
        status: student.status,
      );
      ref.invalidate(classRosterProvider(classId));
      ref.invalidate(studentsProvider);
      if (context.mounted) AppSnackbar.success(context, 'Student transferred.');
    } catch (e) {
      if (context.mounted) {
        AppSnackbar.error(context, 'Could not transfer student: $e');
      }
    }
  }
}
