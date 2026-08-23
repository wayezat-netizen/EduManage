// Regression cover for the consolidated portal fix pass:
//
//  1. Student Fee Status "View Challan" — the row overflowed by 141px at a
//     phone width, which pushed the link off-screen where no tap could reach
//     it; and the voucher is now addressable by challan id so a refresh keeps
//     working.
//  2. Timetable weekly grid — Friday, the "Today" badge and the P6 row were
//     clipped at 360–430px instead of scrolling.
//  3. Teacher "My Classes" — view only, no Edit Class.
//  4. Monthly Teacher Remarks — the entry fields were hidden behind an empty
//     state whenever nothing had been saved yet.
//  5. CMR under a teacher login — locked to that teacher, their classes and
//     their subjects.

import 'dart:convert';

import 'package:image_picker/image_picker.dart' show XFile;
import 'package:edumanage/core/constants/app_constants.dart';
import 'package:edumanage/core/theme/app_themes.dart';
import 'package:edumanage/features/auth/domain/entities/app_user.dart';
import 'package:edumanage/features/auth/presentation/controllers/auth_controller.dart';
import 'package:edumanage/features/cmr/presentation/pages/cmr_page.dart';
import 'package:edumanage/features/finance/domain/entities/fee_challan.dart';
import 'package:edumanage/features/finance/domain/entities/fee_payment.dart';
import 'package:edumanage/features/finance/presentation/pages/record_payment_page.dart';
import 'package:edumanage/features/finance/presentation/widgets/payment_proof_field.dart';
import 'package:edumanage/features/messaging/presentation/controllers/message_providers.dart';
import 'package:edumanage/features/student/presentation/controllers/student_providers.dart';
import 'package:edumanage/features/students/domain/entities/student.dart';
import 'package:edumanage/features/student/presentation/pages/student_fee_status_page.dart';
import 'package:edumanage/features/teacher/presentation/pages/teacher_classes_page.dart';
import 'package:edumanage/features/teacher/presentation/pages/teacher_remarks_page.dart';
import 'package:edumanage/features/timetable/presentation/controllers/timetable_providers.dart';
import 'package:edumanage/features/timetable/presentation/pages/timetable_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/hive_test_env.dart';

const _phone = Size(400, 900);
const _desktop = Size(1400, 1100);

/// The seeded teacher who actually has roster classes on file: staff-4 teaches
/// English, Mathematics and Sindhi to `g-ece-1`.
const _teacherEmail = 'tanzeela mahesar@gmqil.com';
const _teacherName = 'Tanzeela Mahesar';

class _TeacherAuth extends AuthController {
  @override
  Future<AppUser?> build() async => const AppUser(
    id: 'auth-teacher',
    schoolId: 'demo-school',
    fullName: _teacherName,
    email: _teacherEmail,
    role: AppRole.teacher,
  );
}

final _challan = FeeChallan(
  id: 'ch-fix',
  schoolId: 's1',
  studentId: 'std-01',
  studentName: 'Urooj Fatima',
  className: 'Class VI',
  title: 'Tuition Fee - August 2026',
  amount: 7500,
  issueDate: DateTime(2026, 8, 1),
  dueDate: DateTime(2026, 8, 10),
  status: FeeStatus.pending,
  challanNo: 'CH-FIX',
  installmentNumber: 1,
);

final _pendingPayment = FeePayment(
  id: 'pay-fix-0001',
  schoolId: 's1',
  challanId: 'ch-fix',
  studentId: 'std-01',
  studentName: 'Urooj Fatima',
  className: 'Class VI',
  amount: 3000,
  paidDate: DateTime(2026, 8, 5),
  method: 'Bank Transfer',
  receiptNo: 'RCP-1',
  proofImageUrl: 'std-01/ch-fix/receipt.png',
  verificationStatus: 'pending',
);

/// A 1×1 PNG — enough for `Image.memory` to decode in the preview.
final _pngBytes = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8'
  'z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
);

/// Opens the counter's Receive Payment page, which is private to its library
/// and only reachable through [openRecordPaymentPage].
class _RecordPaymentHost extends StatefulWidget {
  const _RecordPaymentHost();

  @override
  State<_RecordPaymentHost> createState() => _RecordPaymentHostState();
}

class _RecordPaymentHostState extends State<_RecordPaymentHost> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) openRecordPaymentPage(context, _challan);
    });
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

