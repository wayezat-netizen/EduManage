import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../controllers/student_providers.dart';
import '../../domain/entities/student.dart';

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
            return const Center(child: Text('No students in this class.'));
          }
          return ListView.separated(
            padding: const EdgeInsets.all(12),
            itemCount: students.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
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
        // TODO: hook up your existing edit-student route here
        break;
      case _RosterAction.expel:
        await _confirmAndUpdateStatus(
          context, ref, student,
          newStatus: 'expelled',
          title: 'Confirm Expel / Left',
          message: 'Mark ${student.fullName} as "Left/Expelled"? This cannot be undone.',
        );
        break;
      case _RosterAction.freeze:
        await _confirmAndUpdateStatus(
          context, ref, student,
          newStatus: 'frozen',
          title: 'Confirm Freeze',
          message: 'Freeze the record for ${student.fullName}?',
        );
        break;
      case _RosterAction.graduate:
        await _confirmAndUpdateStatus(
          context, ref, student,
          newStatus: 'graduated',
          title: 'Confirm Graduate',
          message: 'Mark ${student.fullName} as "Graduated"?',
        );
        break;
      case _RosterAction.transfer:
        await _showTransferDialog(context, ref, student);
        break;
    }
  }

  Future<void> _confirmAndUpdateStatus(
    BuildContext context,
    WidgetRef ref,
    Student student, {
    required String newStatus,
    required String title,
    required String message,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Confirm')),
        ],
      ),
    );

    if (confirmed != true) return;

    final repo = ref.read(studentRepositoryProvider);
    try {
      await repo.updateStudent(
        id: student.id,
        fullName: student.fullName,
        rollNumber: student.rollNumber,
        classId: student.classId,
        sectionId: student.sectionId,
        gender: student.gender,
        dateOfBirth: student.dateOfBirth,
        guardianName: student.guardianName,
        guardianPhone: student.guardianPhone,
        status: newStatus,
      );
      ref.invalidate(classRosterProvider(classId));
      ref.invalidate(classesForSectionProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Status updated.')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed: $e')),
        );
      }
    }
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
          content: DropdownButtonFormField<String>(
            decoration: const InputDecoration(labelText: 'Select New Class'),
            items: classes
                .where((c) => c['id'] != classId)
                .map((c) => DropdownMenuItem<String>(
                      value: c['id'] as String,
                      child: Text(c['name'] as String),
                    ))
                .toList(),
            onChanged: (val) => setState(() => targetClassId = val),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(
              onPressed: targetClassId == null ? null : () => Navigator.pop(ctx, true),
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
        fullName: student.fullName,
        rollNumber: student.rollNumber,
        classId: targetClassId,
        sectionId: student.sectionId,
        gender: student.gender,
        dateOfBirth: student.dateOfBirth,
        guardianName: student.guardianName,
        guardianPhone: student.guardianPhone,
        status: student.status,
      );
      ref.invalidate(classRosterProvider(classId));
      ref.invalidate(classesForSectionProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Transfer complete.')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed: $e')),
        );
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
      title: Text(student.fullName),
      subtitle: Text('Roll No: ${student.rollNumber ?? "-"}  •  Father: ${student.guardianName ?? "-"}'),
      trailing: PopupMenuButton<_RosterAction>(
        onSelected: onAction,
        itemBuilder: (ctx) => const [
          PopupMenuItem(value: _RosterAction.edit, child: Text('Edit')),
          PopupMenuItem(value: _RosterAction.expel, child: Text('Expel / Left')),
          PopupMenuItem(value: _RosterAction.freeze, child: Text('Freeze')),
          PopupMenuItem(value: _RosterAction.graduate, child: Text('Graduate')),
          PopupMenuItem(value: _RosterAction.transfer, child: Text('Transfer')),
        ],
      ),
    );
  }
}