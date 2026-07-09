# Reference Site Audit — Teachers, Students, Examination, Finance
*Compiled from a live admin-portal walkthrough. Source system uses PHP-style URLs; treat every field/dropdown/status list below as ground truth for what to replicate or deliberately improve on.*

---

## 1. System-Wide Observations (read this before anything else)

**Security anti-patterns found — do not replicate these:**
- Teacher and Student login passwords are stored/displayed in **plaintext** on their detail pages. Your new build must hash credentials (bcrypt/argon2) even if it means giving up the "admin can view password" convenience.
- Several state-changing actions (Approve/Reconsider admission, staff "Left") are **unconfirmed GET links** — a single click, or a crawler following the link, executes the change immediately. Use POST + explicit confirmation for any destructive/state-changing action.

**Structural patterns worth knowing before you design your schema:**
- **Admin accounts are not a standalone entity** — they're created *from* an existing Staff/Teacher record (School → Post Category → pick Staff → assign a Privilege). A separate base "Admin" superuser role also exists outside this flow.
- **There is no Parent entity or Parent portal anywhere.** Parent/guardian data is just embedded fields (Father Name, Father Job, Mother Name, Mother Job) on the Student record, plus an empty "Contact Person" block whose sub-fields couldn't be confirmed (password-gated).
- **Exam is not one unified entity.** It's four structurally separate implementations — Junior/Middle, Board, Cambridge — each with its own exam-type vocabulary, its own creation form, and (for Board) its own grouping concept (Board Group / Class Type) that isn't ClassSection at all. Decide early whether you want to replicate this fragmentation or deliberately unify it behind a shared `Exam` model with a `type` discriminator — see §11.
- **Only one branch/school exists in this data**, but the Transfer feature (staff and student) implies multi-branch was designed for. Decide if you need that from day one or can defer it.

---

## 2. Module: Teachers / Staff

### Navigation
Sidebar → **Staff**: Dash Board, Teachers, Add New Teacher, Transferred(IN), Transferred(OUT), Staff Vacated, Staff (non-teaching), Add New Staff.
Sidebar → **Administrator**: Administrator, Add Administrator.
Sidebar → **School**: Sections, Classes, Subjects, Terms, Academic Year (the structures teachers link to).

### All Teachers list
Search box; columns Name, Post, Add Date; row actions **Edit | Left | Transfer**. Paginated.
Post values: TEACHER, VISITING TEACHER, COORDINATOR, VICE PRINCIPAL, PRINCIPAL, GUIDANCE VICE PRINCIPAL, HOD.

### Add New Teacher — full field list
- **Required:** Post (dropdown), ID Card Number (numeric), First Name, Last Name, NOC checkbox (*"Staff registration is not allowed without NOC!"*), Teacher Subject (~30 options, includes "CLASS TEACHER"/"ASSISTANT TEACHER" as pseudo-subjects), Nationality (full country list), Teacher Login username, Password/Retype (min 6 chars), Gender (radio), Marital Status (radio), Picture (upload), Date of Birth.
- **Optional:** Email, Comments.
- **Qualification 1–3** (repeatable): Institute, Exam Passed, Year/Session.
- **Experience 1–3** (repeatable): Organization, Position, Period.
- **Present & Permanent Address:** Address, Town, City, State, Postal Code, Phone, Mobile, Country.
- **Reference 1–3** (repeatable): Name, Designation, Institute, Email.
- **Compensation:** Previous Package, Basic (salary).
- Date of Joining (required), Remarks.

### Edit Teacher
Same core fields pre-filled, but **omits** Qualification/Experience/Reference blocks — only basic info + addresses + Previous Package/Basic/Date of Joining/Remarks.

### Transfer / Transferred lists
Transfer form: Branch Name (dropdown) + Transferred Date → "Transfer Staff." Transferred-IN list has an **Add** action to finalize into a full record; Transferred-OUT is read-only.

### Staff Vacated ("Left")
List of Name, Left Date, Edit. The "Left" action from the main list is a plain link with a JS `confirm()` dialog only — no server-side second confirmation. Executes immediately on OK.

