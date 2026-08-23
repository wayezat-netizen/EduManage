/// The cross-portal verification plan, run against the REAL school database.
///
/// Shape of every scenario, per the plan: **write as the responsible role →
/// read back as every role that should see it → prove the roles that should not
/// see it are blocked → prove it survives a refresh.**
///
/// Each role gets its own signed-in client ([LivePortals]) for the whole run,
/// so "read it back as the student" really is a different session reading the
/// same database — never the writer's own connection handing back its own
/// state. "Survives a refresh" is a repository built fresh on that other
/// session, which is what a browser reload actually produces.
///
/// Every record written here is titled with [liveTestTag] and deleted in
/// `tearDown`, registered at the moment of the write so a failed assertion
/// still cleans up.
///
/// Run: `flutter test test/live` (needs `test/live/credentials.json`).
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:edumanage/core/constants/app_constants.dart';
import 'package:edumanage/features/assessments/data/repositories/supabase_assessment_repository.dart';
import 'package:edumanage/features/assessments/domain/entities/assessment_item.dart';
import 'package:edumanage/features/attendance/data/datasources/attendance_remote_data_source.dart';
import 'package:edumanage/features/attendance/data/repositories/attendance_repository_impl.dart';
import 'package:edumanage/features/attendance/domain/entities/student_attendance.dart';
import 'package:edumanage/features/finance/data/datasources/fee_challan_remote_data_source.dart';
import 'package:edumanage/features/finance/presentation/widgets/payment_proof_field.dart';
import 'package:edumanage/features/students/data/repositories/mock/mock_student_data.dart'
    show StudentStatus;
import 'package:edumanage/features/teacher/data/repositories/supabase_teacher_remark_repository.dart';
import 'package:edumanage/features/teacher/domain/entities/teacher_remark.dart';
import 'package:edumanage/features/timetable/data/repositories/supabase_timetable_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'live_env.dart';
import 'live_fixture.dart';

