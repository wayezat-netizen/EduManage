import 'package:edumanage/core/constants/app_constants.dart';
import 'package:edumanage/core/theme/app_themes.dart';
import 'package:edumanage/features/exams/presentation/pages/class_performance_page.dart';
import 'package:edumanage/features/exams/presentation/widgets/grade_legend.dart';
import 'package:edumanage/features/exams/presentation/widgets/performance_grid.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/hive_test_env.dart';

void main() {
  useHiveTestBoxesOnce();

  testWidgets('the report opens on its own page, with Edit and no legend',
      (tester) async {
    tester.view.physicalSize = const Size(1400, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppThemes.themeFor(AppThemeId.cleanBlue).copyWith(
            splashFactory: NoSplash.splashFactory,
          ),
          home: const Scaffold(
            body: ClassPerformancePage(curriculumType: CurriculumType.junior),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    // Criteria page: filters, and the report is NOT inline.
    expect(find.text('Class'), findsOneWidget);
    expect(find.text('Term'), findsWidgets);
    expect(find.text('Month'), findsWidgets);
    expect(find.byType(PerformanceGrid), findsNothing);

    await tester.tap(find.text('Open Report'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(tester.takeException(), isNull);

    expect(find.byType(ClassPerformanceReportPage), findsOneWidget);
    expect(find.text('Edit'), findsOneWidget);
    expect(find.text('Print Result'), findsOneWidget);
    expect(find.byType(GradeLegend), findsNothing);
    expect(find.textContaining('Grades:'), findsNothing);
  });
}
