import 'package:fpdart/fpdart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:edumanage/core/error/failure.dart';
import 'package:edumanage/core/theme/app_themes.dart';
import 'package:edumanage/features/finance/domain/entities/fee_plan.dart';
import 'package:edumanage/features/finance/domain/repositories/fee_plan_repository.dart';
import 'package:edumanage/features/finance/presentation/controllers/finance_providers.dart';
import 'package:edumanage/features/students/domain/entities/registration.dart';
import 'package:edumanage/features/students/presentation/pages/admission_flow_page.dart';
import '../support/hive_test_env.dart';

class _StubFeePlanRepo implements FeePlanRepository {
  @override
  Future<Either<Failure, List<FeePlan>>> fetchClassPlans() async => Right([
    FeePlan(
      id: 'p1',
      schoolId: 'demo-school',
      scope: PlanScope.classPlan,
      className: 'Class 1',
      admission: 15000,
      annual: 8000,
      security: 5000,
      tuition: 4000,
      installments: 3,
    ),
  ]);

  @override
  Future<Either<Failure, List<FeePlan>>> fetchStudentPlans() async =>
      const Right([]);

  @override
  Future<Either<Failure, FeePlan>> savePlan(FeePlan plan) async =>
      Right(plan);

  @override
  Future<Either<Failure, Unit>> deletePlan(String id) async => Right(unit);
}


void main() {
  // Repositories under these pages are Hive-backed; open the boxes.
  useHiveTestBoxesOnce();
  final reg = Registration(
    id: 'reg1',
    schoolId: 'demo-school',
    bFormCnic: '00000-0000000-0',
    firstName: 'Ayesha',
    lastName: 'Khan',
    className: 'Class 1',
    status: 'pending',
    createdDate: DateTime(2026, 7, 10),
  );

  for (final size in const [Size(1920, 1080), Size(1366, 900)]) {
    testWidgets('admission flow UI renders + navigates at $size', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            feePlanRepositoryProvider.overrideWithValue(_StubFeePlanRepo()),
          ],
          child: MaterialApp(
            // NoSplash: the default ink sparkle needs a shader asset the test
            // bundle doesn't ship, which throws on tap for reasons unrelated
            // to this page.
            theme: AppThemes.themeFor(
              AppThemeId.cleanBlue,
            ).copyWith(splashFactory: NoSplash.splashFactory),
            home: Scaffold(
              body: Row(
                children: [
                  const SizedBox(width: 260),
                  Expanded(child: AdmissionFlowPage(registration: reg)),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Step 1: hero, rail, live summary.
      expect(find.text('Ayesha Khan'), findsWidgets);
      expect(find.text('Admission Summary'), findsOneWidget);
      expect(find.text('NET PAYABLE'), findsOneWidget);
      expect(find.textContaining('STEP 1 OF 4'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Continue to Scholarship'));
      await tester.pumpAndSettle();
      expect(find.textContaining('STEP 2 OF 4'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('No Scholarship'));
      await tester.pumpAndSettle();
      expect(find.textContaining('STEP 3 OF 4'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // The challan must bill joining fees + ONE tuition share, not the whole
      // year's tuition: admission 15000 + annual 8000 + security 5000 +
      // (tuition 4000 / 3) = 29,333.33.
      expect(find.textContaining('Tuition Fee (1 of 3)'), findsOneWidget);
      expect(find.textContaining('Instalments 2–3 bill tuition only'),
          findsOneWidget);

      await tester.tap(find.text('Continue to Approval'));
      await tester.pumpAndSettle();
      expect(find.textContaining('STEP 4 OF 4'), findsOneWidget);
      expect(find.text('Approve Admission'), findsWidgets);
      // Approval spells the schedule out rather than one blended total.
      expect(find.text('Joining fees'), findsWidgets);
      expect(find.textContaining('Challans 2–3'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