/// Bounded pumps rather than `pumpAndSettle`: several of these screens show a
/// shimmering skeleton while loading, which never settles.
Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 350));
  }
}

Future<void> _pump(
  WidgetTester tester,
  Widget page,
  Size size, {
  List<Override> overrides = const [],
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ProviderScope(
      overrides: overrides,
      child: MaterialApp(
        theme: AppThemes.themeFor(AppThemeId.cleanBlue),
        home: Scaffold(body: page),
      ),
    ),
  );
  await _settle(tester);
}

void main() {
  useHiveTestBoxesOnce();

  // ── 1. Student Fee Status / View Challan ─────────────────────────────────

  group('Student Fee Status', () {
    List<Override> feeOverrides({List<FeePayment> payments = const []}) => [
      studentFeeChallansProvider.overrideWith((ref) async => [_challan]),
      studentFeePaymentsProvider.overrideWith((ref) async => payments),
    ];

    for (final size in const [_phone, Size(800, 900), _desktop]) {
      testWidgets('fee row lays out without overflow @ $size', (tester) async {
        await _pump(
          tester,
          const StudentFeeStatusPage(),
          size,
          overrides: feeOverrides(),
        );
        expect(tester.takeException(), isNull);
        expect(find.text('View Challan'), findsOneWidget);
      });

      testWidgets('fee row with a pending proof lays out @ $size', (
        tester,
      ) async {
        await _pump(
          tester,
          const StudentFeeStatusPage(),
          size,
          overrides: feeOverrides(payments: [_pendingPayment]),
        );
        expect(tester.takeException(), isNull);
        expect(find.text('View Proof'), findsOneWidget);
      });
    }

    testWidgets('"View Challan" is reachable by tap on a phone', (
      tester,
    ) async {
      await _pump(
        tester,
        const StudentFeeStatusPage(),
        _phone,
        overrides: feeOverrides(),
      );
      // Tapping, not finding: the link used to render past the right edge, so
      // it was found but never hit-testable. `warnIfMissed` defaults to true
      // and would print, so assert the offset lands on the widget instead.
      final center = tester.getCenter(find.text('View Challan'));
      expect(center.dx, lessThan(_phone.width));
      expect(
        tester.hitTestOnBinding(center).path.any(
          (entry) => entry.target is RenderBox,
        ),
        isTrue,
      );
    });

    testWidgets('the voucher route resolves a challan by its id', (
      tester,
    ) async {
      await _pump(
        tester,
        const StudentChallanRoutePage(challanId: 'ch-fix'),
        _desktop,
        overrides: feeOverrides(),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Fee Voucher'), findsOneWidget);
    });

    testWidgets('an unknown challan id gets a not-found state, not a crash', (
      tester,
    ) async {
      await _pump(
        tester,
        const StudentChallanRoutePage(challanId: 'no-such-challan'),
        _desktop,
        overrides: feeOverrides(),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Challan not found'), findsOneWidget);
    });

    testWidgets('a missing id (a bare deep link) is handled too', (
      tester,
    ) async {
      await _pump(
        tester,
        const StudentChallanRoutePage(),
        _desktop,
        overrides: feeOverrides(),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Challan not found'), findsOneWidget);
    });
  });

  // ── 1b. Payment proof attachment ─────────────────────────────────────────

  group('Payment proof', () {
    testWidgets('the counter form offers a real attach control, and starts '
        'with nothing attached', (tester) async {
      await _pump(tester, const _RecordPaymentHost(), _desktop);
      expect(tester.takeException(), isNull);
      expect(find.byType(PaymentProofField), findsOneWidget);
      // Nothing is attached until the user picks a file — the button used to
      // toggle in a hardcoded asset path, which flipped a cash payment to
      // "pending verification" and left the challan unsettled.
      expect(find.text('Attach Proof'), findsOneWidget);
      expect(find.text('Replace'), findsNothing);
      expect(find.text('Remove'), findsNothing);
      expect(find.byType(Image), findsNothing);
      // Only JPG/JPEG/PNG are accepted, and it is stated on the form.
      expect(find.text('JPG, JPEG or PNG.'), findsOneWidget);
      expect(paymentProofExtensions, {'jpg', 'jpeg', 'png'});
    });

    testWidgets('an attached proof previews, and can be replaced or removed', (
      tester,
    ) async {
      final proof = PaymentProof(XFile.fromData(_pngBytes, name: 'shot.png'), _pngBytes);
      PaymentProof? current = proof;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppThemes.themeFor(AppThemeId.cleanBlue),
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) => PaymentProofField(
                proof: current,
                onChanged: (next) => setState(() => current = next),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(Image), findsOneWidget); // preview before saving
      expect(find.text('Replace'), findsOneWidget);
      expect(find.text('Remove'), findsOneWidget);

      await tester.tap(find.text('Remove'));
      await tester.pump();
      expect(current, isNull);
      expect(find.byType(Image), findsNothing);
      expect(find.text('Attach Proof'), findsOneWidget);
    });

    testWidgets('the counter form keeps its full / half / quarter shortcuts', (
      tester,
    ) async {
      await _pump(tester, const _RecordPaymentHost(), _desktop);
      expect(find.text('Half'), findsOneWidget);
      expect(find.text('Quarter'), findsOneWidget);
      expect(find.textContaining('Full '), findsOneWidget);
    });
  });

  // ── 2. Timetable ─────────────────────────────────────────────────────────

  group('Timetable weekly grid', () {
    // `g-ece-1` is the seeded class that actually has assignment-derived slots.
    final withSlots = [
      timetableClassProvider.overrideWith((ref) => 'g-ece-1'),
    ];

    testWidgets('renders every day and period on a phone, without clipping', (
      tester,
    ) async {
      await _pump(
        tester,
        const TimetablePage(),
        const Size(360, 900),
        overrides: withSlots,
      );
      expect(tester.takeException(), isNull);
      // Friday and the last period must both exist — they used to be cut off.
      expect(find.text('Fri'), findsOneWidget);
      expect(find.text('P6'), findsOneWidget);
      // …and reachable, via the grid's own horizontal scroller.
      final scrollers = find.byWidgetPredicate(
        (w) => w is SingleChildScrollView && w.scrollDirection == Axis.horizontal,
      );
      expect(scrollers, findsWidgets);
    });

    testWidgets('keeps the flexible grid at desktop width', (tester) async {
      await _pump(tester, const TimetablePage(), _desktop, overrides: withSlots);
      expect(tester.takeException(), isNull);
      expect(find.text('Fri'), findsOneWidget);
      expect(find.text('P6'), findsOneWidget);
    });
  });

  // ── 3. Teacher: My Classes is view-only ──────────────────────────────────

  group('Teacher My Classes', () {
    testWidgets('offers View Class and never Edit Class', (tester) async {
      await _pump(
        tester,
        const TeacherClassesPage(),
        _desktop,
        overrides: [authControllerProvider.overrideWith(_TeacherAuth.new)],
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Edit Class'), findsNothing);
      expect(find.text('View Class'), findsWidgets);
    });
  });

  // ── 4. Monthly Teacher Remarks ───────────────────────────────────────────

  group('Monthly Teacher Remarks', () {
    testWidgets('shows the remark fields when nothing has been saved yet', (
      tester,
    ) async {
      await _pump(
        tester,
        const TeacherRemarksPage(),
        _desktop,
        overrides: [authControllerProvider.overrideWith(_TeacherAuth.new)],
      );
      expect(tester.takeException(), isNull);
      // The bug: an empty saved-remarks list rendered this instead of a form.
      expect(find.text('Nothing here yet'), findsNothing);
      expect(
        find.widgetWithText(TextFormField, 'Teacher Remark / Feedback'),
        findsWidgets,
      );
      expect(find.text('Save Remarks'), findsOneWidget);
    });

    testWidgets('a remark survives a rebuild of the page', (tester) async {
      final overrides = [
        authControllerProvider.overrideWith(_TeacherAuth.new),
      ];
      await _pump(
        tester,
        const TeacherRemarksPage(),
        _desktop,
        overrides: overrides,
      );
      final fields = find.widgetWithText(
        TextFormField,
        'Teacher Remark / Feedback',
      );
      expect(fields, findsWidgets);
      await tester.enterText(fields.first, 'Strong effort this month.');
      await _settle(tester);
      await tester.tap(find.text('Save Remarks'));
      await _settle(tester);
      expect(tester.takeException(), isNull);

      // Re-mount from scratch: the saved remark comes back from storage.
      await _pump(
        tester,
        const TeacherRemarksPage(),
        _desktop,
        overrides: overrides,
      );
      expect(find.text('Strong effort this month.'), findsOneWidget);
    });

    testWidgets('switching the report period reloads that term\'s sheet', (
      tester,
    ) async {
      await _pump(
        tester,
        const TeacherRemarksPage(),
        _desktop,
        overrides: [authControllerProvider.overrideWith(_TeacherAuth.new)],
      );
      final fields = find.widgetWithText(
        TextFormField,
        'Teacher Remark / Feedback',
      );
      await tester.enterText(fields.first, 'Term 1 note.');
      await _settle(tester);

      // Term 2 is a different sheet: the fields start blank, and retiring the
      // Term 1 controllers must not use them after disposal.
      await tester.tap(find.text('Term 1').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Term 2').last);
      await _settle(tester);
      expect(tester.takeException(), isNull);
      expect(find.text('Term 1 note.'), findsNothing);
    });

    testWidgets('lays out on a phone without overflow', (tester) async {
      await _pump(
        tester,
        const TeacherRemarksPage(),
        _phone,
        overrides: [authControllerProvider.overrideWith(_TeacherAuth.new)],
      );
      expect(tester.takeException(), isNull);
    });
  });

  // ── 5. CMR scoped to the signed-in teacher ───────────────────────────────

  group('CMR under a teacher login', () {
    testWidgets('locks the teacher field to the signed-in teacher', (
      tester,
    ) async {
      await _pump(
        tester,
        const CmrPage(),
        _desktop,
        overrides: [authControllerProvider.overrideWith(_TeacherAuth.new)],
      );
      expect(tester.takeException(), isNull);
      expect(find.text('2. Teacher Name'), findsOneWidget);
      expect(find.text(_teacherName), findsWidgets);
      // No teacher dropdown at all — there is nothing to open and no other
      // teacher to pick.
      expect(find.text('Select teacher'), findsNothing);
      expect(find.byIcon(Icons.lock_outline_rounded), findsOneWidget);
    });

    testWidgets('admin keeps the full teacher picker', (tester) async {
      await _pump(tester, const CmrPage(), _desktop);
      expect(tester.takeException(), isNull);
      // Same field label, but a real dropdown: nothing is locked, and the
      // cascade still asks for a class before offering teachers.
      expect(find.byIcon(Icons.lock_outline_rounded), findsNothing);
      expect(find.text('2. Teacher Name'), findsOneWidget);
      expect(find.text('Choose a class first'), findsWidgets);
    });
  });

  // ── 6. Messaging: the class teacher is looked up, not listed by hand ─────

  group('Student class teacher lookup', () {
    Future<StudentTeacherContact?> resolve(Student? student) async {
      final container = ProviderContainer(
        overrides: [
          currentStudentProvider.overrideWith((ref) async => student),
        ],
      );
      addTearDown(container.dispose);
      return container.read(studentClassTeacherProvider.future);
    }

    test('resolves from the class the student is enrolled in', () async {
      // `g-ece-1` is the one class the offline assignment data actually awards
      // to a teacher. The classes themselves no longer nominate a class teacher
      // offline — that used to be a hardcoded class-number → `staff-N` mapping,
      // so every class credited a teacher who had never been assigned to it.
      final contact = await resolve(
        const Student(
          id: 'std-x',
          fullName: 'Test Student',
          status: 'active',
          classId: 'g-ece-1',
          className: 'ECE I',
        ),
      );
      // Whoever the assignment table carries — asserted as "a real teacher was
      // found", not as a hardcoded name, so re-seeding cannot break this.
      expect(contact, isNotNull);
      expect(contact!.id, isNotEmpty);
      expect(contact.name, isNotEmpty);
    });

    test('a class nobody is assigned to resolves to null, not to a stand-in',
        () async {
      expect(
        await resolve(
          const Student(
            id: 'std-z',
            fullName: 'Test Student',
            status: 'active',
            classId: 'g-class-1',
            className: 'Class 1 (Girls)',
          ),
        ),
        isNull,
      );
    });

    test('a student with no class resolves to null, and does not throw',
        () async {
      expect(
        await resolve(const Student(id: 'std-y', fullName: 'Unplaced', status: 'active')),
        isNull,
      );
    });

    test('a signed-out session resolves to null', () async {
      expect(await resolve(null), isNull);
    });
  });
}
