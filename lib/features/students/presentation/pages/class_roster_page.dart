import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/student.dart';
import '../controllers/student_providers.dart';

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
      appBar: AppBar(
        backgroundColor: t.surface,
        foregroundColor: t.text,
        title: Text(className),
      ),
      body: rosterAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => EmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Could not load roster',
          message: '$e',
          action: FilledButton(
            onPressed: () => ref.invalidate(classRosterProvider(classId)),
            child: const Text('Retry'),
          ),
        ),
        data: (students) {
          if (students.isEmpty) {
            return const EmptyState(
              icon: Icons.people_outline_rounded,
              title: 'Is class mein koi student nahi hai.',
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: students.length,
            itemBuilder: (context, index) {
              final s = students[index];
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _RosterCard(
                  srNo: index + 1,
                  student: s,
                  onAction: (action) =>
                      _handleAction(context, ref, s, action),
                ),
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
        // TODO: hook up to the existing edit-student dialog/route.
        break;
      case _RosterAction.expel:
        await _confirmAndUpdateStatus(
          context, ref, student,
          newStatus: 'expelled',
          title: 'Expel / Left Confirm Karein',
          message:
              '${student.fullName} ko "Left/Expelled" mark karna chahte hain? '
              'Ye reverse nahi hoga.',
          destructive: true,
        );
      case _RosterAction.freeze:
        await _confirmAndUpdateStatus(
          context, ref, student,
          newStatus: 'frozen',
          title: 'Freeze Confirm Karein',
          message: '${student.fullName} ka record freeze karna chahte hain?',
        );
      case _RosterAction.graduate:
        await _confirmAndUpdateStatus(
          context, ref, student,
          newStatus: 'graduated',
          title: 'Graduate Confirm Karein',
          message: '${student.fullName} ko "Graduated" mark karna chahte hain?',
        );
      case _RosterAction.transfer:
        await _showTransferDialog(context, ref, student);
    }
  }

  Future<void> _confirmAndUpdateStatus(
    BuildContext context,
    WidgetRef ref,
    Student student, {
    required String newStatus,
    required String title,
    required String message,
    bool destructive = false,
  }) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: title,
      message: message,
      confirmLabel: 'Confirm',
      destructive: destructive,
    );
    if (!confirmed) return;
    if (!context.mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    final t = Theme.of(context).extension<AppTokens>()!;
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
      if (student.sectionId != null) {
        ref.invalidate(classesForSectionProvider(student.sectionId!));
      }
      messenger.showSnackBar(
        SnackBar(content: const Text('Status update ho gaya.'), backgroundColor: t.green),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Failed: $e'), backgroundColor: t.red),
      );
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
        builder: (ctx, setLocal) => AlertDialog(
          title: Text('${student.fullName} ko Transfer Karein'),
          content: DropdownButtonFormField<String>(
            decoration: const InputDecoration(labelText: 'Nayi Class Chunein'),
            items: classes
                .where((c) => c['id'] != classId)
                .map((c) => DropdownMenuItem<String>(
                      value: c['id'] as String,
                      child: Text(c['name'] as String),
                    ))
                .toList(),
            onChanged: (val) => setLocal(() => targetClassId = val),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel')),
            FilledButton(
              onPressed:
                  targetClassId == null ? null : () => Navigator.pop(ctx, true),
              child: const Text('Transfer'),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true || targetClassId == null) return;
    if (!context.mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    final t = Theme.of(context).extension<AppTokens>()!;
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
      if (student.sectionId != null) {
        ref.invalidate(classesForSectionProvider(student.sectionId!));
      }
      messenger.showSnackBar(
        SnackBar(content: const Text('Transfer ho gaya.'), backgroundColor: t.green),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Failed: $e'), backgroundColor: t.red),
      );
    }
  }
}

enum _RosterAction { edit, expel, freeze, graduate, transfer }

class _RosterCard extends StatelessWidget {
  const _RosterCard({
    required this.srNo,
    required this.student,
    required this.onAction,
  });

  final int srNo;
  final Student student;
  final void Function(_RosterAction) onAction;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return AppCard(
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: t.royal.withValues(alpha: 0.12),
            child: Text(
              '$srNo',
              style: TextStyle(color: t.royal, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  student.fullName,
                  style: TextStyle(color: t.text, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  'Roll No: ${student.rollNumber ?? "-"}  •  Father: '
                  '${student.guardianName ?? "-"}',
                  style: TextStyle(color: t.gray, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          StatusBadge.forStatus(student.status),
          PopupMenuButton<_RosterAction>(
            icon: Icon(Icons.more_vert_rounded, color: t.gray),
            onSelected: onAction,
            itemBuilder: (ctx) => const [
              PopupMenuItem(value: _RosterAction.edit, child: Text('Edit')),
              PopupMenuItem(value: _RosterAction.expel, child: Text('Expel / Left')),
              PopupMenuItem(value: _RosterAction.freeze, child: Text('Freeze')),
              PopupMenuItem(value: _RosterAction.graduate, child: Text('Graduate')),
              PopupMenuItem(value: _RosterAction.transfer, child: Text('Transfer')),
            ],
          ),
        ],
      ),
    );
  }
}