library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../students/domain/entities/student.dart';
import '../../../students/presentation/controllers/student_providers.dart';
import '../../../teachers/presentation/controllers/current_staff_provider.dart';
import '../../../teachers/presentation/controllers/staff_providers.dart';

class TeacherStudentsPage extends ConsumerStatefulWidget {
  const TeacherStudentsPage({super.key});

  @override
  ConsumerState<TeacherStudentsPage> createState() => _TeacherStudentsPageState();
}

class _TeacherStudentsPageState extends ConsumerState<TeacherStudentsPage> {
  String? _selectedClassId;
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final staffId = ref.watch(currentStaffIdProvider);

    if (staffId == null) {
      return const PageScaffold(
        title: 'My Students',
        subtitle: 'Students in your assigned classes.',
        child: EmptyState(icon: Icons.groups_rounded, title: 'No classes assigned'),
      );
    }

    final assignmentsAsync = ref.watch(teacherAssignmentsProvider(staffId));
    final studentsAsync = ref.watch(studentsProvider);

    return PageScaffold(
      title: 'My Students',
      subtitle: 'Students in your assigned classes.',
      icon: Icons.groups_rounded,
      child: assignmentsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => EmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Could not load your classes',
          message: '$e',
        ),
        data: (assignments) {
          if (assignments.isEmpty) {
            return const EmptyState(icon: Icons.groups_rounded, title: 'No classes assigned');
          }

          // Unique classes taught by this teacher (classId can be stored as
          // "baseClassId|weekday|period|room" for some rows — strip that).
          final myClassIds = <String, String>{}; // classId -> className
          for (final a in assignments) {
            final baseId = a.classId.split('|').first;
            myClassIds[baseId] = a.className;
          }

          _selectedClassId ??= myClassIds.keys.first;

          return studentsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => EmptyState(
              icon: Icons.error_outline_rounded,
              title: 'Could not load students',
              message: '$e',
            ),
            data: (allStudents) {
              // ONLY students whose classId is one this teacher actually teaches.
              var filtered = allStudents
                  .where((s) => myClassIds.containsKey(s.classId))
                  .toList();

              if (_selectedClassId != null) {
                filtered = filtered.where((s) => s.classId == _selectedClassId).toList();
              }

              if (_searchQuery.trim().isNotEmpty) {
                final q = _searchQuery.trim().toLowerCase();
                filtered = filtered.where((s) {
                  final nameMatch = s.fullName.toLowerCase().contains(q);
                  final rollMatch = (s.rollNumber ?? '').toLowerCase().contains(q);
                  return nameMatch || rollMatch;
                }).toList();
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppCard(
                    child: Wrap(
                      spacing: 16,
                      runSpacing: 12,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        SizedBox(
                          width: 240,
                          child: DropdownButtonFormField<String>(
                            initialValue: _selectedClassId,
                            isExpanded: true,
                            decoration: const InputDecoration(labelText: 'Class', isDense: true),
                            items: [
                              for (final entry in myClassIds.entries)
                                DropdownMenuItem(value: entry.key, child: Text(entry.value)),
                            ],
                            onChanged: (v) => setState(() => _selectedClassId = v),
                          ),
                        ),
                        SizedBox(
                          width: 260,
                          child: AppTextField(
                            label: 'Search Student',
                            controller: _searchController,
                            hintText: 'Name or roll no...',
                            onChanged: (v) => setState(() => _searchQuery = v),
                          ),
                        ),
                        Chip(
                          avatar: const Icon(Icons.person_rounded, size: 16),
                          label: Text('${filtered.length} Students'),
                          backgroundColor: t.bg,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (filtered.isEmpty)
                    const EmptyState(
                      icon: Icons.person_off_rounded,
                      title: 'No students found',
                      message: 'No student records match this class and search.',
                    )
                  else
                    for (final s in filtered) _StudentRow(student: s),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _StudentRow extends StatelessWidget {
  const _StudentRow({required this.student});
  final Student student;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AppCard(
        child: Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: t.royal.withValues(alpha: 0.12),
              child: Text(
                student.fullName.isNotEmpty ? student.fullName[0] : 'S',
                style: TextStyle(fontWeight: FontWeight.bold, color: t.royal),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(student.fullName, style: TextStyle(fontWeight: FontWeight.w700, color: t.text)),
                  Text(
                    'Roll #${student.rollNumber ?? "-"} - ${student.className ?? ""}',
                    style: TextStyle(fontSize: 12, color: t.gray),
                  ),
                ],
              ),
            ),
            const StatusBadge('ACTIVE', tone: BadgeTone.success),
          ],
        ),
      ),
    );
  }
}
