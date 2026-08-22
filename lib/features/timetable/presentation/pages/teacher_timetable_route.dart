/// Wraps [TimetablePage] for the Teacher role: points the shared timetable
/// providers at the signed-in teacher's own staff record.
///
/// The staff id is applied whenever [currentStaffProvider] resolves rather than
/// once in a post-frame callback. `currentStaffIdProvider` is null until the
/// staff list has loaded, so on a hard refresh the old one-shot read pinned the
/// scope to a null teacher and the timetable stayed permanently empty with
/// nothing to retry.
///
/// Does NOT use a nested ProviderScope — that approach breaks Riverpod's
/// dependency-override consistency check for TimetableController.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/widgets.dart';
import '../../../teachers/domain/entities/staff.dart';
import '../../../teachers/presentation/controllers/current_staff_provider.dart';
import '../controllers/timetable_providers.dart';
import 'timetable_page.dart';

class TeacherTimetableRoute extends ConsumerWidget {
  const TeacherTimetableRoute({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final staffAsync = ref.watch(currentStaffProvider);

    void apply(Staff? staff) {
      // Providers must not be written during build.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        ref.read(timetableScopeProvider.notifier).state =
            TimetableScope.byTeacher;
        ref.read(timetableTeacherProvider.notifier).state = staff?.id;
      });
    }

    return staffAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => PageScaffold(
        title: 'Timetable',
        subtitle: 'Your weekly teaching schedule.',
        child: EmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Could not load your timetable',
          message: error.toString(),
        ),
      ),
      data: (staff) {
        apply(staff);
        if (staff == null) {
          return const PageScaffold(
            title: 'Timetable',
            subtitle: 'Your weekly teaching schedule.',
            child: EmptyState(
              icon: Icons.badge_outlined,
              title: 'No staff record linked',
              message: 'This login is not linked to a staff record yet, so '
                  'there is no teaching schedule to show. Ask the school '
                  'office to link it.',
            ),
          );
        }
        return const TimetablePage();
      },
    );
  }
}
