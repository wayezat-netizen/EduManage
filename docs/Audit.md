# EduManage — Final Consolidated Reference Site Audit
*Complete standalone reference. Compiled from a live admin-portal walkthrough of the reference system (Smartech School Control Panel). Covers every field, dropdown, workflow, navigation structure, and gap found across Teachers, Students, Examination, Finance, Attendance, and Communication. This document is self-contained — no external context required to use it.*

---

## PART A — EXACT NAVIGATION STRUCTURE (Admin Portal)

Only the Admin login was accessible for audit. No Teacher or Student/Parent portal login was available or reachable from within Admin — this is stated explicitly rather than guessed at. A separate partial capture of the Teacher sidebar exists (see Part A.3) from an earlier screenshot, not from this systematic audit.

### A.1 — Sidebar UI behavior (applies globally)
- **Accordion, not multi-open:** opening one top-level section closes whichever other section was previously open. Only one section's children are visible at a time.
- **Active-page highlighting persists** across sections — the item for whatever page is currently loaded stays highlighted even while a different section is expanded below/above it.
- **Two nesting levels only, confirmed by direct testing:** some sub-items show a ▶ icon that visually suggests further nesting (e.g. "Start Term Examination," "Start Cambridge Exam") — clicking these navigates directly to a form page. There is no third level anywhere in this system.
- **Exactly two top-level items are direct links with no dropdown:** Dashboard and Promotion. Every other top-level item (20 of them) is a pure expandable parent with no page of its own.

### A.2 — Full Admin sidebar tree (exact order, exact labels, 22 top-level menus)

```
Dashboard                                    [pure link, no sub-items]

School                                       [expandable parent]
  School
  Targets
  Add New Target
  Sections
  Add New Section
  Classes
  Add Class
  Subjects
  Add Subjects
  Terms
  Add Terms
  Academic Year
  Add Academic Year
  Remarks
  Add Remarks

Staff                                        [expandable parent]
  Dash Board
  Teachers
  Add New Teacher
  Transferred(IN)
  Transferred(OUT)
  Staff Vacated
  Staff
  Add New Staff

Students                                     [expandable parent]
  Students
  Change Password
  Transferred(IN)
  Old Student Registration
  Registration
  Admission
  Add Student Fee
  Rejected
  Expelled / Left
  Graduated
  Transferred(OUT)
  Freezed

SMS                                          [expandable parent]
  Send SMS to Student
  Send SMS to Teacher
  Send SMS to Staff
  View SMS

Attendance                                   [expandable parent]
  Attendance
  Attendance (Marking)
  Edit Attendance
  Holidays (Marking)

Notice Board                                 [expandable parent]
  Notice
  Saved Notice
  Add Notice
  Student Notice

Examination                                  [expandable parent]
  Start Term Examination
  GAT-LAPLA Results
  GAT-LAPLA Result Card

Promotion                                    [PURE LINK, no dropdown]

Finance                                      [expandable parent]
  New Admission
  List of New Classes
  Class Fee Plan
  Student Fee Plan
  Challan
  Scholarship
  List of Scholarship Given

Finance Reports                              [expandable parent]
  Complete Fee Reports
  Yearly Reports

Junior                                       [expandable parent]
  Examination
  My Performance Duration
  Add Point
  Point System
  Add Extra Classes
  Extra Classes
  Syllabus
  Annual Result

Middle                                       [expandable parent]
  Examination
  Classes Success Table
  Fail Students
  Annual Result

Board                                        [expandable parent]
  Examination
  Add Board Exam
  Board Exams
  Add Board Group
  Board Groups
  Add Board Subject
  Board Subjects
  Student Registry
  Student Result Entry
  Student Results

Cambridge                                    [expandable parent]
  Examination
  Start Cambridge Exam
  Add Students
  Add Subjects
  Subjects
  Annual Results

200 Essentials                               [expandable parent]
  Book Marking
  Monthly Book Targets
  Monthly Page Targets
  Student-wise Exam Report
  Book-wise Exam Report

Activity                                     [expandable parent]
  Activity List
  Add Activity

Extras                                       [expandable parent]
  Event Manage
  Cambridge Exam

Reports                                      [expandable parent]
  Usage Report
  Staff Report
  Student Report
  Examination Report

Administrator                                [expandable parent]
  Administrator
  Add Administrator

Document                                     [expandable parent]
  Official Documents
  Essential Documents
  Annual Plans
  Book Lists
  Letters And Notices
  Subject Distribution
  User Manual

Web Mails                                    [expandable parent]
  Job Applicants
  Contact Us
  Admission
  FeedBacks
```

