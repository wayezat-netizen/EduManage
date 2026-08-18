# Future Foundation Higher Secondary School - Complete Testing Guide

Use this checklist in order. Record **Pass**, **Fail**, the tester name, date,
and a screenshot for every failed case. Do not use a real parent/student's
personal data while testing.

## 1. Before You Start

1. Create a separate Supabase project or use a staging project. Do not test on
   production data.
2. In the project root run:

   ```powershell
   flutter pub get
   dart run build_runner build --delete-conflicting-outputs
   flutter analyze
   flutter test
   flutter run -d chrome --dart-define=SUPABASE_URL=YOUR_URL --dart-define=SUPABASE_ANON_KEY=YOUR_ANON_KEY
   ```

3. The deployed database is a legacy schema: do **not** run `0011` because it
   references the absent `class_sections` table. Run
   `0012_live_schema_repair_class_performance.sql`, then
   `0013_completion_security_finance_and_performance.sql`, in Supabase SQL
   Editor (in that order). They use `sections`, create the missing live tables,
   make roll numbers unique per school, and add payment/forced-password security.
4. Before testing a required password change or student roll-number login,
   deploy both server functions:

   ```powershell
   supabase functions deploy provision-student-login
   supabase functions deploy change-password
   ```

   These functions require the normal Supabase-managed `SUPABASE_URL`,
   `SUPABASE_ANON_KEY`, and `SUPABASE_SERVICE_ROLE_KEY` secrets. Never put the
   service-role key in Flutter or a `--dart-define` value.
5. In the app check that the logo and school name read **Future Foundation
   Higher Secondary School, Khairpur**.

## 2. Test Users

The offline/demo app includes these accounts. Use equivalent accounts in
Supabase with the same role/profile linkage.

| Role | Email | Password |
|---|---|---|
| Admin / Principal | `admin@edumanage.pk` | `admin123` |
| Teacher | `teacher@edumanage.pk` | `teacher123` |
| Student | `student@edumanage.pk` | `student123` |

For production, do not keep these passwords. Create new users and require a
password change on their first login.

## 3. Website Functional Tests

### A. Login, roles and branding

- Open the welcome screen. Confirm there is no Finance login tile.
- Sign in as Admin, Teacher, then Student. Each role must land only on its own
  dashboard. Paste a URL from another role (for example `/admin/dashboard`
  while signed in as Student); it must redirect safely.
- Create a new/default account with `needsPasswordChange = true`. Confirm the
  first page is Change Password and the dashboard is inaccessible until a
  strong new password is saved.
- As Admin, provision one admitted student through the
  `provision-student-login` Function. Confirm the returned login is
  `<roll-number>@student.com`, the student is linked to one profile, and the
  change-password screen appears only until the first successful change.
- Confirm the sidebar, welcome screen, school profile, admission slip,
  challan, and PDF use the Future Foundation name/logo.

### B. School setup, students and staff

- Admin creates an academic year, **two terms**, class, section, and subjects.
  Edit each record, refresh the browser, then delete a disposable test record.
- Add a student with guardian phone and father CNIC. Confirm it appears in
  Students, Attendance, Fee Plan, and Exam pickers.
- Add two students using the same guardian phone or father CNIC. Open
  **Students > Family & Sibling Search**. Both must appear in one family tree.
  Add another student with only the same father name but different CNIC/phone;
  it must **not** be linked.
- Add a teacher and assign class + subject under Staff. Confirm that subject is
  shown for the teacher and on the student dashboard/timetable.

### C. Attendance and CSV

- Teacher selects class, date and Term 1; mark Present, Absent, Late, Leave;
  save and refresh. Confirm records remain correct.
- Repeat for Term 2. Confirm Term 1 records were not overwritten.
- Import a valid CSV with student identifier/name and attendance status.
  Confirm the preview count matches the file before saving.
- Try invalid status, invalid student, duplicate student/date, and wrong CSV
  headings. Each must show an error and must not create partial records.
- Student login: My Attendance must show only that student. Admin/teacher
  reports must show the correct class/term totals.

### D. Quizzes, assignments, marks and report cards

- Teacher creates at least 3 quizzes and 2 assignments for one class/subject.
  There must be no fixed maximum count.
- Try blank title, zero marks, and missing class/subject/term. Save must fail.
- Admin opens Assessment Weightages. Save `20 + 10 + 70 = 100`; then try
  `20 + 10 + 69`. The first saves, the second is rejected.
- Teacher enters marks below zero or above maximum; validation must reject
  them. Save valid marks and verify Student > Marks & Grades.
- Enter teacher remarks for one monthly period and Term 1. Open the report card
  as Admin and select both **Term report** and a monthly period. Confirm the
  selected period's remarks appear.
