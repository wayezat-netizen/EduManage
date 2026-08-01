// The Challan screen's presentation: the collections strip must agree with the
// underlying accounting, the table must render every settlement state, and
// none of it may overflow at a real desktop or laptop width.

import 'package:edumanage/core/constants/app_constants.dart';
import 'package:edumanage/core/theme/app_themes.dart';
import 'package:edumanage/features/finance/domain/entities/fee_challan.dart';
import 'package:edumanage/features/finance/presentation/controllers/challan_controller.dart';
import 'package:edumanage/features/finance/presentation/pages/challan_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import '../support/hive_test_env.dart';

FeeChallan _challan({
  required String id,
  required String student,
  required double amount,
  String status = FeeStatus.pending,
  double paid = 0,
  double arrears = 0,
  int dueOffsetDays = 5,
}) {
  final now = DateTime.now();
  return FeeChallan(
    id: id,
    schoolId: 's1',
    studentId: 'stu-$id',
    studentName: student,
    className: 'Class 1',
    title: 'Tuition Fee',
    amount: amount,
    issueDate: now.subtract(const Duration(days: 20)),
    dueDate: now.add(Duration(days: dueOffsetDays)),
    status: status,
    amountPaid: paid,
    arrears: arrears,
    challanNo: 'CH-$id',
    installmentNumber: 1,
  );
}

/// One challan in each state the strip and table have to describe.
final _rows = <FeeChallan>[
  // Settled outright: 10,000 billed, 10,000 in.
  _challan(
    id: '1',
    student: 'Ayesha Khan',
    amount: 10000,
    status: FeeStatus.paid,
    paid: 10000,
  ),
  // Part paid: 8,000 billed, 3,000 in, 5,000 still owing.
  _challan(
    id: '2',
    student: 'Bilal Ahmed',
    amount: 8000,
    status: FeeStatus.partial,
    paid: 3000,
  ),
  // Overdue with arrears rolled in: 4,000 + 2,000 = 6,000 owing, past due.
  _challan(
    id: '3',
    student: 'Sana Malik',
    amount: 4000,
    arrears: 2000,
    dueOffsetDays: -6,
  ),
  // Closed because its balance moved onto another challan — must not be
  // counted as still owed.
  _challan(
    id: '4',
    student: 'Usman Tariq',
    amount: 9000,
    status: FeeStatus.carriedOver,
    dueOffsetDays: -30,
  ),
];

Future<void> _pump(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        challanControllerProvider.overrideWith(() => _StubChallans()),
      ],
      child: MaterialApp(
        theme: AppThemes.themeFor(
          AppThemeId.cleanBlue,
        ).copyWith(splashFactory: NoSplash.splashFactory),
        home: Scaffold(
          body: Row(
            children: [
              const SizedBox(width: 260), // the app sidebar
              const Expanded(child: ChallanPage()),
            ],
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
}

class _StubChallans extends ChallanController {
  @override
  Future<List<FeeChallan>> build() async => _rows;
}


void main() {
  // Repositories under these pages are Hive-backed; open the boxes.
  useHiveTestBoxesOnce();
  for (final size in const [Size(1920, 1080), Size(1366, 900)]) {
    testWidgets('challan page renders without overflow at $size', (
      tester,
    ) async {
      await _pump(tester, size);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('collections strip reports the real money position', (
    tester,
  ) async {
    await _pump(tester, const Size(1920, 1080));

    // Collected = 10,000 + 3,000. The carried-over row contributes nothing.
    expect(find.text('Rs 13,000'), findsWidgets);
    // Outstanding = 5,000 (part paid) + 6,000 (overdue incl. arrears).
    // The carried-over 9,000 is excluded — it is restated elsewhere.
    expect(find.text('Rs 11,000'), findsWidgets);
    // Billed = collected + outstanding.
    expect(find.text('Rs 24,000'), findsWidgets);

    expect(find.text('COLLECTED'), findsOneWidget);
    expect(find.text('OUTSTANDING'), findsOneWidget);
    expect(find.text('OVERDUE'), findsOneWidget);
    // 13,000 of 24,000.
    expect(find.text('54% collected'), findsOneWidget);
    expect(find.textContaining('1 part paid'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('arrears are surfaced, not buried in the total', (tester) async {
    await _pump(tester, const Size(1920, 1080));

    expect(find.textContaining('Rs 2,000 carried forward'), findsOneWidget);
    expect(find.textContaining('incl. Rs 2,000 arrears'), findsOneWidget);
    expect(find.textContaining('1 defaulter'), findsOneWidget);
  });

  testWidgets('every settlement state is shown in the table', (tester) async {
    await _pump(tester, const Size(1920, 1080));

    for (final name in ['Ayesha Khan', 'Bilal Ahmed', 'Sana Malik']) {
      expect(find.text(name), findsOneWidget, reason: '$name missing');
    }
    // A part-paid and an overdue challan can still take money; the settled and
    // carried-over ones cannot.
    expect(find.text('Receive'), findsNWidgets(2));
  });
}