### Non-teaching Staff
Parallel roster: Security, Technician, Gardener, Librarian, Director, Receptionist, Hostel Receptionist/Secretary/Cook, Electrician, Janitor, Head of Student's Development, Public Relations. Same Edit/Left/Transfer actions. "Staff" is a broader entity than "Teacher."

### Administrator (login/privilege layer)
Add Administrator: select School → Post Category (Teachers / Admin Staff / Other Staff) → existing Staff Name → username/password → **Privilege**: Admin Officer, Vice Principal, School Software Administrator, Hostel Warden. A separate base "Admin" superuser also exists. Admin accounts are *derived from* staff records, not a distinct entity.

### Teacher ↔ Class/Subject linkage
- **ClassSection → Teacher:** each class (School → Add Class) requires selecting one Teacher as "class teacher" at creation time — Class Name+Section, Class Type, Total Week Days (5/6), Class Capacity, Class Description.
- **Subjects have no teacher field at creation.** The real many-to-many link lives on each **Teacher Detail page** (`teacherDetail.php`), which has three separate "Assign Subject" tables: **Subjects** (Junior/Middle), **Cambridge Subjects**, **Board Subjects** — each its own Class+Subject-Type assignment form. Organized by curriculum track, not one unified list.
- Classes/Board Groups can be **Locked**. Effect unconfirmed (Edit form showed nothing disabled) — likely enforced elsewhere (admission dropdowns, promotion). Flagged as open question.

---

## 3. Module: Students

### Navigation
Sidebar → **Students**: Students, Change Password, Transferred(IN), Old Student Registration, Registration, Admission, Add Student Fee, Rejected, Expelled/Left, Graduated, Transferred(OUT), Freezed.

