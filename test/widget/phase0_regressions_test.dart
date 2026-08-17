// Regressions for the three crashes fixed in Phase 0:
//   * a challan reference was sliced to 8 characters, so any locally generated
//     challan ("chal-7", no challan number) threw RangeError the moment its
//     card or PDF was drawn — i.e. the Print action on the Challan screen;
//   * the challan and finance-directory repositories reached for
//     `Supabase.instance` with no readiness guard, taking every finance screen
//     down whenever Supabase was not initialised;
//   * `state.extra` was cast non-null, so refreshing the browser on the report
//     card route crashed instead of showing an empty state.

import 'package:edumanage/core/constants/app_constants.dart';
import 'package:edumanage/core/theme/app_themes.dart';
import 'package:edumanage/features/exams/presentation/pages/report_card_page.dart';
import 'package:edumanage/features/finance/data/repositories/mock/in_memory_challan_repository.dart';
import 'package:edumanage/features/finance/data/repositories/mock/in_memory_finance_directory_repository.dart';
import 'package:edumanage/features/finance/domain/entities/fee_challan.dart';
import 'package:edumanage/features/finance/presentation/controllers/challan_controller.dart';
import 'package:edumanage/features/finance/presentation/controllers/finance_providers.dart';
import 'package:edumanage/features/finance/presentation/pages/challan_print_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/hive_test_env.dart';

FeeChallan _challan({required String id, String? challanNo}) {
  final now = DateTime.now();
  return FeeChallan(
    id: id,
    schoolId: 's1',
    studentId: 'stu-$id',
    studentName: 'Student $id',
    className: 'Class 1',
    title: 'Tuition Fee',
    amount: 8000,
    issueDate: now.subtract(const Duration(days: 20)),
    dueDate: now.add(const Duration(days: 5)),
    status: FeeStatus.pending,
    challanNo: challanNo,
  );
}

/// What `InMemoryChallanRepository.generateForClass` actually produces: a
/// 6-character id and no challan number.
final _rows = <FeeChallan>[
  _challan(id: 'chal-7'),
  _challan(id: 'chal-8', challanNo: 'CH-8'),
];

class _StubChallans extends ChallanController {
  @override
  Future<List<FeeChallan>> build() async => _rows;
}

Future<void> _pump(WidgetTester tester, Widget page) async {
  tester.view.physicalSize = const Size(1200, 2000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        challanControllerProvider.overrideWith(() => _StubChallans()),
      ],
      child: MaterialApp(
        theme: AppThemes.themeFor(AppThemeId.cleanBlue),
        home: Scaffold(body: page),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  useHiveTestBoxesOnce();

  group('FeeChallan.shortRef', () {
    test('falls back to the id when no challan number was issued', () {
      expect(_challan(id: 'chal-7').shortRef, 'chal-7');
    });

    test('prefers the challan number', () {
      expect(_challan(id: 'chal-8', challanNo: 'CH-8').shortRef, 'CH-8');
    });
  });

  testWidgets('print preview renders a challan with a short id and no number', (
    tester,
  ) async {
    await _pump(tester, const ChallanPrintPage(challanId: 'chal-7'));
    expect(tester.takeException(), isNull);
    expect(find.textContaining('chal-7'), findsWidgets);
  });

  testWidgets('print preview renders a whole class of them', (tester) async {
    await _pump(tester, const ChallanPrintPage(className: 'Class 1'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('report card detail without route extra shows an empty state', (
    tester,
  ) async {
    await _pump(tester, const ReportCardDetailPage(data: null));
    expect(tester.takeException(), isNull);
    expect(find.text('No report card to show'), findsOneWidget);
  });

  test('finance repositories fall back offline when Supabase is not ready', () {
    // Supabase is never initialised under `flutter test`, which is exactly the
    // state these providers used to throw in.
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(
      container.read(challanRepositoryProvider),
      isA<InMemoryChallanRepository>(),
    );
    expect(
      container.read(financeDirectoryRepositoryProvider),
      isA<InMemoryFinanceDirectoryRepository>(),
    );
  });
}
