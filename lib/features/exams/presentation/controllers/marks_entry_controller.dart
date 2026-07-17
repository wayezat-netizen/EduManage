/// Loader for the Marks Entry grid — one exam + subject at a time, one row per
/// student (blank until marked). Editing is done with local field controllers
/// in the page; saving goes straight to [markRepositoryProvider]. autoDispose so
/// re-opening a grid reloads the latest saved marks.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/mark.dart';
import 'exam_providers.dart';

/// Identifies which grid to load (value-equal, so it works as a family arg).
typedef MarksGridArgs = ({String examId, String classId, String subjectId});

final marksGridProvider = FutureProvider.autoDispose
    .family<List<Mark>, MarksGridArgs>((ref, args) async {
      final result = await ref
          .watch(markRepositoryProvider)
          .fetchGrid(
            examId: args.examId,
            classId: args.classId,
            subjectId: args.subjectId,
          );
      return result.getOrElse((failure) => throw failure);
    });
