/// Wraps [TimetablePage] for the Student role: points the shared timetable
/// providers at the signed-in student's own class.
///
/// The class is applied whenever [currentStudentProvider] resolves, not once in
/// a post-frame callback. On a hard refresh or a direct link the roster has not
/// loaded by the first frame, so the old one-shot read saw `null` and left the
/// page on its default class — a student opening their timetable was shown
/// somebody else's.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/widgets.dart';
import '../../../student/presentation/controllers/student_providers.dart';
import '../../../students/domain/entities/student.dart';
import '../controllers/timetable_providers.dart';
import 'timetable_page.dart';

class StudentTimetableRoute extends ConsumerWidget {
  const StudentTimetableRoute({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final studentAsync = ref.watch(currentStudentProvider);

    // Applied on every resolution, including the one that arrives after a
    // refresh. Providers must not be written during build, so this is deferred
    // to the end of the frame.
    void apply(Student? student) {
      final classId = student?.classId;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        ref.read(timetableScopeProvider.notifier).state = TimetableScope.byClass;
        ref.read(timetableClassProvider.notifier).state = classId ?? '';
      });
    }

    return studentAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => PageScaffold(
        title: 'Timetable',
        subtitle: 'Your weekly class schedule.',
        child: EmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Could not load your timetable',
          message: error.toString(),
        ),
      ),
      data: (student) {
        apply(student);
        // No class on the student's record means there is no timetable to show
        // — say so rather than falling back to another class's.
        if ((student?.classId ?? '').isEmpty) {
          return const PageScaffold(
            title: 'Timetable',
            subtitle: 'Your weekly class schedule.',
            child: EmptyState(
              icon: Icons.schedule_outlined,
              title: 'No class assigned yet',
              message: 'Your record has no class on it. Ask the school office '
                  'to assign one and your timetable will appear here.',
            ),
          );
        }
        return const TimetablePage();
      },
    );
  }
}
