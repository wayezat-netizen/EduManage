# Run this from your project root: C:\internship\EduManage-1
# Usage:  .\create_testing_files.ps1
# If PowerShell blocks scripts, run once:  Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass

$ErrorActionPreference = "Stop"

# 1. Create folder structure
$folders = @(
    "lib\features\testing\domain\entities",
    "lib\features\testing\domain\repositories",
    "lib\features\testing\data\repositories\mock",
    "lib\features\testing\presentation\controllers"
)

foreach ($f in $folders) {
    New-Item -ItemType Directory -Force -Path $f | Out-Null
    Write-Host "Created folder: $f"
}

# 2. lib/features/testing/domain/entities/test_submission.dart
@'
/// Plain Dart model (no Freezed -> no codegen) for one test file a student
/// submitted for a teacher to grade. File bytes are kept in-memory for
/// Phase-1 (mock); Phase-2-Supabase swaps this for Storage URLs only —
/// nothing else changes.
library;

import 'dart:typed_data';

class TestSubmission {
  final String id;
  final String studentId;
  final String studentName;
  final String classId;
  final String className;
  final String subjectName;
  final String fileName;
  final Uint8List? fileBytes;
  final DateTime submittedAt;
  final String status; // 'submitted' | 'graded'
  final double? marksObtained;
  final double maxMarks;
  final String? remarks;
  final DateTime? gradedAt;

  const TestSubmission({
    required this.id,
    required this.studentId,
    required this.studentName,
    required this.classId,
    required this.className,
    required this.subjectName,
    required this.fileName,
    this.fileBytes,
    required this.submittedAt,
    this.status = 'submitted',
    this.marksObtained,
    this.maxMarks = 100,
    this.remarks,
    this.gradedAt,
  });

  TestSubmission copyWith({
    String? status,
    double? marksObtained,
    String? remarks,
    DateTime? gradedAt,
  }) {
    return TestSubmission(
      id: id,
      studentId: studentId,
      studentName: studentName,
      classId: classId,
      className: className,
      subjectName: subjectName,
      fileName: fileName,
      fileBytes: fileBytes,
      submittedAt: submittedAt,
      status: status ?? this.status,
      marksObtained: marksObtained ?? this.marksObtained,
      maxMarks: maxMarks,
      remarks: remarks ?? this.remarks,
      gradedAt: gradedAt ?? this.gradedAt,
    );
  }
}
'@ | Set-Content -Path "lib\features\testing\domain\entities\test_submission.dart" -Encoding utf8
Write-Host "Created: lib\features\testing\domain\entities\test_submission.dart"

# 3. lib/features/testing/domain/repositories/test_submission_repository.dart
@'
/// Repository interface (domain layer) for test submissions. Presentation
/// depends only on this abstraction, never on storage/Supabase directly.
library;

import 'dart:typed_data';

import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failure.dart';
import '../entities/test_submission.dart';

abstract class TestSubmissionRepository {
  Future<Either<Failure, Unit>> submit({
    required String studentId,
    required String studentName,
    required String classId,
    required String className,
    required String subjectName,
    required String fileName,
    Uint8List? fileBytes,
  });

  Future<Either<Failure, List<TestSubmission>>> fetchAll();

  Future<Either<Failure, List<TestSubmission>>> fetchForStudent(
    String studentId,
  );

  Future<Either<Failure, Unit>> grade({
    required String submissionId,
    required double marksObtained,
    required String remarks,
  });
}
'@ | Set-Content -Path "lib\features\testing\domain\repositories\test_submission_repository.dart" -Encoding utf8
Write-Host "Created: lib\features\testing\domain\repositories\test_submission_repository.dart"

# 4. lib/features/testing/data/repositories/mock/in_memory_test_submission_repository.dart
@'
/// Phase-1 in-memory [TestSubmissionRepository]. Backed by a static list so
/// data survives across widget rebuilds within the same app session (no
/// backend yet — Phase 2 swaps this for a Supabase Storage + Postgres impl).
library;

import 'dart:typed_data';

import 'package:fpdart/fpdart.dart';

import '../../../../../core/error/failure.dart';
import '../../../domain/entities/test_submission.dart';
import '../../../domain/repositories/test_submission_repository.dart';

class InMemoryTestSubmissionRepository implements TestSubmissionRepository {
  static final List<TestSubmission> _store = [];
  static int _counter = 0;

  @override
  Future<Either<Failure, Unit>> submit({
    required String studentId,
    required String studentName,
    required String classId,
    required String className,
    required String subjectName,
    required String fileName,
    Uint8List? fileBytes,
  }) async {
    _counter++;
    _store.insert(
      0,
      TestSubmission(
        id: 'sub-$_counter',
        studentId: studentId,
        studentName: studentName,
        classId: classId,
        className: className,
        subjectName: subjectName,
        fileName: fileName,
        fileBytes: fileBytes,
        submittedAt: DateTime.now(),
      ),
    );
    return const Right(unit);
  }

  @override
  Future<Either<Failure, List<TestSubmission>>> fetchAll() async {
    return Right(List.unmodifiable(_store));
  }