### Students list
Drill-down, not a flat table: Section (with live counts) → Class (with live counts) → roster (Sr.#, Name, Roll No, Class, Father Name; actions **Edit | Expel/Left | Freeze | Graduate | Transfer**). Includes a Search box and a "Students' Birthdays" filter widget.

### Admission pipeline (two stages)
**Stage 1 — Registration** (`pre_addmission.php`): B Form/CNIC No, First Name, Last Name, Nationality, Gender, DOB, Email, Father Name, Father CNIC, Section, Class, full Present Address block, **Entry Test Date** (all required). No fee/payment/file-upload fields at this stage.

**Stage 2 — Admission queue** (approval): table of Name, Reg#, Class, Section, Test Date; actions **Registration Payment | Approve | Reject | Reconsider**.
- Approve / Reconsider: unconfirmed plain GET links (no dialog at all).
- Reject: has a JS confirm dialog.
- Registration Payment opens a printable 3-copy **Payment Challan** for "Registration Fee" — confirms fee logic is bundled directly into admission.

### Student Detail (read-only, no gate)
B Form, Nationality, First/Last Name, Father Name, Mother Name, Father Job, Mother Job, DOB, Gender, School, Registration#, Class, Roll #, Group/Section, Email, Entry Test Date, Marks (%), Entry Test Result (PASS/FAIL), Admission Date, **Scholarship (Y/N)**, **Hostel Student (Y/N)**, login block (plaintext, populated only once admitted), plus empty section headers for Present Address / Contact Person / Previous Details / Entry Test Details (contents unconfirmed — gated). "Get Admission Slip Here" button (likely PDF).

### Edit Student
Routes through a **password-confirmation security gate** — not present on Teacher edit. Could not be passed; actual Edit form fields unconfirmed.

### Status states
- **Rejected:** action "Re Open" → back to admission queue.
- **Expelled/Left:** free-text Reason field (real examples: "FEE DEFAULTER," "HEALTH ISSUES," "JOINING ANOTHER INSTITUTE," "EXPELLED BY DISCIPLINE COMMITTEE"). Action "Re Open."
- **Graduated:** Name, Roll No, Class, Year of Graduation.
- **Freezed:** a distinct temporary-hold status (not an exit). Actions **Unfreeze | Expel/Left**.
- **Transferred (IN/OUT):** mirrors staff transfer pattern exactly.

### Add Student Fee (per-student fee plan)
Fields: Admission Fee, Annual Fee, Security Fee, Tuition Fee, Lab Fee, Sport Fee, **Exam Fee**, Other Fee, No. of Installments. Confirms fee plans are assignable **per individual student**, not only per class.

### Parent linkage — confirmed gap
No dedicated Parent module, account list, or login-creation screen exists anywhere. Guardian data is embedded fields only.

### Student login pattern
Auto-generated Username/Password the moment a student is admitted (plaintext, on Detail page) — no separate creation screen. Standalone **Change Password** screen lets admin reset by Roll Number, no old password required.

### Promotion
Not inside the Students section — lives under Examination (see §4.5), since it's triggered from the final-term exam record, not from the student roster directly.

---

## 4. Module: Examination

### 4.1 Terms / Academic Year
Sidebar → School → Terms, Add Terms, Academic Year, Add Academic Year.
- **Academic Year** (top-level container): Starting Date, Ending Date only.
- **Term** (child of Academic Year): Term Name, Academic Year (dropdown), Term Starting Date, Term Ending Date, optional Description. **Terms are global/school-wide — never per-class.**
- **Current-term gating confirmed:** Sidebar → Examination → **Start Term Examination** picks Academic Year + Term, confirms dates, then "Start Term." This action appears to generate the actual per-ClassSection exam records — until run, that term has zero rows anywhere downstream (Examination list, Success Table, Promotion). This is a real workflow gate, not just a status flag.

### 4.2 Structural surprise: four separate exam systems
The top-level "Examination" menu only holds 3 items (Start Term Examination, GAT-LAPLA Results, GAT-LAPLA Result Card — the latter two are a *separate, mostly-dormant* standardized-test tracker, 2012–2017 data only). The real exam functionality is split across four independent sidebar sections with **no shared exam table**:

**Junior:** Examination, My Performance Duration, Add Point, Point System, Add Extra Classes, Extra Classes, Syllabus, Annual Result.

**Middle:** Examination, Classes Success Table, Fail Students, Annual Result.

**Board:** Examination, Add Board Exam, Board Exams, Add Board Group, Board Groups, Add Board Subject, Board Subjects, Student Registry, Student Result Entry, Student Results.

**Cambridge:** Examination, Start Cambridge Exam, Add Students, Add Subjects, Subjects, Annual Results.

### 4.3 Junior / Middle exams
Running "Start Term Examination" auto-creates one exam record per active ClassSection for that term. List shows Exam Name (= Term name), Class, Section, Term Duration, and a Reports cluster: **In-Class Performance | Home Work | Quizzes | Final Marks | Term Remarks | Max Marks**, plus per-row **Lock**, and (on a class's final term only) **Promote Class**.

Marks entry: Class + Section + assigned Teacher shown automatically → Subject dropdown (scoped to that class) → tab per category → **GO** loads a bulk table (Roll #, Picture, Name, one text input per student). No client-side max-marks cap found; likely server-side only if it exists at all. The dedicated **Max Marks config screen returned HTTP 500** on every record tried — unconfirmed.

"Classes Success Table" and "Fail Students" are Middle-only reports — matches the pattern from your reference materials, but neither returned populated data in this session, so the actual **grading formula / pass-fail threshold is unconfirmed**.

### 4.4 Board exams (SSC/HSSC)
The most different of the four. Not tied to ClassSection directly — tied to a **Board Group** (curriculum stream: BIOLOGY, PRE-MEDICAL, PRE-ENGINEERING, ICS-STATS, ICS-PHY, COMPUTER) + **Class Type** (SSC 9, SSC 10, HSSC 1, HSSC 2).

- **Add Board Exam:** Exam Type (Assessment / Grand / Send Up / Week / Pre Board), Group Type, Class Type, Board Group Name, Exam Name (free text), Description.
- **Board Groups:** independently lockable/editable records.
- **Student Registry:** assigns individual students into a Board Group per Academic Year — carries an explicit warning: *"if you will change students' group, all entered marks will be deleted for selected academic year."* This is a real business rule to replicate.
- **Student Result Entry:** Academic Year → Group Type → Class Type → Board Group → Subject Type → per-student marks (same bulk pattern as Junior/Middle). **Student Results** is the same drill-down without the Subject step.

### 4.5 Cambridge exams (O Level / A Level)
Simplest creation form of all four: **Start Cambridge Exam** is just an Academic Year dropdown + Add. Real structure lives in the Cambridge Examination list, organized by Year+Class: **Previous Exams** (Quiz/Week), **Create Exam** (Final Term Result), **Annual Exams** (Quiz/Week, Final Term Result, Mock), **Monthly**, plus Cambridge Results, Topics/Remarks, Announcement.

Exam-type vocabulary is **again different**: Quiz, Week(ly), Mock, Final Term Result — a third distinct taxonomy alongside Middle's (In-Class/Homework/Quizzes/Final Marks) and Board's (Assessment/Grand/Send Up/Week/Pre Board). Cambridge also uniquely has a Topics (syllabus coverage) tracker and an Announcement feature.

### 4.6 Promotion
Separate sidebar item (`promotion.php`), structurally the same list as Examination filtered to final-term-of-year rows (Year, Class, Section, Duration, **Promote Class** link). The link is a **bare unconfirmed GET action**, scoped by `class_id` — so promotion is a **bulk whole-class action**, not per-student and not automatic on result entry; an admin must deliberately trigger it per class. Effect on Enrollment/ClassSection records unconfirmed (not triggered, to avoid altering real data).

### 4.7 Report Card — unconfirmed
No menu item is literally called "Report Card." The two candidates:
- **GAT-LAPLA Result Card** — a separate, mostly-dormant standardized external test tracker, not the general report card.
- **Annual Result → Student Result** (present under Junior, Middle, Cambridge) — most likely the actual generator, but its class drill-down and dependent Class dropdown did not render in this session (unclear if no data exists yet for the current term, or a session/referrer guard). **Actual report card fields, format, and any lock/approval step remain unconfirmed** — needs a follow-up pass once a term's marks are fully entered, or direct confirmation from whoever built the reference site.

---

## 5. Module: Finance / Fees

### Navigation
Sidebar → **Finance**: New Admission, List of New Classes, Class Fee Plan, Student Fee Plan, Challan, Scholarship, List of Scholarship Given.
Sidebar → **Finance Reports**: Complete Fee Reports, Yearly Reports.

### FeePlan — confirmed two-tier hierarchy
- **Class Fee Plan** (per-ClassSection default): same categories as student-level (Admission/Annual/Security/Tuition/Lab/Sport/**Exam**/Other Fee) plus a unique **"Increase in Fee (%)"** field for year-over-year escalation.
- **Student Fee Plan** (per-student override): identical categories minus Increase-in-Fee%, plus No. of Installments.
- In this live data, **no class-level defaults were actually configured** — every plan was set individually per student. The UI itself surfaces this ("Record not found for these classes so you have to insert the class fee plan 1 by 1").

### Challan lifecycle
Drills Section → Class → Student, with a bulk **"Print Challan For Class"** and per-student challan history (Challan No, Class, Instalment Number, **Status**, Total Amount, actions **Pay | Edit | Print Challan**). Each installment of a fee plan auto-generates its own challan row (e.g. 12 installments = 12 challans). **Only "NOT PAID" was observed** in this dataset — full status vocabulary (Paid/Overdue/etc.) unconfirmed. No automated reminder/overdue mechanism visible in-app (a separate SMS module exists but no confirmed automatic link).

### Scholarship — two-step workflow
**Step 1 (Award):** drill to class → student's current award shown as "Awarded(X%)" → award form: **Scholarship Type** (Sibling, Need Based, Staff, Hafiz Quran, Merit Based, Other, Sport Based), **Scholarship On** (Tuition Only / Admission Only / Both — **Exam Fee is never an option**, so exam fees can't be scholarship-discounted), Scholarship Percentage — plus a separate **"Award Scholarship By Amount"** section for flat-amount discounts.
**Step 2 (Approve):** "List of Scholarship Given" — Scholarship Type, %, Discounted Amount, **Status** (both APPROVED and NOT APPROVED observed), unconfirmed plain-GET **Approve** action. Same admin session does both award and approval; no evidence of a separate requester role. "Merit Based" is a label only — no field ties it to an actual stored Result/score threshold; the merit link is manual, not automated.

### Finance Reports
- **Complete Fee Reports** → Complete Finance Report (school-wide: Paid Fee, Paid Installments, Remaining Fee, Remaining Installments, Total Fee, Total Installments + grand total), Detailed Finance Report, Student Fee Plan.
- **Yearly Reports** → single summary row: Total Expected Income, Income Till Now, Remaining.
- No distinct class-wise revenue report beyond what's derivable from the per-class grouping in Complete Finance Report.

### Exam Fee ↔ exam access
Exam Fee is purely a **billing line item** — no gate was found anywhere (marks entry, Examination list, Student Registry, Report Card) checking payment status before allowing a student to be examined. Treat as inferred-absence, not confirmed — wasn't tested end-to-end (e.g. deliberately trying marks entry against an unpaid-Exam-Fee student).

---

## 6. Module: Attendance

### Navigation
Sidebar → **Attendance**: Attendance (report builder), Attendance (Marking), Edit Attendance, Holidays (Marking).

### Marking (the actual daily-entry screen)
Flow: Section → Class → Filter → roster loads with an editable Attendance Date field (defaults to today) and, per student, a **status dropdown + free-text Remarks box**, submitted in one batch via "Submit Attendance." **Status options: Present, Absent, Late, Leave — four states**, not the binary/ternary pattern often assumed. Every student defaults to "Present" on load.

### Edit Attendance
Identical roster/marking UI, but requires an explicit date to be entered first (won't load without one) — this is how a past day gets corrected.

### Reporting
The "Attendance" sidebar item (separate from Marking) is a report builder: Report Type (Complete Attendance List, Attendance List, Maximum Absent List) × Date Selection (Daily, Optional Date, Monthly Report, Term Report, Annual Report) × Section→Class Type→Class→Student cascade. Plus two standalone reports: Single Student Attendance Report, Section Wise Attendance Report.

### Holidays
**Broken in the reference build** — the sidebar link 404s (`security_check_attendance.php?page=school_holiday.php`), confirmed via direct navigation and repeated clicks. Holiday date fields and whether holidays block marking on those dates could not be verified — this is a genuine site bug, not a permission restriction.

### Relationship to Exams
No attendance-percentage gate was found anywhere in the exam or promotion screens — attendance and exam eligibility appear to be fully decoupled in this system (or the gate is enforced silently server-side with no admin-visible control).

---

## 7. Module: Communication

There is **no two-way messaging** anywhere in the admin view — only one-way broadcast tools. This is a significant divergence from what a Parent↔Teacher message thread would imply.

### SMS
Sidebar: Send SMS to Student, Send SMS to Teacher, Send SMS to Staff, View SMS. The Student variant: pick a message **category** (CURRICULAR, STUDENT DEVELOPMENT, HOLIDAYS, GREETINGS, ACADEMICS, SSC, HSSC, CAMBRIDGE, ABSENT, ACCOUNT — likely template triggers) or write a free message, then choose recipients via a Section→Class drill-down or individual student selection. **View SMS** is a sent-log: roll no, receiver name, phone number (plaintext), timestamp, plus sent-count widgets (today / 7 days / 30 days / all-time — 34,678 total in this instance).

### Notice Board
Sidebar: Notice, Saved Notice, Add Notice, Student Notice. **Add Notice**: Subject, "Notice for" (Teacher or Student — whole-audience broadcast), Notice Description, Schedule button. **Student Notice**: the same Section→Class→Student cascade as SMS, with Subject + Description — a more targeted variant of the same broadcast pattern.

### Confirmed absent
No Teacher↔Parent thread, inbox, or reply mechanism exists anywhere in the Admin view. This was a full sidebar sweep, not a partial check — worth treating as a genuine gap against the data model's implied Parent-facing "Send Message to Teacher" flow, not an oversight in the audit.

---

## 8. Confirmed Absent Modules

Two full menu sweeps (every top-level sidebar section expanded: School, Staff, Students, SMS, Attendance, Notice Board, Examination, Promotion, Finance, Finance Reports, Junior, Middle, Board, Cambridge, 200 Essentials, Activity, Extras, Reports, Administrator, Document, Web Mails) confirmed these **do not exist at all** in the reference system, despite both diagrams depicting them:

- **Timetable / Schedule** — no module, no menu item, nothing. This will need to be designed from scratch; there's no reference implementation to draw from.
- **Transport / Routes / Vehicles / Fuel Usage** — same: completely absent, not just missing fields. The `TransportRoute` entity in your data model has no real-world counterpart to check field names against.
- **Assignments (standalone)** — "Home Work" exists only as a marks-entry category tab inside Junior/Middle exam grading (alongside In-Class Performance, Quizzes, Final Marks) — a grading bucket, not a due-date/submission-tracking feature. If you want real assignment creation/submission tracking, that's a net-new feature with no reference pattern.

---

## 9. Closing-Pass Addendum: Peripheral & Adjacent Features

This pass targeted sidebar items named in earlier findings but never opened, plus a full sweep of remaining top-level menus, specifically to close out Teachers, Students, Examination, and Finance. All four modules are now at the point of diminishing returns — see the coverage assessment at the end of this section.

**School → Targets:** an Admission Target / seat-quota planner (Academic Year + a numeric target per class, Pre-Nursery through A2 Level). No link to Terms or Exams.

**School → Remarks:** a bank of canned "Student Performance Remark" templates (handwriting, focus, cooperation, etc.) — almost certainly feeds report-card remarks, not a scheduling object.

**Students → Old Student Registration** is actually **"Pre System Students Registration (Board & Cambridge Only)"** — a legacy-data backfill tool (Name + up to five Academic-Year/Class pairs) for entering a student's exam history from *before* this system existed. Not a re-enrollment or backdated-admission flow.

**Junior exams → Point System:** a full **merit/behavior points system**, entirely separate from academic marks — dated point values from a large fixed catalog (Homework Done +1, GAT 1st in Country +50, Honesty +10, Cleanliness Weekly +5, etc.). Not in your data model at all.

**Junior exams → Extra Classes:** logs remedial/tutoring sessions (Teacher, Subject, Class, Date, Student(s), Topic) — a distinct concept from regular class scheduling, not in your model.

**Junior exams → Syllabus:** confirmed to be plain static-document upload/download (PDFs), not structured topic/coverage tracking.

**Cambridge → enrollment mechanism confirmed:** getting a student into the Cambridge track is a **Student × Subject mapping** (pick Academic Year + Class Type + Subject → check off students from a roster), not a flag on the Student record and not a standalone enrollment table. This is more granular than your generic `Enrollment` entity, which only maps Student→ClassSection.

**Finance → New Admission / List of New Classes:** confirmed to be **work queues**, not duplicate views — "New Admission" lists students still needing a fee plan assigned; "List of New Classes" lists classes still needing a Class Fee Plan, and in the process reveals that ClassSection carries **Capacity** and **Days-of-Week** fields not previously documented.

**Full sidebar sweep result:** everything remaining (200 Essentials reading program, Activity/Achievements log, Extras' generic Event Manager and separate external Cambridge-exam candidate registrar, Reports' Staff/Student report builders, Administrator's additional role types, Document's generic file storage, Web Mails' public-site contact-form inboxes) is either unrelated to your four core modules or a minor adjacent feature. Two items are worth flagging specifically: **Reports** and **Administrator** surface additional staff role types beyond Admin/VicePrincipal/Teacher (Admin Officer, Hostel Warden, School Software Administrator, Principal, Coordinator, HOD, Librarian, Cook, Domestic Staff, etc.) — your role model is flatter than what this system actually supports. And **Web Mails → Admission** is a public-website admission *inquiry/lead* form (Name/Age/Class Passed/Class Applied/Status) — genuinely upstream of and distinct from the real Registration/Admission flow.

**Late fee / fine — confirmed absent, not just unchecked.** Class Fee Plan, Student Fee Plan, and the Detailed Finance Report were all re-examined field-by-field. No late fee, fine, or penalty field exists anywhere in this system.

**Report Card — root cause found.** This is the most important finding of this pass. Every term/class combination checked (Middle, Board, Cambridge, GAT-LAPLA) has **no exam data past ~2019** — populated terms simply stop existing after that point, despite admissions, fee plans, and finance activity continuing into the current 2025-2026 academic year. Every Final Marks field checked was blank; the Annual Result search dropdowns render with zero populated options; class-result links silently redirect back to the empty search form. **The report card was never non-renderable because of a bug or missing feature — there is simply no marks data anywhere in this instance for it to render.** This can't be resolved by further browsing; it needs a direct question to whoever runs the reference site (see below).

### Coverage assessment
Teachers, Students, Examination, and Finance have now been swept exhaustively from the admin side — every sidebar item across every top-level menu has been opened or explicitly ruled out as unrelated. What remains open is not closable by more browsing:

1. **Why the Final Marks/Annual Result pipeline has no data since ~2019** — genuine behavior change at the school (switched to a different process?) vs. a config/permissions quirk on this specific login. Ask the site owner directly.
2. **The actual Report Card layout/fields** — can only be confirmed once real marks exist to render against, or by asking the site owner to describe/screenshot one from when the feature was in active use.

Everything else surfaced this pass is now fully documented. This module set is ready to treat as closed.

---

## 10. Confirmed Gaps vs. the Original Data Model

- No Parent entity/account/portal — embedded fields only.
- Plaintext password storage/display for both Teacher and Student logins.
- Admin is not standalone — derived from Staff records via a Privilege assignment, with User/Admin/VicePrincipal/Teacher overlapping far more than a flat entity list suggests. **Role types are richer still**: Admin Officer, Hostel Warden, School Software Administrator, Principal, Coordinator, HOD, Librarian, Cook, Domestic Staff, and more, found via Reports/Administrator.
- ClassSection → Teacher (single "class teacher" field at creation) is a real relationship, unlisted in the original model.
- Teacher↔Subject↔Class is three separate assignment tracks (general, Cambridge, Board), not one flat link.
- Exam is not unified — four structurally distinct implementations, each with a different exam-type vocabulary; Board is tied to Board Group/Class Type rather than ClassSection.
- FeePlan is genuinely two-tier (class default + per-student override) as implied, but the class-level "Increase in Fee %" field isn't modeled.
- Scholarship has a 7-category type system, a % vs. flat-amount choice, and an explicit "Scholarship On" fee-category scope — none modeled.
- Unmodeled statuses: **Freezed** (student hold, distinct from active/expelled/graduated), **Locked** (class and Board Group).
- Free-text Expulsion Reason field.
- A "Pre System Students Registration" feature exists for backfilling historical Board/Cambridge results across prior academic years — implies a student can carry exam history predating their record in the system.
- **No Timetable module exists at all** (not partial — fully absent). Your build has no reference to check field names, generation logic, or teacher/class conflict rules against.
- **No Transport module exists at all**, despite `TransportRoute` being a defined entity in the model — same as above, this is net-new design with no reference pattern.
- **No two-way messaging exists.** Only one-way broadcast SMS and Notices (Admin/Teacher → whole class or individual students). The data model's implied Parent→Teacher message flow has no counterpart at all.
- **VicePrincipal has no Section-scoping mechanism.** Selecting "Vice Principal" as a Privilege in Add Administrator adds no Section field anywhere in the form or DOM — it's a flat label, not an enforced 1–1 relationship to a Section as the model implies.
- **FeePlan and FeeChallan are more decoupled than modeled.** A student can have a fully computed FeePlan (with remaining balance and installment count) while having **zero actual FeeChallan records** — challan generation looks like a distinct, separate action rather than an automatic consequence of creating a fee plan. Design your own system's automation level deliberately here rather than assuming one follows the other.
- **Attendance has four statuses** (Present/Absent/Late/Leave), not the two or three most simple models assume.
- **New entities/concepts with no counterpart in the model at all:** AdmissionTarget (seat-quota planning), RemarkTemplate (canned report-card comments), merit/behavior Points system, ExtraClass (tutoring session log), ReadingProgress/BookLog (200 Essentials reading program), Achievement/Activity award log, generic Event, external-exam CandidateRegistration, and AdmissionInquiry/Lead (public-site pre-admission contact form, upstream of real Registration).
- **ClassSection carries Capacity and Days-of-Week** fields, surfaced via the Finance "List of New Classes" queue — not in the modeled entity.
- **Cambridge enrollment is a genuine Student × Subject many-to-many mapping** scoped to Class Type/Academic Year — richer than the model's flat Student→ClassSection `Enrollment`.
- **No late fee/fine field exists anywhere in Finance** — confirmed explicitly across FeePlan, Challan, and Finance Reports, not merely unobserved.
- **The Final Marks / Annual Result / Report Card pipeline has no usable data past ~2019** in this instance, despite other activity (admissions, fees) continuing to present day — root cause unconfirmed, see Open Questions.

## 11. Open Questions / Needs Verification

- Grade-computation formula, pass/fail threshold — no populated Success Table/Fail Students report was available to confirm.
- Whether/how a per-subject max-marks cap is enforced (Max Marks config screen returned HTTP 500 on all records tried).
- Report Card's actual fields, format (PDF/print), whether it pulls Attendance, and any approval/lock step — could not get the generator to render output.
- What "Locked" actually restricts on a Class or Board Group (Edit form showed nothing disabled).
- Full Challan status vocabulary beyond "NOT PAID."
- Whether unpaid Exam Fee challans gate exam participation (no check found, but not destructively tested).
- What happens to Enrollment/ClassSection records on "Promote Class" or staff "Left" (both are unconfirmed one-click actions, deliberately not triggered).
- Whether Edit Student contains additional sub-record fields (Contact Person, Previous Details) beyond the read-only Detail page — blocked by a password-confirmation gate.
- Whether Holidays actually block attendance marking — unverifiable, the marking screen 404s in this build (a site bug, not a permission gate).
- The full Fee Status lifecycle beyond "NOT PAID" (Paid/Overdue values, any reminder/flag action) — no student in the current dataset has an actual generated Challan even where a FeePlan with a balance exists, so the status screen couldn't be reproduced this pass.
- Whether attendance percentage feeds into any exam/promotion eligibility gate — not observable anywhere in the admin UI; may not exist, or may be enforced silently server-side.
- **Why no Final Marks/Annual Result data exists past ~2019** — genuine process change at the school vs. a config/permissions quirk on this login. This is the one item that needs a direct question to whoever runs the reference site rather than more browsing, since it determines whether the Report Card layout can ever be confirmed by observation.
- Exact Report Card fields/layout — blocked entirely by the above; can only be resolved once real marks exist, or via a direct description/screenshot from the site owner.

---

## 12. Notes Toward Your Implementation

Mapping this back to your existing module plan (`dashboard`, `school_setup`, `students`, `teachers`, `attendance`, `exams`, `reportcards`, `timetable`, `fees`, `transport`, `notices`, `messaging`, `documents`, `settings`):

- **`students`** needs a real `Parent` entity + linkage from day one — this reference site's total absence of one is a gap worth deliberately fixing, not copying.
- **`exams`** is the one place I'd recommend *not* mirroring the reference site's structure literally. Four parallel, duplicated implementations (Junior/Middle, Board, Cambridge) is exactly the kind of thing your own `features_guide.md` principle — *"don't re-implement shared modules per role, build once and drive with role-aware controllers"* — argues against. A single `Exam` entity with a `type` field (junior/middle/board/cambridge) and type-specific config (exam-type vocabulary, grouping key) would give you the same functionality without four codepaths.
- **`fees`** should keep the two-tier ClassSection-default + per-student-override pattern — that part of the reference design is genuinely sound — but consider gating exam eligibility on Exam Fee payment status if that's a business requirement for your school, since the reference site apparently doesn't enforce it either.
- **Auth:** hash all credentials; don't build an admin "view plaintext password" feature even though the reference site has one.
- **State-changing actions:** use POST + a real confirmation step for anything like Approve/Reject/Promote/Left — not bare GET links.
- **`timetable` and `transport`:** the reference site has nothing to copy here — both are fully absent. Treat these as clean-slate design work rather than reverse-engineering, and scope them separately from the rest of the build since there's no existing pattern (even a bad one) to react to.
- **`messaging`:** decide deliberately whether you want real two-way Parent↔Teacher threads or are fine mirroring the reference site's one-way broadcast (SMS + Notices) model. The data model implies two-way; the reference product doesn't have it at all — this is a genuine product decision, not just an implementation detail.
- **VicePrincipal scoping:** if you want VP restricted to one Section's data (as your class diagram implies), you'll need to build that enforcement yourself — the reference site defines the role but never scopes it. Decide now whether VP is a real scoped role or just a Teacher-tier privilege label in your build.
- **FeePlan → FeeChallan automation:** decide whether creating a FeePlan should auto-generate its Challans, or stay a manual two-step process like the reference site (which appears to leave plans un-challaned indefinitely in practice — likely not the behavior you want for a live parent-facing fee-status view).
