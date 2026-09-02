// The write paths of the admission/registration workflow must report a refused
// database write instead of announcing success or throwing into the framework.

import 'package:edumanage/core/theme/app_themes.dart';
import 'package:edumanage/features/students/domain/entities/registration.dart';
import 'package:edumanage/features/students/domain/entities/student.dart';
import 'package:edumanage/features/students/domain/entities/student_enrollment_import.dart';
import 'package:edumanage/features/students/domain/repositories/registration_repository.dart';
import 'package:edumanage/features/students/domain/repositories/student_repository.dart';
import 'package:edumanage/features/students/presentation/controllers/student_providers.dart';
import 'package:edumanage/features/students/presentation/pages/admission_queue_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/hive_test_env.dart';

final _pending = Registration(
  id: 'reg-x1',
  schoolId: 's',
  bFormCnic: '1',
  firstName: 'Refused',
  lastName: 'Applicant',
  className: 'Class 1',
  status: RegistrationStatus.pending,
  createdDate: DateTime(2026, 8, 1),
);

/// Every action is refused the way Postgres refuses one.
class _RefusingRegistrations implements RegistrationRepository {
  @override
  Future<List<Registration>> fetchRegistrations() async => [_pending];

  @override
  Future<void> approve(String id, StudentRepository students) async =>
      throw StateError('new row violates row-level security policy');

  @override
  Future<void> reconsider(String id) async => throw StateError('refused');

  @override
  Future<void> reject(String id, {String? reason}) async =>
      throw StateError('refused');

  @override
  Future<void> reopen(String id) async => throw StateError('refused');

  @override
  Future<void> submitRegistration(RegistrationInput input) async =>
      throw StateError('refused');
}

class _EmptyStudents implements StudentRepository {
  @override
  Future<void> addStudent(StudentInput input) async {}

  @override
  Future<StudentEnrollmentImportResult> importEnrollment({
    required String campus,
    required List<StudentEnrollmentImportRow> rows,
  }) async => const StudentEnrollmentImportResult(
    inserted: 0,
    skipped: 0,
    sectionCount: 0,
  );

  @override
  Future<void> deleteStudent(String id) async {}

  @override
  Future<List<Student>> getStudents() async => const [];

  @override
  Future<void> setCredentials({required String id, String? username}) async {}

  @override
  Future<void> setLegacyHistory({
    required String id,
    required String note,
  }) async {}

  @override
  Future<void> setStatus({
    required String id,
    required String status,
    String? expulsionReason,
    String? freezeReason,
    int? graduationYear,
  }) async {}

  @override
  Future<void> updateStudent({
    required String id,
    required StudentInput input,
    required String status,
  }) async {}
}

void main() {
  useHiveTestBoxesOnce();

  testWidgets('a refused approval reports the failure, not success',
      (tester) async {
    tester.view.physicalSize = const Size(1400, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          registrationRepositoryProvider
              .overrideWithValue(_RefusingRegistrations()),
          studentRepositoryProvider.overrideWithValue(_EmptyStudents()),
        ],
        child: MaterialApp(
          theme: AppThemes.themeFor(AppThemeId.cleanBlue)
              .copyWith(splashFactory: NoSplash.splashFactory),
          home: const Scaffold(body: AdmissionQueuePage()),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    await tester.tap(find.byTooltip('Approve admission').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Approve').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(tester.takeException(), isNull);
    expect(find.textContaining('Approval failed'), findsOneWidget);
    expect(find.textContaining('admitted.'), findsNothing);
  });
}
