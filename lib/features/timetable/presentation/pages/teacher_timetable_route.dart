/// Wraps TimetablePage for the Teacher role: sets the timetable scope
/// providers to 'byTeacher' + the logged-in teacher's staffId before the
/// page builds. Does NOT use a nested ProviderScope -- that approach breaks
/// Riverpod's dependency-override consistency check for TimetableController.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../teachers/presentation/controllers/current_staff_provider.dart';
import '../controllers/timetable_providers.dart';
import 'timetable_page.dart';

class TeacherTimetableRoute extends ConsumerStatefulWidget {
  const TeacherTimetableRoute({super.key});

  @override
  ConsumerState<TeacherTimetableRoute> createState() =>
      _TeacherTimetableRouteState();
}

class _TeacherTimetableRouteState
    extends ConsumerState<TeacherTimetableRoute> {
  @override
  void initState() {
    super.initState();
    // Runs once, before the first frame -- safe to mutate providers here,
    // unlike inside build().
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final staffId = ref.read(currentStaffIdProvider);
      ref.read(timetableScopeProvider.notifier).state =
          TimetableScope.byTeacher;
      ref.read(timetableTeacherProvider.notifier).state = staffId;
    });
  }

  @override
  Widget build(BuildContext context) {
    return const TimetablePage();
  }
}