*(Note: the reference site's live labels contained typos/inconsistent casing — "Shections," "Admissioin," lowercase "scholarship"/"staff" — corrected above to their intended spelling for direct use in a rebuild.)*

### A.3 — Teacher portal (partial — not independently verified via login, captured from an in-app view)
```
Dashboard
Mark Attendance
Enter Marks
Homework
My Timetable
My Students
Notices
```
This is the only Teacher-side navigation data available. No Student/Parent portal navigation was captured at all — that structure is undocumented and should be designed based on the functional findings in Part B (what a Student/Parent should logically be able to view: grades, report card, fee status, timetable, homework, notices) rather than assumed to mirror Admin or Teacher.

### A.4 — LOCKED DECISION: Examination navigation structure
**Decision: replicate the reference site's structure exactly — four separate top-level sections (Junior, Middle, Board, Cambridge), each with its own sub-items, as shown in A.2.** This overrides any earlier recommendation to unify Examination into a single section. Do not merge these into one menu.

---

## PART B — FUNCTIONAL AUDIT (Fields, Workflows, Business Rules)

### B.0 — System-Wide Observations

**Security anti-patterns found in the reference site — do not replicate:**
- Teacher and Student login passwords are stored/displayed in **plaintext** on their detail pages.
- Several state-changing actions (Approve/Reconsider admission, staff "Left") are **unconfirmed GET links** — a single click executes the change immediately with no server-side confirmation.

**Structural patterns:**
- **Admin accounts are not standalone** — created *from* an existing Staff/Teacher record (School → Post Category → pick Staff → assign a Privilege: Admin Officer, Vice Principal, School Software Administrator, Hostel Warden). A separate base "Admin" superuser also exists outside this flow.
- **No Parent entity or portal exists anywhere** — guardian data is embedded fields on the Student record only (Father Name, Father Job, Mother Name, Mother Job) plus an empty, never-confirmed "Contact Person" block.
- **Exam is four separate systems**, not one unified entity — see B.3.
- Only one branch/school exists in the data, but Transfer features (staff and student) imply multi-branch was designed for.

---

### B.1 — Module: Teachers / Staff

**All Teachers list:** search box; columns Name, Post, Add Date; row actions Edit | Left | Transfer. Paginated.
Post values: TEACHER, VISITING TEACHER, COORDINATOR, VICE PRINCIPAL, PRINCIPAL, GUIDANCE VICE PRINCIPAL, HOD.

**Add New Teacher — full field list:**
- Required: Post (dropdown), ID Card Number (numeric), First Name, Last Name, NOC checkbox, Teacher Subject (~30 options incl. "CLASS TEACHER"/"ASSISTANT TEACHER" as pseudo-subjects), Nationality (full country list), Teacher Login username, Password/Retype (min 6 chars), Gender (radio), Marital Status (radio), Picture (upload), Date of Birth.
- Optional: Email, Comments.
- Qualification 1–3 (repeatable): Institute, Exam Passed, Year/Session.
- Experience 1–3 (repeatable): Organization, Position, Period.
- Present & Permanent Address: Address, Town, City, State, Postal Code, Phone, Mobile, Country.
- Reference 1–3 (repeatable): Name, Designation, Institute, Email.
- Compensation: Previous Package, Basic (salary).
- Date of Joining (required), Remarks.

**Edit Teacher:** same core fields pre-filled, but omits Qualification/Experience/Reference blocks.

**Transfer:** Branch Name (dropdown) + Transferred Date. Transferred-IN has an "Add" finalize action; Transferred-OUT is read-only.

**Staff Vacated ("Left"):** Name, Left Date, Edit. The "Left" action is a plain link with only a client-side JS confirm dialog — no server-side second confirmation.

**Non-teaching Staff:** parallel roster — Security, Technician, Gardener, Librarian, Director, Receptionist, Hostel Receptionist/Secretary/Cook, Electrician, Janitor, Head of Student's Development, Public Relations. Same Edit/Left/Transfer actions.

**Administrator (login/privilege layer):** Add Administrator requires School → Post Category (Teachers/Admin Staff/Other Staff) → existing Staff Name → username/password → Privilege (Admin Officer, Vice Principal, School Software Administrator, Hostel Warden).

**Teacher ↔ Class/Subject linkage:**
- ClassSection has a single "class teacher" field assigned at creation (Class Name+Section, Class Type, Total Week Days [5/6], Class Capacity, Class Description).
- Subjects have no teacher field at creation. The real many-to-many link is on each Teacher Detail page — three separate "Assign Subject" tables: Subjects (Junior/Middle), Cambridge Subjects, Board Subjects — each its own Class+Subject-Type assignment form.
- Classes/Board Groups can be Locked — effect unconfirmed (Edit form showed nothing disabled).

---

### B.2 — Module: Students

**Students list:** drill-down, not flat — Section (with live counts) → Class (with live counts) → roster (Sr.#, Name, Roll No, Class, Father Name; actions Edit | Expel/Left | Freeze | Graduate | Transfer). Includes Search and a "Students' Birthdays" filter widget.

**Admission pipeline — two stages:**
- Stage 1, Registration: B Form/CNIC No, First Name, Last Name, Nationality, Gender, DOB, Email, Father Name, Father CNIC, Section, Class, full Present Address block, Entry Test Date (all required). No fee/payment/file-upload at this stage.
- Stage 2, Admission queue: Name, Reg#, Class, Section, Test Date; actions Registration Payment | Approve | Reject | Reconsider. Approve/Reconsider are unconfirmed plain GET links; Reject has a JS confirm dialog. Registration Payment opens a printable 3-copy Payment Challan for "Registration Fee."

**Student Detail (read-only):** B Form, Nationality, First/Last Name, Father Name, Mother Name, Father Job, Mother Job, DOB, Gender, School, Registration#, Class, Roll #, Group/Section, Email, Entry Test Date, Marks (%), Entry Test Result (PASS/FAIL), Admission Date, Scholarship (Y/N), Hostel Student (Y/N), login block (plaintext, populated only once admitted), empty Present Address/Contact Person/Previous Details/Entry Test Details headers. "Get Admission Slip Here" button.

**Edit Student:** routes through a password-confirmation security gate — fields beyond the Detail page unconfirmed.

**Status states:**
- Rejected → "Re Open" returns to admission queue.
- Expelled/Left → free-text Reason field (real examples: "FEE DEFAULTER," "HEALTH ISSUES," "JOINING ANOTHER INSTITUTE," "EXPELLED BY DISCIPLINE COMMITTEE"). "Re Open" available.
- Graduated → Name, Roll No, Class, Year of Graduation.
- Freezed → a distinct temporary-hold status, not an exit. Actions: Unfreeze | Expel/Left.
- Transferred (IN/OUT) → mirrors staff transfer pattern.

**Add Student Fee (per-student plan):** Admission Fee, Annual Fee, Security Fee, Tuition Fee, Lab Fee, Sport Fee, Exam Fee, Other Fee, No. of Installments.

**Parent linkage:** confirmed absent entirely — no module, account list, or login-creation screen anywhere.

**Student login:** auto-generated Username/Password the moment a student is admitted (plaintext, on Detail page). Standalone Change Password screen resets by Roll Number, no old password required.

**Promotion:** not inside Students — lives under Examination, triggered from the final-term exam record.

---

### B.3 — Module: Examination

**Terms / Academic Year:**
- Academic Year (top-level container): Starting Date, Ending Date only.
- Term (child of Academic Year): Term Name, Academic Year (dropdown), Term Starting Date, Term Ending Date, optional Description. Terms are global/school-wide, never per-class.
- **Current-term gating confirmed:** "Start Term Examination" (Academic Year + Term + confirm dates) generates the actual per-ClassSection exam records. Until run, that term has zero rows anywhere downstream (Examination list, Success Table, Promotion) — a real workflow gate.

**Structural note — four separate exam systems, no shared exam table:**
- **Junior:** Examination, My Performance Duration, Add Point, Point System, Add Extra Classes, Extra Classes, Syllabus, Annual Result.
- **Middle:** Examination, Classes Success Table, Fail Students, Annual Result.
- **Board:** Examination, Add Board Exam, Board Exams, Add Board Group, Board Groups, Add Board Subject, Board Subjects, Student Registry, Student Result Entry, Student Results.
- **Cambridge:** Examination, Start Cambridge Exam, Add Students, Add Subjects, Subjects, Annual Results.

**Junior/Middle exams:** "Start Term Examination" auto-creates one exam record per active ClassSection for that term. List shows Exam Name (=Term name), Class, Section, Term Duration, Reports cluster (In-Class Performance | Home Work | Quizzes | Final Marks | Term Remarks | Max Marks), per-row Lock, and (final term only) Promote Class.
Marks entry: Class+Section+assigned Teacher auto-shown → Subject dropdown (scoped to class) → tab per category → GO loads a bulk table (Roll #, Picture, Name, one input per student). No client-side max-marks cap found. Max Marks config screen returned HTTP 500 on every record tried — unconfirmed.
"Classes Success Table"/"Fail Students" are Middle-only reports; neither returned populated data — grading formula/pass-fail threshold unconfirmed.

**Board exams (SSC/HSSC):** tied to a Board Group (curriculum stream: BIOLOGY, PRE-MEDICAL, PRE-ENGINEERING, ICS-STATS, ICS-PHY, COMPUTER) + Class Type (SSC 9, SSC 10, HSSC 1, HSSC 2), not ClassSection directly.
- Add Board Exam: Exam Type (Assessment/Grand/Send Up/Week/Pre Board), Group Type, Class Type, Board Group Name, Exam Name (free text), Description.
- Board Groups: independently lockable/editable.
- Student Registry assigns students into a Board Group per Academic Year — warns: *"if you will change students' group, all entered marks will be deleted for selected academic year"* — a real business rule to replicate.
- Student Result Entry: Academic Year → Group Type → Class Type → Board Group → Subject Type → per-student marks. Student Results is the same minus the Subject step.

**Cambridge exams (O Level/A Level):** simplest creation form — Academic Year dropdown + Add. Real structure lives in the Cambridge Examination list, organized by Year+Class: Previous Exams (Quiz/Week), Create Exam (Final Term Result), Annual Exams (Quiz/Week, Final Term Result, Mock), Monthly, plus Cambridge Results, Topics/Remarks, Announcement. Exam-type vocabulary here (Quiz/Week/Mock/Final Term Result) differs again from Middle's and Board's. Cambridge uniquely has a Topics (syllabus coverage) tracker and an Announcement feature.

**Promotion:** a separate list (same shape as Examination, filtered to final-term-of-year rows). "Promote Class" is a bare unconfirmed GET action scoped by class_id — bulk, whole-class, manually triggered, not automatic on result entry.

**Report Card:** no menu item literally called this. Candidates checked: GAT-LAPLA Result Card (separate, dormant standardized-test tracker, 2012–2017 only) and Annual Result → Student Result (most likely the real generator). **Root cause of non-render confirmed:** every term/class combination checked has no exam data past ~2019 — Final Marks fields are blank everywhere, Annual Result search dropdowns render with zero options, class-result links silently redirect to the empty search form. There is no marks data anywhere in this instance for a report card to render against. Exact fields/layout remain unconfirmed — needs direct input from the site owner, not further browsing.

---

### B.4 — Module: Finance / Fees

**FeePlan hierarchy — two-tier:**
- Class Fee Plan (per-ClassSection default): Admission/Annual/Security/Tuition/Lab/Sport/Exam/Other Fee + a unique "Increase in Fee (%)" field.
- Student Fee Plan (per-student override): same categories minus Increase-in-Fee%, plus No. of Installments.
- In the live data, no class-level defaults were configured — every plan was set individually per student.

**Challan lifecycle:** drills Section→Class→Student; bulk "Print Challan For Class" plus per-student history (Challan No, Class, Instalment Number, Status, Total Amount, actions Pay|Edit|Print Challan). Each installment auto-generates its own challan row. Only "NOT PAID" was observed in this dataset — full status vocabulary unconfirmed. No automated reminder mechanism found in-app.

**Scholarship — two-step workflow:**
- Award: Scholarship Type (Sibling, Need Based, Staff, Hafiz Quran, Merit Based, Other, Sport Based), Scholarship On (Tuition Only/Admission Only/Both — **Exam Fee is never an option**), Scholarship Percentage, plus a separate "Award Scholarship By Amount" flat-discount option.
- Approve: "List of Scholarship Given" — Type, %, Discounted Amount, Status (APPROVED/NOT APPROVED observed), unconfirmed plain-GET Approve action. "Merit Based" is a label only — no field ties it to an actual stored Result/score threshold.

**Finance Reports:** Complete Fee Reports (Complete Finance Report — school-wide Paid/Remaining Fee+Installments+grand total; Detailed Finance Report; Student Fee Plan). Yearly Reports (single summary row: Total Expected Income, Income Till Now, Remaining).

**Exam Fee ↔ exam access:** Exam Fee is purely a billing line item — no gate found anywhere checking payment status before marks entry/exam participation. Not destructively tested end-to-end.

**Late fee/fine:** confirmed absent entirely — re-checked field-by-field across Class Fee Plan, Student Fee Plan, and Detailed Finance Report. No such field exists anywhere.

**Finance-specific work queues (not duplicates of Students/School views):**
- New Admission: lists newly admitted students still needing a fee plan — clicking a name goes to Student Fee Plan.
- List of New Classes: lists newly created classes still needing a Class Fee Plan; reveals ClassSection carries **Capacity** and **Days-of-Week** fields not shown in the standard Classes view.

---

### B.5 — Module: Attendance

**Marking:** Section → Class → Filter → roster with editable Attendance Date (defaults today) and, per student, a status dropdown + free-text Remarks, submitted in one batch. **Statuses: Present, Absent, Late, Leave — four states.** All default to Present on load.

**Edit Attendance:** identical UI, but requires an explicit date entered first — this is how a past day gets corrected.

**Reporting:** Report Type (Complete Attendance List, Attendance List, Maximum Absent List) × Date Selection (Daily, Optional Date, Monthly, Term, Annual) × Section→Class Type→Class→Student cascade, plus Single Student and Section Wise standalone reports.

**Holidays:** broken in the reference build — the link 404s. Unverifiable whether holidays block marking.

**Relationship to Exams:** no attendance-percentage gate found anywhere in exam or promotion screens.

---

### B.6 — Module: Communication

No two-way messaging exists anywhere — only one-way broadcast tools.

**SMS:** Send SMS to Student/Teacher/Staff, View SMS. Student variant: message category (CURRICULAR, STUDENT DEVELOPMENT, HOLIDAYS, GREETINGS, ACADEMICS, SSC, HSSC, CAMBRIDGE, ABSENT, ACCOUNT) or free text, recipients via Section→Class drill-down or individual selection. View SMS is a sent-log (roll no, receiver, phone [plaintext], timestamp, sent-count widgets).

**Notice Board:** Notice, Saved Notice, Add Notice (Subject, "Notice for" [Teacher/Student, whole-audience], Description, Schedule), Student Notice (same Section→Class→Student cascade, targeted).

**Confirmed absent:** no Teacher↔Parent thread, inbox, or reply mechanism anywhere in Admin — a full sidebar sweep, not a partial check.

---

### B.7 — Confirmed Absent Modules (verified via two full sidebar sweeps)

- **Timetable/Schedule** — no module, no menu item, nothing. No reference pattern exists to build from.
- **Transport/Routes/Vehicles/Fuel Usage** — completely absent. No reference pattern exists.
- **Assignments (standalone)** — "Home Work" exists only as a marks-entry category tab inside Junior/Middle exam grading, not a due-date/submission-tracking feature.

---

### B.8 — Peripheral & Adjacent Features (documented, low priority)

- **Targets:** Admission Target / seat-quota planner (Academic Year + numeric target per class). No link to Terms/Exams.
- **Remarks:** bank of canned "Student Performance Remark" templates — likely feeds report-card remarks.
- **Old Student Registration** (actually titled "Pre System Students Registration, Board & Cambridge Only"): legacy-data backfill for a student's exam history predating this system. Not re-enrollment or backdated admission.
- **Point System (Junior):** full merit/behavior points system, separate from marks — dated point values from a large fixed catalog (Homework Done +1, GAT 1st in Country +50, Honesty +10, Cleanliness Weekly +5, etc.).
- **Extra Classes (Junior):** remedial/tutoring session log (Teacher, Subject, Class, Date, Student(s), Topic).
- **Syllabus (Junior):** plain static-document upload/download, not structured topic tracking.
- **Cambridge enrollment mechanism:** a genuine Student × Subject many-to-many mapping (pick Academic Year + Class Type + Subject → check off students), scoped to Class Type/Academic Year.
- **200 Essentials:** a school reading program (Book Marking, Monthly Book/Page Targets, reading-comprehension "Exam Report" distinct from core Examination).
- **Activity:** student awards/achievements log (International/National/School Award, Activity, Other + date/details).
- **Extras:** generic school-events calendar (Event Manage) + a separate external Cambridge-exam candidate registration/session list, distinct from internal Cambridge academic exams.
- **Reports:** Usage Report (generic system stats), Staff Report and Student Report (large filterable builders surfacing many undocumented fields — additional staff roles: Principal, Coordinator, HOD, Accountant, Admin Officer, Librarian, Cook, Domestic Staff, etc.; student fields: B-Form/CNIC, Hostel Status, Entry Test Date, Father/Mother Occupation; attendance broken into All/Absent/Late/Leave; Cambridge GPA/exam-comparison reports), Examination Report (straightforward generator).
- **Document:** confirmed generic file storage (Official/Essential Documents, Annual Plans, Book Lists, Letters And Notices, User Manual) plus a Subject Distribution item linking to static Excel files.
- **Web Mails:** public-website contact-form inboxes, not real email — Job Applicants, Contact Us, **Admission** (a pre-admission inquiry/lead form: Name/Age/Class Passed/Class Applied/Received/Read/Status — upstream of and distinct from the real Registration/Admission flow), FeedBacks.

---

## PART C — GAPS vs. THE ORIGINAL DATA MODEL

Original modeled entities: User, Admin, VicePrincipal, Teacher, Parent, Section, ClassSection, Subject, Student, Enrollment, Attendance, Exam, Result, ReportCard, FeePlan, FeeChallan, Scholarship, TransportRoute.

- No Parent entity/account/portal — embedded fields only.
- Plaintext password storage/display for Teacher and Student logins.
- Admin is not standalone — derived from Staff records via Privilege assignment. Role types are richer than modeled: Admin Officer, Hostel Warden, School Software Administrator, Principal, Coordinator, HOD, Librarian, Cook, Domestic Staff, and more.
- ClassSection → Teacher (single "class teacher" field) is a real, unmodeled relationship.
- Teacher↔Subject↔Class is three separate assignment tracks (general, Cambridge, Board), not one flat link.
- **Exam is four structurally distinct implementations — confirmed as the final build decision, not a gap to resolve** (see Part A.4).
- FeePlan is genuinely two-tier as implied, but the class-level "Increase in Fee %" field isn't modeled.
- Scholarship has a 7-category type system, % vs. flat-amount choice, and explicit fee-category scope ("Scholarship On") — none modeled.
- Unmodeled statuses: Freezed (student hold), Locked (class and Board Group).
- Free-text Expulsion Reason field.
- A legacy exam-history backfill concept exists (Old Student Registration) implying students can carry exam history predating their record.
- No Timetable module exists at all — fully absent, no reference pattern.
- No Transport module exists at all, despite TransportRoute being modeled — fully absent, no reference pattern.
- No two-way messaging exists — only one-way broadcast SMS/Notices.
- VicePrincipal has no Section-scoping mechanism anywhere in the UI — a flat privilege label, not an enforced 1–1 relationship.
- FeePlan and FeeChallan are more decoupled than modeled — a FeePlan can exist with computed balances while zero Challans exist; challan generation is a distinct, separate action.
- Attendance has four statuses (Present/Absent/Late/Leave), not binary/ternary.
- New entities/concepts with no model counterpart: AdmissionTarget, RemarkTemplate, merit/behavior Points, ExtraClass, ReadingProgress/BookLog, Achievement/Activity log, generic Event, external-exam CandidateRegistration, AdmissionInquiry/Lead.
- ClassSection carries Capacity and Days-of-Week fields.
- Cambridge enrollment is a genuine Student × Subject many-to-many mapping, richer than the modeled flat Student→ClassSection Enrollment.
- No late fee/fine field exists anywhere in Finance — confirmed explicitly.
- The Final Marks/Annual Result/Report Card pipeline has no usable data past ~2019 in this instance.

---

## PART D — OPEN QUESTIONS (Not Resolvable by Further Browsing)

- Grade-computation formula and pass/fail threshold — no populated Success Table/Fail Students report was available.
- Whether/how a per-subject max-marks cap is enforced — Max Marks config screen returned HTTP 500 on every record tried.
- Report Card's exact fields/layout, format, and any approval/lock step — blocked entirely by absence of post-2019 marks data. **Needs direct input from the reference site's owner.**
- What "Locked" actually restricts on a Class or Board Group.
- Full Challan status vocabulary beyond "NOT PAID."
- Whether unpaid Exam Fee challans gate exam participation.
- What happens to Enrollment/ClassSection records on "Promote Class" or staff "Left" (both unconfirmed one-click actions, deliberately not triggered).
- Whether Edit Student contains additional sub-record fields beyond the read-only Detail page (blocked by a password gate).
- Whether Holidays block attendance marking (the marking screen 404s — a site bug, not a permission gate).
- The full Fee Status lifecycle beyond "NOT PAID" (no generated Challan existed in the accessible dataset to observe further states).
- Whether attendance percentage feeds into exam/promotion eligibility.
- **Why no Final Marks/Annual Result data exists past ~2019** — genuine process change at the school vs. a config/permissions quirk on this login. The single most important open item, since it also blocks the Report Card question above.

---

## PART E — LOCKED IMPLEMENTATION DECISIONS

These are decisions already made for this project's build — not open questions:

1. **Examination navigation and structure: replicate the reference site exactly** — four separate top-level sections (Junior, Middle, Board, Cambridge) as documented in Part A.2/A.4, not a unified single Exam entity/menu.
2. **Security:** hash all credentials (bcrypt/argon2) — never store or display plaintext passwords, despite the reference site doing so.
3. **State-changing actions:** use POST + explicit confirmation for anything like Approve/Reject/Promote/Left — never bare unconfirmed GET links.
4. **Parent entity:** build a real Parent entity + account + linkage — the reference site's total absence of one is a gap to fix, not a pattern to copy.
5. **Timetable and Transport:** clean-slate design — no reference pattern exists for either.
6. **Late fee/fine:** add this field to FeePlan — a real-world requirement the reference site never had.