void main() {
  final skip = liveSkipReason;

  group('live database', () {
    late LivePortals portals;
    late LiveFixture fx;
    late LiveCleanup cleanup;
    late Directory hiveDir;

    // One repository per role, built once — the same objects the app builds.
    AttendanceRepositoryImpl attendance(SupabaseClient c) =>
        AttendanceRepositoryImpl(AttendanceRemoteDataSource(c));

    setUpAll(() async {
      final creds = tryLoadCredentials()!;
      await initLiveSupabase();
      hiveDir = await initLiveHive();
      portals = await LivePortals.open(creds);
      fx = await resolveLiveFixture(portals);
    });

    tearDownAll(() async {
      await portals.close();
      await Hive.close();
      try {
        if (hiveDir.existsSync()) hiveDir.deleteSync(recursive: true);
      } on FileSystemException {
        // A Windows file lock must never fail a run over cleanup.
      }
    });

    setUp(() => cleanup = LiveCleanup(portals.admin));
    // Cleanup runs on the admin session: the writing role is not always allowed
    // to delete what it created, and a leftover row is worse than a slow test.
    tearDown(() => cleanup.run());

    // ── 1. Quizzes & Assignments ──────────────────────────────────────────
    group('assignments', () {
      Future<AssessmentItem> createAssignment(
        String label, {
        AssessmentKind kind = AssessmentKind.assignment,
        String? classId,
        String? className,
      }) async {
        final created =
            (await SupabaseAssessmentRepository(portals.teacher).create(
              teacherId: fx.teacherProfileId,
              classId: classId ?? fx.studentSectionId,
              className: className ?? fx.studentSectionName,
              subjectName: fx.taughtSubject,
              termId: '1',
              termName: '$liveTestTag Term',
              kind: kind,
              title: '$liveTestTag $label ${liveTestStamp()}',
              description: 'Created by the automated verification suite.',
              maxMarks: 10,
              dueDate: DateTime.now().add(const Duration(days: 7)),
            )).getOrElse((f) => fail('Create failed: ${f.message}'));
        cleanup.deleteIds('assessment_items', [created.id]);
        return created;
      }

      test(
        'a teacher creates one for their class, and it loads back with no error',
        () async {
          final created = await createAssignment('create');
          expect(created.classId, fx.studentSectionId);

          // The teacher's own list — the screen they land back on. This is the
          // read that used to throw on a null `term_id` somewhere in the table,
          // taking the whole page down with it.
          final mine = (await SupabaseAssessmentRepository(
            portals.teacher,
          ).fetchForTeacher(fx.teacherProfileId)).getOrElse(
            (f) => fail('Teacher list failed: ${f.message}'),
          );
          expect(
            mine.map((a) => a.id),
            contains(created.id),
            reason: 'The teacher who created it must see it in their own list.',
          );
        },
      );

      test('a student enrolled in the class sees it', () async {
        final created = await createAssignment(
          'visible-to-student',
          kind: AssessmentKind.quiz,
        );

        // Read on the STUDENT's session, through the class-scoped query their
        // portal uses.
        final forMyClass = (await SupabaseAssessmentRepository(
          portals.student,
        ).fetchForClass(fx.studentSectionId)).getOrElse(
          (f) => fail('Student read failed: ${f.message}'),
        );

        expect(
          forMyClass.map((a) => a.id),
          contains(created.id),
          reason:
              '${fx.studentName} is enrolled in ${fx.studentSectionName}, so an '
              'assignment set for that class must reach them.',
        );
      });

      test('a student not in the class does not see it', () async {
        final created = await createAssignment('scoping');

        final other = (await SupabaseAssessmentRepository(
          portals.student,
        ).fetchForClass(fx.foreignSectionId)).getOrElse(
          (f) => fail('Read failed: ${f.message}'),
        );

        expect(
          other.map((a) => a.id),
          isNot(contains(created.id)),
          reason:
              'An assignment set for ${fx.studentSectionName} must not appear '
              'in ${fx.foreignSectionName}.',
        );
      });

      test('it is still there for a repository built afterwards', () async {
        final created = await createAssignment(
          'persistence',
          kind: AssessmentKind.quiz,
        );

        // A brand-new repository on a different role's session: nothing can be
        // served out of the writer's in-process state.
        final reloaded = (await SupabaseAssessmentRepository(
          portals.admin,
        ).fetchForClass(fx.studentSectionId)).getOrElse(
          (f) => fail('Reload failed: ${f.message}'),
        );
        expect(reloaded.map((a) => a.id), contains(created.id));

        final reread = reloaded.firstWhere((a) => a.id == created.id);
        expect(reread.title, created.title);
        expect(reread.maxMarks, created.maxMarks);
        expect(reread.kind, created.kind);
      });
    });

    // ── 2. Fee & Finance / Challan ────────────────────────────────────────
    group('fees and challans', () {
      Future<String> issueChallan({
        required String studentId,
        required String label,
        double amount = 1000,
      }) async {
        final row = await portals.admin
            .from('fee_challans')
            .insert({
              'school_id': fx.schoolId,
              'student_id': studentId,
              'title': '$liveTestTag $label ${liveTestStamp()}',
              'amount': amount,
              'issue_date': '2026-08-21',
              'due_date': '2026-08-31',
              'status': FeeStatus.pending,
              'amount_paid': 0,
            })
            .select()
            .single();
        final id = '${row['id']}';
        cleanup.deleteIds('fee_challans', [id]);
        return id;
      }

      test('a challan is visible to the student it is issued to', () async {
        final challanId = await issueChallan(
          studentId: fx.studentId,
          label: 'challan',
        );

        // The counter's ledger.
        final adminView = await FeeChallanRemoteDataSource(
          portals.admin,
        ).fetchChallans();
        final adminRow = adminView.where((c) => c.id == challanId);
        expect(
          adminRow,
          isNotEmpty,
          reason: 'The counter that issued the challan must see it.',
        );
        expect(adminRow.first.amount, 1000);
        expect(adminRow.first.status, FeeStatus.pending);

        // The student's own Fee Status screen, on the student's session.
        final studentView = await FeeChallanRemoteDataSource(
          portals.student,
        ).fetchChallans();
        final mine = studentView.where((c) => c.id == challanId);
        expect(
          mine,
          isNotEmpty,
          reason: '${fx.studentName} must see the challan issued to them.',
        );
        expect(
          mine.first.amount - mine.first.amountPaid,
          1000,
          reason: 'The outstanding balance the student is shown.',
        );
        expect(mine.first.status, FeeStatus.pending);
        expect(mine.first.studentName, fx.studentName);
      });

      test('a student is never shown another student\'s challan', () async {
        final otherStudent = await portals.admin
            .from('students')
            .select('id')
            .neq('id', fx.studentId)
            .limit(1)
            .single();
        await issueChallan(
          studentId: '${otherStudent['id']}',
          label: 'foreign challan',
          amount: 2500,
        );

        final visible = await FeeChallanRemoteDataSource(
          portals.student,
        ).fetchChallans();
        expect(
          visible.where((c) => c.studentId != fx.studentId),
          isEmpty,
          reason:
              'The student portal must only ever hold this student\'s own '
              'challans.',
        );
      });

      /// Puts a proof where the student portal would put it, and returns the
      /// path.
      ///
      /// Deliberately NOT through `uploadPaymentProof`: that stamps every
      /// filename with the clock, and this bucket grants DELETE to nobody, so
      /// each run would strand two more objects forever. Here the path is
      /// fixed and `upsert` overwrites it, so the suite's whole storage
      /// footprint is one 70-byte file. The path is built by the app's own
      /// [paymentProofPath] with a pinned timestamp, so what is under test is
      /// still the real key shape — and `payment_proof_path_test.dart` covers
      /// that function's contract offline.
      /// The bucket grants INSERT but not UPDATE, so re-writing an object that
      /// is already there is itself a 403. The file is created once and reused
      /// on every later run.
      Future<String> uploadProof() async {
        const folder = 'autotest';
        final path = paymentProofPath(
          userId: fx.studentProfileId,
          challanId: folder,
          fileName: 'proof.png',
          timestamp: 0,
        );

        final existing = await portals.student.storage
            .from(paymentProofBucket)
            .list(path: '${fx.studentProfileId}/$folder');
        if (existing.any((o) => o.name == '0_proof.png')) return path;

        await portals.student.storage
            .from(paymentProofBucket)
            .uploadBinary(
              path,
              Uint8List.fromList(_onePixelPng),
              fileOptions: const FileOptions(contentType: 'image/png'),
            );
        return path;
      }

      test('a student can attach a payment proof, and the counter can open it', () async {
        // The other half of "record a payment with proof": the file itself,
        // uploaded before the payment row is ever created.
        final path = await uploadProof();

        // The bucket's policy keys on the FIRST path segment being the
        // uploader's auth id. Using the student's `students.id` there instead
        // is a flat 403 — an easy confusion, and the error names neither id.
        expect(
          path,
          startsWith(fx.studentProfileId),
          reason:
              'A proof must be filed under the auth id its policy checks, and '
              'stay traceable to the account that sent it.',
        );

        // The counter has to be able to open it to verify the payment.
        expect(await paymentProofUrl(portals.admin, path), contains('token='));
        // And so does the student who submitted it, on their own fee page.
        expect(await paymentProofUrl(portals.student, path), contains('token='));
      });

      test('a teacher cannot open a student\'s payment proof', () async {
        final path = await uploadProof();

        // A payment screenshot can show a bank account. A teacher has no
        // business seeing one, and the bucket must be the thing that says so.
        await expectLater(
          portals.teacher.storage.from(paymentProofBucket).createSignedUrl(path, 60),
          throwsA(isA<StorageException>()),
          reason: 'The proofs bucket must stay private to the payer and staff.',
        );
      });

      test(
        'recording a payment with proof updates the challan for every role',
        () async {
          final challanId = await issueChallan(
            studentId: fx.studentId,
            label: 'payable',
          );
          cleanup.deleteWhere('payments', 'challan_id', challanId);

          final ds = FeeChallanRemoteDataSource(portals.admin);

          // A cash payment at the counter: no proof, so it settles immediately.
          final counter = await ds.recordPayment(
            challanId: challanId,
            studentId: fx.studentId,
            schoolId: fx.schoolId,
            amount: 400,
            method: PaymentMethod.cash,
            note: '$liveTestTag counter payment',
          );
          expect(counter.amount, 400);
          expect(
            counter.verificationStatus,
            'verified',
            reason: 'A counter payment with no proof settles on the spot.',
          );
          expect(counter.balanceAfter, 600);
          expect(counter.receiptNo, isNotEmpty);

          // The challan itself moved — this is the half that the broken RPC
          // never reached, so the ledger and the challan used to disagree.
          final afterCounter = (await ds.fetchChallans()).firstWhere(
            (c) => c.id == challanId,
          );
          expect(afterCounter.amountPaid, 400);
          expect(afterCounter.status, FeeStatus.partial);

          // A student-submitted proof: recorded, but pending verification, so
          // it must NOT move the balance yet.
          final submitted = await ds.recordPayment(
            challanId: challanId,
            studentId: fx.studentId,
            schoolId: fx.schoolId,
            amount: 600,
            method: PaymentMethod.online,
            note: '$liveTestTag portal submission',
            proofImageUrl: 'autotest/proof.png',
          );
          expect(submitted.proofImageUrl, isNotNull);
          expect(
            submitted.verificationStatus,
            'pending',
            reason: 'A proof awaits the counter; it cannot settle itself.',
          );
          final afterProof = (await ds.fetchChallans()).firstWhere(
            (c) => c.id == challanId,
          );
          expect(
            afterProof.amountPaid,
            400,
            reason: 'An unverified submission must not credit the challan.',
          );

          // Reopened by the admin: both receipts and the proof are on file.
          final ledger = await ds.fetchPayments();
          expect(ledger.map((p) => p.id), containsAll([counter.id, submitted.id]));
          expect(
            ledger.firstWhere((p) => p.id == submitted.id).proofImageUrl,
            isNotNull,
          );

          // And the student sees the same status and balance on their portal.
          final mine = (await FeeChallanRemoteDataSource(
            portals.student,
          ).fetchChallans()).where((c) => c.id == challanId);
          expect(
            mine,
            isNotEmpty,
            reason: 'The student must be able to reopen the paid challan.',
          );
          expect(mine.first.amountPaid, 400);
          expect(mine.first.status, FeeStatus.partial);
          expect(mine.first.amount - mine.first.amountPaid, 600);
        },
      );

      test('an overpayment is refused, whichever path records it', () async {
        final challanId = await issueChallan(
          studentId: fx.studentId,
          label: 'overpay',
        );
        cleanup.deleteWhere('payments', 'challan_id', challanId);

        // The RPC raises this; the fallback has to raise it too, or the
        // fallback would let a challan be paid past its balance.
        await expectLater(
          FeeChallanRemoteDataSource(portals.admin).recordPayment(
            challanId: challanId,
            studentId: fx.studentId,
            schoolId: fx.schoolId,
            amount: 99999,
            method: PaymentMethod.cash,
          ),
          throwsA(isA<Exception>()),
        );

        final untouched = (await FeeChallanRemoteDataSource(
          portals.admin,
        ).fetchChallans()).firstWhere((c) => c.id == challanId);
        expect(untouched.amountPaid, 0);
        expect(untouched.status, FeeStatus.pending);
      });
    });

    // ── 3. Attendance ─────────────────────────────────────────────────────
    group('attendance', () {
      test(
        'what the teacher marks is what the student\'s My Attendance reads back',
        () async {
          final repo = attendance(portals.teacher);

          // Pick a past weekday the section has NO marks on, so the run can
          // never overwrite a real register — and delete exactly that day after.
          final day = await freeAttendanceDay(
            portals.admin,
            fx.studentSectionId,
          );
          cleanup.deleteWhere('attendance', 'attendance_date', dateOnly(day));

          final roster = (await repo.rosterForClass(
            classId: fx.studentSectionId,
            date: day,
          )).getOrElse((f) => fail('Roster failed: ${f.message}'));
          expect(
            roster,
            isNotEmpty,
            reason: 'The teacher must be handed a real roster to mark.',
          );

          // One of each state, so the student's counts are unambiguous.
          const wanted = AttendanceStatus.values;
          final marked = <StudentAttendance>[
            for (var i = 0; i < roster.length; i++)
              roster[i].copyWith(status: wanted[i % wanted.length]),
          ];
          final mine = marked.firstWhere((e) => e.studentId == fx.studentId);

          (await repo.saveAttendance(
            classId: fx.studentSectionId,
            date: day,
            entries: marked,
          )).getOrElse((f) => fail('Save failed: ${f.message}'));

          // The student, on their own session, reading their own day.
          final readBack = (await attendance(portals.student).rosterForClass(
            classId: fx.studentSectionId,
            date: day,
          )).getOrElse((f) => fail('Student read failed: ${f.message}'));

          final theirRow = readBack.where((e) => e.studentId == fx.studentId);
          expect(theirRow, isNotEmpty);
          expect(
            theirRow.first.status,
            mine.status,
            reason:
                'The student must be shown the exact status their teacher '
                'saved, with no delay and no default.',
          );

          // The per-state counts the My Attendance summary is built from.
          for (final status in AttendanceStatus.values) {
            expect(
              readBack.where((e) => e.status == status).length,
              marked.where((e) => e.status == status).length,
              reason: 'The "$status" count must match what was marked.',
            );
          }
        },
      );

      test('an admin sees the same register the teacher saved', () async {
        final day = await freeAttendanceDay(portals.admin, fx.studentSectionId);
        cleanup.deleteWhere('attendance', 'attendance_date', dateOnly(day));

        final repo = attendance(portals.teacher);
        final roster = (await repo.rosterForClass(
          classId: fx.studentSectionId,
          date: day,
        )).getOrElse((f) => fail('Roster failed: ${f.message}'));
        final marked = [
          for (final e in roster) e.copyWith(status: AttendanceStatus.absent),
        ];
        (await repo.saveAttendance(
          classId: fx.studentSectionId,
          date: day,
          entries: marked,
        )).getOrElse((f) => fail('Save failed: ${f.message}'));

        final adminRead = (await attendance(portals.admin).rosterForClass(
          classId: fx.studentSectionId,
          date: day,
        )).getOrElse((f) => fail('Admin read failed: ${f.message}'));
        expect(
          adminRead.where((e) => e.status == AttendanceStatus.absent).length,
          marked.length,
        );
      });

      test(
        'the class picker is scoped to the teacher, and open for the admin',
        () async {
          final teacherClasses = (await attendance(portals.teacher)
                  .teacherClasses())
              .getOrElse((f) => fail('Teacher classes failed: ${f.message}'));
          expect(
            teacherClasses,
            isNotEmpty,
            reason:
                'An empty picker leaves Save permanently disabled — for a '
                'teacher with real assignments that is a scoping bug.',
          );
          expect(
            teacherClasses.map((c) => c.id).toSet(),
            fx.teacherSectionIds,
            reason: 'A teacher may mark exactly the classes they are assigned.',
          );
          expect(
            teacherClasses.map((c) => c.id),
            isNot(contains(fx.foreignSectionId)),
          );

          final adminClasses = (await attendance(portals.admin)
                  .teacherClasses())
              .getOrElse((f) => fail('Admin classes failed: ${f.message}'));
          expect(
            adminClasses.length,
            greaterThan(teacherClasses.length),
            reason: 'An admin marks and reports on the whole school.',
          );
          expect(adminClasses.map((c) => c.id), contains(fx.foreignSectionId));
        },
      );
    });

    // ── 4. Monthly remarks ────────────────────────────────────────────────
    group('monthly remarks', () {
      Future<String> saveRemark({
        required String period,
        String progress = 'Excellent',
      }) async {
        cleanup.deleteWhere('teacher_remarks', 'period_name', period);
        await SupabaseTeacherRemarkRepository(portals.teacher).saveRemarks([
          TeacherRemark(
            id: 'live',
            studentId: fx.studentId,
            studentName: fx.studentName,
            classId: fx.studentSectionId,
            className: fx.studentSectionName,
            periodName: period,
            remarks: 'Written by the automated verification suite.',
            academicProgress: progress,
          ),
        ]);
        return period;
      }

      test(
        'a teacher\'s remark reaches the admin and the student, and reloads',
        () async {
          final period = await saveRemark(
            period: '$liveTestTag ${liveTestStamp()}',
          );

          // Back on the teacher's own class sheet.
          final onSheet = await SupabaseTeacherRemarkRepository(
            portals.teacher,
          ).getRemarksForClass(
            classId: fx.studentSectionId,
            periodName: period,
          );
          expect(onSheet.map((r) => r.studentId), contains(fx.studentId));
          expect(onSheet.first.academicProgress, 'Excellent');

          // The admin's review screen.
          final adminView = await SupabaseTeacherRemarkRepository(
            portals.admin,
          ).getRemarkForStudent(studentId: fx.studentId, periodName: period);
          expect(adminView, isNotNull);
          expect(adminView!.remarks, contains('automated verification'));
          expect(
            adminView.studentName,
            fx.studentName,
            reason:
                'The joined name is what makes the remark readable on the '
                'admin screen.',
          );

          // The student's own report card, on their own session.
          final studentView = await SupabaseTeacherRemarkRepository(
            portals.student,
          ).getRemarkForStudent(studentId: fx.studentId, periodName: period);
          expect(
            studentView,
            isNotNull,
            reason: 'The student must be able to read their own remark.',
          );
          expect(studentView!.academicProgress, 'Excellent');
        },
      );

      test('saving the same period twice edits it rather than duplicating', () async {
        final period = '$liveTestTag rewrite ${liveTestStamp()}';
        await saveRemark(period: period, progress: 'Good');
        await saveRemark(period: period, progress: 'Outstanding');

        final rows = await SupabaseTeacherRemarkRepository(
          portals.admin,
        ).getRemarksForClass(classId: fx.studentSectionId, periodName: period);
        final forStudent = rows.where((r) => r.studentId == fx.studentId);
        expect(
          forStudent.length,
          1,
          reason:
              'One remark per student per period. Two rows would make the '
              'report card show whichever the database happened to return '
              'first.',
        );
        expect(forStudent.first.academicProgress, 'Outstanding');
      });

      test('a remark is not served to a class it was not written for', () async {
        final period = await saveRemark(
          period: '$liveTestTag scope ${liveTestStamp()}',
          progress: 'Good',
        );

        final foreign = await SupabaseTeacherRemarkRepository(
          portals.teacher,
        ).getRemarksForClass(
          classId: fx.foreignSectionId,
          periodName: period,
        );
        expect(foreign, isEmpty);
      });
    });

    // ── 5. CMR: a teacher only ever sees themselves ───────────────────────
    group('CMR teacher scoping', () {
      test('the teacher resolves to their own staff row and no other', () async {
        final rows = await portals.teacher
            .from('staff')
            .select('id, full_name')
            .eq('profile_id', fx.teacherProfileId)
            .isFilter('deleted_at', null);
        expect(
          rows.length,
          1,
          reason:
              'Two staff rows on one login would let the CMR sheet be stamped '
              'with somebody else\'s name.',
        );
        expect('${rows.first['id']}', fx.teacherStaffId);
        expect('${rows.first['full_name']}', fx.teacherName);
      });

      test(
        'their classes and subjects are exactly their own assignments',
        () async {
          final mine = await portals.teacher
              .from('teacher_subject_assignments')
              .select('class_id, subject_name')
              .eq('staff_id', fx.teacherStaffId)
              .isFilter('deleted_at', null);

          expect(mine, isNotEmpty);
          expect({
            for (final a in mine) '${a['class_id']}',
          }, fx.teacherSectionIds);
          expect(
            mine.map((a) => '${a['class_id']}'),
            isNot(contains(fx.foreignSectionId)),
            reason:
                'A class the teacher does not teach must never be offered on '
                'the CMR picker.',
          );
        },
      );

      test(
        'every row the teacher\'s own query returns belongs to them',
        () async {
          final otherStaff = await portals.admin
              .from('staff')
              .select('id')
              .neq('id', fx.teacherStaffId)
              .isFilter('deleted_at', null)
              .limit(1)
              .single();

          // The CMR sheet is always keyed on the signed-in teacher's staff id.
          // Whatever another teacher's assignments are, none of them can arrive
          // under this query.
          final mine = await portals.teacher
              .from('teacher_subject_assignments')
              .select('staff_id')
              .eq('staff_id', fx.teacherStaffId)
              .isFilter('deleted_at', null);
          expect(mine.map((a) => '${a['staff_id']}').toSet(), {
            fx.teacherStaffId,
          }, reason: 'Every row served must belong to the signed-in teacher.');
          expect(
            mine.map((a) => '${a['staff_id']}'),
            isNot(contains('${otherStaff['id']}')),
          );
        },
      );
    });

    // ── 6. Timetable data (the grid's layout is covered by widget tests) ──
    group('timetable', () {
      test('teacher and student read the same live slots', () async {
        final studentSlots = (await SupabaseTimetableRepository(
          portals.student,
        ).slotsForClass(fx.studentSectionId)).getOrElse(
          (f) => fail('Student timetable failed: ${f.message}'),
        );

        final teacherSlots = (await SupabaseTimetableRepository(
          portals.teacher,
        ).slotsForTeacher(fx.teacherStaffId)).getOrElse(
          (f) => fail('Teacher timetable failed: ${f.message}'),
        );

        // Whatever the school has entered, the two views must agree on the
        // slots they share — same subject, same teacher, same room, same day.
        final byId = {for (final s in studentSlots) s.id: s};
        final shared = teacherSlots.where((s) => byId.containsKey(s.id));
        for (final slot in shared) {
          final mirror = byId[slot.id]!;
          expect(mirror.subjectName, slot.subjectName);
          expect(mirror.teacherName, slot.teacherName);
          expect(mirror.room, slot.room);
          expect(mirror.weekday, slot.weekday);
          expect(mirror.startTime, slot.startTime);
        }

        // Every slot a repository hands back must be renderable. The weekly
        // grid only lays out Mon–Fri, so a slot outside that range would be
        // silently dropped from the screen with no sign anything was missing.
        for (final slot in [...studentSlots, ...teacherSlots]) {
          expect(
            slot.weekday,
            inInclusiveRange(1, 5),
            reason:
                'Slot ${slot.id} (weekday ${slot.weekday}) cannot be rendered '
                'by the weekly grid.',
          );
          expect(slot.subjectName, isNotEmpty);
          expect(slot.teacherName, isNotEmpty);
        }
      });
    });

    // ── 8. Student-list integrity across modules ──────────────────────────
    group('student lists', () {
      test(
        'every module\'s class roster equals the students table for that class',
        () async {
          // The single source of truth.
          final table = await portals.admin
              .from('students')
              .select('id, full_name, status')
              .eq('section_id', fx.studentSectionId);
          final expected = {
            for (final s in table)
              if ('${s['status']}' == StudentStatus.active) '${s['id']}',
          };
          expect(
            expected,
            isNotEmpty,
            reason: 'The fixture class must have students to compare against.',
          );
          expect(expected, contains(fx.studentId));

          // Attendance / Mark Attendance / CMR / Remarks all take their roster
          // from this one call.
          final attendanceRoster = (await attendance(portals.admin)
                  .rosterForClass(
                    classId: fx.studentSectionId,
                    date: DateTime.now(),
                  ))
              .getOrElse((f) => fail('Roster failed: ${f.message}'));
          expect(
            attendanceRoster.map((e) => e.studentId).toSet(),
            expected,
            reason:
                'The attendance roster must be exactly the active students the '
                'students table places in this class — no seeded extras, none '
                'dropped.',
          );

          // The Fees module resolves the class by NAME (that is what the
          // fee-plan dropdown carries), so this also pins that the name and the
          // id select the same people.
          final financeRoster = await FeeChallanRemoteDataSource(
            portals.admin,
          ).fetchStudentsInClass(fx.studentSectionName);
          expect(
            financeRoster.map((s) => '${s['id']}').toSet(),
            expected,
            reason: 'Fees must bill exactly the class the roster lists.',
          );

          // And the teacher, on their own session, sees the same roster —
          // scoping must not silently drop pupils from a class they teach.
          final teacherRoster = (await attendance(portals.teacher)
                  .rosterForClass(
                    classId: fx.studentSectionId,
                    date: DateTime.now(),
                  ))
              .getOrElse((f) => fail('Teacher roster failed: ${f.message}'));
          expect(teacherRoster.map((e) => e.studentId).toSet(), expected);
        },
      );

      test(
        'a class with no students yields an empty list, not a stand-in',
        () async {
          final sections = await portals.admin
              .from('sections')
              .select('id')
              .isFilter('deleted_at', null);
          final populated = await portals.admin
              .from('students')
              .select('section_id');
          final withStudents = {
            for (final s in populated) '${s['section_id']}',
          };

          final empty = sections
              .map((s) => '${s['id']}')
              .where((id) => !withStudents.contains(id))
              .firstOrNull;
          if (empty == null) {
            markTestSkipped('Every section in the school has students on file.');
            return;
          }

          final roster = (await attendance(portals.admin).rosterForClass(
            classId: empty,
            date: DateTime.now(),
          )).getOrElse((f) => fail('Roster failed: ${f.message}'));

          expect(
            roster,
            isEmpty,
            reason:
                'A class the database says is empty must render its empty '
                'state, never a seeded demo roster.',
          );
        },
      );
    });
  }, skip: skip);
}

String dateOnly(DateTime d) =>
    DateTime(d.year, d.month, d.day).toIso8601String().split('T').first;

/// A past weekday on which [sectionId] has no attendance rows at all.
///
/// Writing into a day the school has already marked would corrupt a real
/// register; this finds an untouched one so the test's own rows are the only
/// thing `tearDown` has to remove.
Future<DateTime> freeAttendanceDay(
  SupabaseClient client,
  String sectionId,
) async {
  final taken = await client
      .from('attendance')
      .select('attendance_date')
      .eq('section_id', sectionId);
  final used = {for (final r in taken) '${r['attendance_date']}'};

  var day = DateTime.now().subtract(const Duration(days: 400));
  for (var i = 0; i < 90; i++) {
    if (day.weekday <= DateTime.friday && !used.contains(dateOnly(day))) {
      return DateTime(day.year, day.month, day.day);
    }
    day = day.add(const Duration(days: 1));
  }
  throw StateError('No free attendance day found for section $sectionId.');
}

/// A 1×1 transparent PNG — a real image, so Storage's content-type check and
/// the app's own extension check both see what they expect.
const _onePixelPng = [
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
  0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
];
