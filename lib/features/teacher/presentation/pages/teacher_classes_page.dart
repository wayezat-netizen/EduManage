/// Teacher's own Classes page — lists every class the logged-in teacher is
/// assigned to, read live from Supabase via [teacherAssignmentsProvider].
/// Also serves the "My Students" nav entry, since a teacher's students are
/// just their classes' rosters grouped by class — one page, two nav paths.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../students/presentation/pages/class_roster_page.dart';
import '../../../teachers/domain/entities/teacher_assignment.dart';
import '../../../teachers/presentation/controllers/current_staff_provider.dart';
import '../../../teachers/presentation/controllers/staff_providers.dart';

class TeacherClassesPage extends ConsumerWidget {
  const TeacherClassesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final staffId = ref.watch(currentStaffIdProvider);

    // Heading + subtitle stay identical across loading / error / data states,
    // so every branch renders through this one shell.
    Widget shell(Widget body) => Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'My Classes',
            style: TextStyle(
              color: t.text,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Classes and subjects you currently teach.',
            style: TextStyle(color: t.gray, fontSize: 13),
          ),
          const SizedBox(height: 20),
          Expanded(child: body),
        ],
      ),
    );

    if (staffId == null) {
      return shell(
        const EmptyState(
          icon: Icons.class_outlined,
          title: 'No classes assigned',
        ),
      );
    }

    final assignmentsAsync = ref.watch(teacherAssignmentsProvider(staffId));

    return assignmentsAsync.when(
      loading: () => shell(const Center(child: CircularProgressIndicator())),
      error: (e, _) => shell(
        Center(
          child: Text(
            'Could not load your classes\n$e',
            textAlign: TextAlign.center,
            style: TextStyle(color: t.gray, fontSize: 13),
          ),
        ),
      ),
      data: (myAssignments) => shell(
        myAssignments.isEmpty
            ? const EmptyState(
                icon: Icons.class_outlined,
                title: 'No classes assigned',
              )
            : ListView(
                children: [
                  for (final a in myAssignments) _AssignmentRow(assignment: a),
                ],
              ),
      ),
    );
  }
}

class _AssignmentRow extends ConsumerWidget {
  const _AssignmentRow({required this.assignment});

  final TeacherAssignment assignment;

  void _viewRoster(BuildContext context, String classId, String className) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ClassRosterPage(classId: classId, className: className),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final baseClassId = assignment.classId.split('|').first;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppCard(
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: t.royal.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(t.radiusSm),
              ),
              child: Icon(Icons.class_rounded, color: t.royal, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    assignment.className,
                    style: TextStyle(
                      color: t.text,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    assignment.subjectName,
                    style: TextStyle(color: t.gray, fontSize: 13),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextButton.icon(
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  onPressed: () =>
                      _viewRoster(context, baseClassId, assignment.className),
                  icon: const Icon(Icons.visibility_outlined, size: 14),
                  label: const Text(
                    'View Class',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
                // View only. Editing a class — its section, capacity, class
                // teacher — is an admin action and lives on the admin Classes
                // screen; a teacher must not be able to reassign the class they
                // happen to teach.
              ],
            ),
          ],
        ),
      ),
    );
  }
}