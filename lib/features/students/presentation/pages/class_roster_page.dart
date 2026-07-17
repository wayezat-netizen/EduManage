import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../controllers/student_providers.dart';
import '../../domain/entities/student.dart';
import '../../domain/repositories/student_repository.dart';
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
    final rosterAsync = ref.watch(classRosterProvider(classId));

    return Scaffold(
      appBar: AppBar(title: Text(className)),
      body: rosterAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (students) {
          if (students.isEmpty) {
            return const Center(
              child: Text('Is class mein koi student nahi hai.'),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(12),
            itemCount: students.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final s = students[index];
              return _StudentTile(
                srNo: index + 1,
                student: s,
                onAction: (action) => _handleAction(context, ref, s, action),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _handleAction(
    BuildContext context,
    WidgetRef ref,
    Student student,
    _RosterAction action,
  ) async {
    switch (action) {
      case _RosterAction.edit:
        // TODO: apna existing edit-student route yahan lagayein
        break;
      case _RosterAction.expel:
        await _confirmAndSetStatus(
          context,
          ref,
          student,
          newStatus: 'expelled',
          title: 'Expel / Left Confirm Karein',
          message:
              '${student.fullName} ko "Left/Expelled" mark karna chahte hain? Ye reverse nahi hoga.',
          reasonPrompt: true,
        );
        break;
      case _RosterAction.freeze:
        await _confirmAndSetStatus(
          context,
          ref,
          student,
          newStatus: 'frozen',
          title: 'Freeze Confirm Karein',
          message: '${student.fullName} ka record freeze karna chahte hain?',
          reasonPrompt: true,
        );
        break;
      case _RosterAction.graduate:
        await _confirmAndSetStatus(
          context,
          ref,
          student,
          newStatus: 'graduated',
          title: 'Graduate Confirm Karein',
          message: '${student.fullName} ko "Graduated" mark karna chahte hain?',
          askGraduationYear: true,
        );
        break;
      case _RosterAction.transfer:
        await _showTransferDialog(context, ref, student);
        break;
    }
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

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(message),
            if (reasonPrompt) ...[
              const SizedBox(height: 12),
              TextField(
                controller: reasonController,
                decoration: const InputDecoration(labelText: 'Reason'),
              ),
            ],
            if (askGraduationYear) ...[
              const SizedBox(height: 12),
              TextField(
                controller: yearController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Graduation Year'),
              ),
            ],
          ],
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
        expulsionReason: newStatus == 'expelled' ? reasonController.text : null,
        freezeReason: newStatus == 'frozen' ? reasonController.text : null,
        graduationYear: newStatus == 'graduated'
            ? int.tryParse(yearController.text)
            : null,
      );
      ref.invalidate(classRosterProvider(classId));
      ref.invalidate(classesForSectionProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Status update ho gaya.')));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed: $e')));
      }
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
          title: Text('${student.fullName} ko Transfer Karein'),
          content: DropdownButtonFormField<String>(
            decoration: const InputDecoration(labelText: 'Nayi Class Chunein'),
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
      ref.invalidate(classesForSectionProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Transfer ho gaya.')));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed: $e')));
      }
    }
  }
}

enum _RosterAction { edit, expel, freeze, graduate, transfer }

class _StudentTile extends StatelessWidget {
  const _StudentTile({
    required this.srNo,
    required this.student,
    required this.onAction,
  });

  final int srNo;
  final Student student;
  final void Function(_RosterAction) onAction;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: CircleAvatar(child: Text('$srNo')),
      title: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => StudentDetailPage(student: student),
          ),
        ),
        child: Text(
          student.fullName,
          style: const TextStyle(
            color: Colors.blue,
            fontWeight: FontWeight.w600,
            decoration: TextDecoration.underline,
          ),
        ),
      ),
      subtitle: Text(
        'Roll No: ${student.rollNumber ?? "-"}  •  Father: ${student.fatherName ?? "-"}',
      ),
      trailing: PopupMenuButton<_RosterAction>(
        onSelected: onAction,
        itemBuilder: (ctx) => const [
          PopupMenuItem(value: _RosterAction.edit, child: Text('Edit')),
          PopupMenuItem(
            value: _RosterAction.expel,
            child: Text('Expel / Left'),
          ),
          PopupMenuItem(value: _RosterAction.freeze, child: Text('Freeze')),
          PopupMenuItem(value: _RosterAction.graduate, child: Text('Graduate')),
          PopupMenuItem(value: _RosterAction.transfer, child: Text('Transfer')),
        ],
      ),
    );
  }
}
