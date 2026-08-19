library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../student/presentation/controllers/student_providers.dart';
import '../controllers/timetable_providers.dart';
import 'timetable_page.dart';

class StudentTimetableRoute extends ConsumerStatefulWidget {
  const StudentTimetableRoute({super.key});

  @override
  ConsumerState<StudentTimetableRoute> createState() =>
      _StudentTimetableRouteState();
}

class _StudentTimetableRouteState extends ConsumerState<StudentTimetableRoute> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final studentAsync = ref.read(currentStudentProvider);
      final classId = studentAsync.valueOrNull?.classId;
      ref.read(timetableScopeProvider.notifier).state = TimetableScope.byClass;
      if (classId != null) {
        ref.read(timetableClassProvider.notifier).state = classId;
      }
    });
  }

  @override
  Widget build(BuildContext context) => const TimetablePage();
}