- Check Junior, Middle, Board and Cambridge screens independently. Cambridge
  subject/enrollment selection must not alter Junior/Middle records.

### E. Dashboard and performance

- Student dashboard: click **My Performance**. It must open the student's own
  report card, not another student's card.
- Confirm attendance, fees due, notices, timetable and subjects display on the
  dashboard without horizontal overflow at phone width and desktop width.

### F. Finance, challan and verification

- Create a class fee plan, then a student-specific fee plan. Change the
  student plan and confirm the class plan values remain unchanged.
- Generate a challan for each of at least two students. Confirm each has its
  own student name, class, challan number, amount, issue date and due date.
- Open/print a challan. Confirm a single landscape A4 sheet contains all three
  copies: **Bank's**, **Account's**, and **Student's**. Confirm school logo,
  HBL heading, QuickPay/Form number, fee table, total payable and due date are
  readable and not clipped.
- Record a partial payment. Confirm the balance is reduced, status becomes
  Partial, and a receipt is created. Try payment greater than balance; it must
  be rejected.
- Student submits payment proof. Admin opens Payment Verification, previews
  it, then verifies it. Confirm challan/payment state changes only after
  verification. Repeat with Reject and confirm rejection reason is shown.
- Important regression check: after any installment-plan edit, verify paid
  receipts/challans remain in history and their amounts do not change.

### G. Responsive/browser checks

Test each primary page at approximately 360px, 768px and 1366px widths:
Dashboard, Students, Attendance, Assessments, Report Card, Fee Plan, Challan,
Payment Verification, Family Search. Check for red overflow stripes, hidden
buttons, unreadable tables and unwanted sideways scrolling.

## 4. Supabase Database Checks

Run these in Supabase SQL Editor after completing the website tests.

```sql
-- Confirm migrations created the requested tables/columns.
select table_name
from information_schema.tables
where table_schema = 'public'
  and table_name in ('assessment_items', 'assessment_weightages', 'teacher_remarks', 'payments');

select column_name
from information_schema.columns
where table_schema = 'public'
  and table_name = 'payments'
  and column_name in ('proof_image_url', 'verification_status', 'verified_by', 'verified_at', 'rejection_reason');

-- Quiz/assignment count: must allow more than one row per teacher/class/term.
select teacher_id, class_id, term_id, kind, count(*) as total
from assessment_items
where deleted_at is null
group by teacher_id, class_id, term_id, kind;

-- Every saved formula must total exactly 100.
select school_id, quizzes_weight, assignments_weight, terms_weight,
       quizzes_weight + assignments_weight + terms_weight as total
from assessment_weightages;

-- Monthly/term remarks and term-tagged attendance.
select student_id, period_name, academic_progress, updated_at
from teacher_remarks
where deleted_at is null
order by updated_at desc;

select term_id, status, count(*)
from attendance
group by term_id, status
order by term_id, status;

-- Payment verification audit. Pending records must not look verified.
select id, challan_id, amount, proof_image_url, verification_status,
       verified_by, verified_at, rejection_reason
from payments
order by created_at desc;

-- Per-student challan identity and money reconciliation.
select student_id, student_name, challan_no, amount, amount_paid, arrears,
       status, due_date
from fee_challans
order by student_name, due_date;
```

Expected results: no duplicate challan numbers, no negative amounts, every
payment proof has `pending`, `verified`, or `rejected`, and every verified
payment has `verified_by` and `verified_at`.

## 5. RLS / Security Tests

Do these with **separate browser incognito windows**, one signed in as Admin,
Teacher, Student A and Student B.

1. Student A opens Student B's fee/report/attendance URL or changes an ID in
   the browser request. It must return no data.
2. Teacher A attempts to create an assessment with Teacher B's `teacher_id`.
   It must be rejected by RLS.
3. Teacher attempts to update `assessment_weightages`. It must be rejected;
   Admin can update it.
4. Create a second school/tenant. A user from School A must see zero rows from
   School B in students, attendance, assessments, challans, payments and
   remarks.
5. In Supabase Dashboard, check every sensitive table has RLS enabled and
   review policies under Database > Policies. Never turn RLS off to make a
   screen work.

## 6. Storage Check for Real Payment Screenshots

When real Supabase Storage upload is connected, create a private bucket such
as `payment-proofs`. Upload a test PNG as Student A. Confirm Student B cannot
open its URL, while Admin can preview it for verification. Store only the
server-generated path/URL in `payments.proof_image_url`; do not store image
bytes or a service-role key in Flutter.

## 7. Sign-off Rule

The release is ready only when all critical tests pass: role access, two-term
attendance, assessment weightage, student isolation, payment verification,
per-student three-copy challan, partial-payment balance, and no broken layout
on phone or desktop. Any failed critical test blocks release.