  @override
  Future<Either<Failure, List<TestSubmission>>> fetchForStudent(
    String studentId,
  ) async {
    return Right(_store.where((s) => s.studentId == studentId).toList());
  }

  @override
  Future<Either<Failure, Unit>> grade({
    required String submissionId,
    required double marksObtained,
    required String remarks,
  }) async {
    final index = _store.indexWhere((s) => s.id == submissionId);
    if (index == -1) {
      return const Left(ValidationFailure('Submission not found.'));
    }
    _store[index] = _store[index].copyWith(
      status: 'graded',
      marksObtained: marksObtained,
      remarks: remarks,
      gradedAt: DateTime.now(),
    );
    return const Right(unit);
  }
}
'@ | Set-Content -Path "lib\features\testing\data\repositories\mock\in_memory_test_submission_repository.dart" -Encoding utf8
Write-Host "Created: lib\features\testing\data\repositories\mock\in_memory_test_submission_repository.dart"

# 5. lib/features/testing/presentation/controllers/test_submission_providers.dart
@'
/// Test-submission wiring: repository, teacher/student/admin read providers,
/// and a controller for submit/grade actions.
///
/// -- PHASE-2 SWAP POINT: replace [testSubmissionRepositoryProvider]'s body
/// with a Supabase Storage + Postgres impl. Nothing in presentation changes.
library;

import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../teacher/presentation/controllers/teacher_dashboard_controller.dart';
import '../../data/repositories/mock/in_memory_test_submission_repository.dart';
import '../../domain/entities/test_submission.dart';
import '../../domain/repositories/test_submission_repository.dart';

final testSubmissionRepositoryProvider = Provider<TestSubmissionRepository>(
  (ref) => InMemoryTestSubmissionRepository(),
);

/// All submissions belonging to classes the signed-in teacher teaches.
final teacherSubmissionsProvider =
    FutureProvider.autoDispose<List<TestSubmission>>((ref) async {
  final sum = await ref.watch(teacherDashboardControllerProvider.future);
  final myClassIds = sum.classes.map((c) => c.id).toSet();

  final result = await ref.watch(testSubmissionRepositoryProvider).fetchAll();
  final all = result.getOrElse((_) => []);
  return all.where((s) => myClassIds.contains(s.classId)).toList();
});

/// A single student's own submissions (Student portal).
final studentSubmissionsProvider = FutureProvider.autoDispose
    .family<List<TestSubmission>, String>((ref, studentId) async {
  final result = await ref
      .watch(testSubmissionRepositoryProvider)
      .fetchForStudent(studentId);
  return result.getOrElse((_) => []);
});

/// Recently-graded submissions across the whole school (Admin portal feed).
final recentGradedSubmissionsProvider =
    FutureProvider.autoDispose<List<TestSubmission>>((ref) async {
  final result = await ref.watch(testSubmissionRepositoryProvider).fetchAll();
  final all = result.getOrElse((_) => []);
  final graded = all.where((s) => s.status == 'graded').toList()
    ..sort((a, b) => (b.gradedAt ?? b.submittedAt)
        .compareTo(a.gradedAt ?? a.submittedAt));
  return graded;
});

class TestSubmissionController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<void> submitTest({
    required String studentId,
    required String studentName,
    required String classId,
    required String className,
    required String subjectName,
    required String fileName,
    Uint8List? fileBytes,
  }) async {
    await ref.read(testSubmissionRepositoryProvider).submit(
          studentId: studentId,
          studentName: studentName,
          classId: classId,
          className: className,
          subjectName: subjectName,
          fileName: fileName,
          fileBytes: fileBytes,
        );
    ref.invalidate(teacherSubmissionsProvider);
    ref.invalidate(studentSubmissionsProvider(studentId));
  }

  Future<void> gradeTest({
    required String submissionId,
    required String studentId,
    required double marksObtained,
    required String remarks,
  }) async {
    await ref.read(testSubmissionRepositoryProvider).grade(
          submissionId: submissionId,
          marksObtained: marksObtained,
          remarks: remarks,
        );
    ref.invalidate(teacherSubmissionsProvider);
    ref.invalidate(studentSubmissionsProvider(studentId));
    ref.invalidate(recentGradedSubmissionsProvider);
  }
}

final testSubmissionControllerProvider =
    AsyncNotifierProvider<TestSubmissionController, void>(
  TestSubmissionController.new,
);
'@ | Set-Content -Path "lib\features\testing\presentation\controllers\test_submission_providers.dart" -Encoding utf8
Write-Host "Created: lib\features\testing\presentation\controllers\test_submission_providers.dart"

Write-Host ""
Write-Host "Done. All 4 new files created successfully." -ForegroundColor Green
Write-Host "NOTE: You still need to manually EDIT (not create) these existing files:" -ForegroundColor Yellow
Write-Host "  - teacher_dashboard_page.dart"
Write-Host "  - student_dashboard_page.dart"
Write-Host "  - admin dashboard_page.dart"
Write-Host "Also make sure 'file_picker' and 'fpdart' are in your pubspec.yaml dependencies, then run:"
Write-Host "  flutter pub get"