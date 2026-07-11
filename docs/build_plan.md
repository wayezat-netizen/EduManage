# EduManage — Master Build Plan (Team of 3)

> **Team:** Ayesha (Student + Foundation lead) · Saba (Teacher) · Wayez (Finance)
> **Reference product:** Smartech Solutions "Smart School Automation" v3.0 (ssa.smartecsolution.com)
> **Stack:** Flutter + Riverpod + go_router + Supabase (see [CLAUDE.md](../CLAUDE.md) and
> [implementation_plan.md](implementation_plan.md))

This is the single coordination document. The feature inventory in §3 is the
**complete** list extracted from the prototype — nothing is left blank. Every
screen has an owner (§4), a route (§7), and backing tables (§6).

---

## 0. Website access note

The live site requires per-school login (demo/Demo@123) which automated tools
cannot access. The feature set below is reconstructed from the **prototype HTML**
(`resources/EduManage-prototype_2 (1).html`), which is a direct clone of the same
product. If the live site has screens the prototype misses, add them to §3 and
assign an owner — the structure here absorbs new items without rework.

---

## 1. Reconcile with the foundation already built

The shared foundation from Phase 0 is **done and compiling** (`flutter analyze`
clean, smoke test passing). Nobody rebuilds these — you extend them:

| Concern | File(s) already built | Owner going forward |
|---|---|---|
| App entry / Supabase init | `lib/main.dart`, `lib/app/app.dart` | Ayesha (foundation) |
| Supabase client provider | `lib/app/di/providers.dart` | Ayesha |
| Auth (login + session + role) | `lib/features/auth/**` | Ayesha |
| Theme (3 themes + tokens) | `lib/core/theme/**` | Ayesha |
| App shell (sidebar + topbar) | `lib/app/router/app_shell.dart` | Ayesha |
| Router + role guards | `lib/app/router/app_router.dart` | Ayesha (routes added by all) |
| **Data-driven navigation** | `lib/app/router/nav_config.dart` | Ayesha (each dev adds their items) |
| Generic CRUD base | `lib/core/data/base_*.dart` | shared, do not fork |
| Error handling | `lib/core/error/failure.dart`, `lib/core/network/guard.dart` | shared |
| Design-system widgets | `lib/core/widgets/**` | shared, add to it |
| Constants (roles/tables/status) | `lib/core/constants/app_constants.dart` | shared |
| Migration foundation | `supabase/migrations/0001_init.sql` | Ayesha (backend lead) |

### 1.1 Role model reconciliation (decide once, ACTION for Ayesha)

The foundation currently ships 5 roles (`admin, vice_principal, teacher, parent,
student`). Your roadmap uses **3 working roles + Finance**. Recommended alignment
so shells and RLS stay simple:

| App role (`AppRole`) | Shell base | Owned by | Notes |
|---|---|---|---|
| `admin` | `/admin` | (see §4D) | full access; School Setup, Boards, Reports, Docs, **Fees & Finance** |
| `teacher` | `/teacher` | Saba | |
| `student` | `/student` | Ayesha | parent-view merged into student for now; inherits read-only Fee Status |
| `finance` | `/finance` | Wayez | **DORMANT** — see note below |

> **⚠️ UPDATE (2026-07-11): Finance is an ADMIN MODULE, not a separate login.**
> Wayez decided Finance is accessed under the Admin dashboard ("Fees & Finance"
> section + top-level Transport), not as its own role login. There is no Finance
> welcome tile and no finance demo account. `AppRole.finance` + the `/finance`
> shell/nav are retained **dormant** only for the Postgres `user_role` enum + RLS
> (`0005_finance.sql`); `_pageFor` serves the finance pages to `AppRole.admin`.
> The §4C screen list below is still the authoritative finance feature set — only
> its *access path* changed (Admin, not a `/finance` login).

**Ayesha's first foundation task:** update `AppRole` enum + `AppNav.shellBase` +
`AppNav.forRole` to these four (drop `vice_principal`/`parent` for this scope, or
keep them dormant). This unblocks everyone's route bases.

---

## 2. State management & conventions (locked — no mixing)

- **State:** Riverpod 2, **hand-written providers** (`Provider`, `NotifierProvider`,
  `AsyncNotifierProvider`). No `setState` for business state. Pattern reference:
  `features/auth/presentation/controllers/auth_controller.dart`.
- **Data access:** every entity gets a `*RemoteDataSource extends BaseRemoteDataSource<Dto>`
  + a `*RepositoryImpl extends BaseRepository` (or implements a domain interface).
  Never write raw Supabase calls in a screen.
- **Models:** `freezed` DTOs in `data/dtos/` with `toEntity()`; pure entities in `domain/entities/`.
- **Naming:** tables `snake_case` plural; Dart `PascalCase`/`camelCase`; screens suffixed
  by role to avoid clashes (`StudentDashboardPage`, `TeacherDashboardPage`).
- **After any codegen change:** `dart run build_runner build --delete-conflicting-outputs`.
- **Before every merge:** `flutter analyze` must be clean.

---

## 3. COMPLETE feature inventory (from prototype — nothing missed)

### 3.1 Admin (full surface)
- **Dashboard**, **Notice Board**
- **School Setup:** School Profile · Sections · Classes · Subjects · Terms & Academic Year
- **Students:** All Students · Admission / Registration · Transferred In/Out · Rejected / Expelled / Graduated
- **Teachers:** All Teachers · Add New Teacher · Staff Transfers / Vacated
- **Attendance:** Mark Attendance · Attendance History · Holidays
- **Exams & Results:** Exam Schedule & Results · Enter Marks · GAT / LAPLA Results · Report Card
- **Timetable** · **Library**
- **Examination Boards (4 sub-systems):**
  - **Junior:** Examination · My Performance Duration · Add Point · Point System · Add Extra Classes · Extra Classes · Syllabus · Annual Result
  - **Middle:** Examination · Classes Success Table · Fail Students · Annual Result
  - **Board:** Examination · Add Board Exam · Board Exams · Add Board Group · Board Groups · Add Board Subject · Board Subjects · Student Registry · Student Result Entry · Student Results
  - **Cambridge:** Examination · Start Cambridge Exam · Add Students · Add Subjects · Subjects · Annual Results
- **Fees & Finance:** New Admission · List of New Classes · Class Fee Plan · Student Fee Plan · Challan · Scholarship · List of Scholarship Given · Complete Fee Reports · Yearly Reports
- **Transport**
- **Reports:** Usage Report · Staff Report · Student Report · Examination Report
- **Documents:** Official Documents · Essential Documents · Annual Plans · Book Lists · Letters And Notices · Subject Distribution · User Manual
- **Settings**

### 3.2 Teacher
- My Dashboard · Mark Attendance · Enter Marks · Assignments · Homework · My Timetable · My Students · Notices

### 3.3 Student (parent-view merged)
- My Dashboard · Notices · Marks & Grades · Report Card · Homework · My Attendance · Timetable · Fee Status (view) · Contact Teacher

---

## 4. Ownership matrix + per-developer backlog

DoD = Definition of Done. Every screen: (a) UI from the shared widget kit,
(b) Riverpod controller, (c) repository call (mock first, real Supabase in Phase 2),
(d) loading + empty + error states, (e) route registered in `nav_config`.

### 4A. 🟦 Ayesha — Student Module (+ Foundation lead)

| Screen | Route | Tables (read) | Repository |
|---|---|---|---|
| Student Dashboard | `/student/dashboard` | students, attendance, results | StudentRepository |
| Notices | `/student/notices` | notices | NoticeRepository (shared) |
| Marks & Grades | `/student/marks` | results, exams, subjects | ResultRepository |
| Report Card | `/student/reportcard` | report_cards (pdf_url) | ReportCardRepository |
| Homework | `/student/homework` | homework/assignments | HomeworkRepository (shared w/ Saba) |
| My Attendance | `/student/attendance` | attendance | AttendanceRepository (shared w/ Saba) |
| Timetable | `/student/timetable` | timetable_slots | TimetableRepository (shared) |
| Fee Status (view) | `/student/fees` | fee_challans | FeeRepository (read-only; Wayez owns writes) |
| Contact Teacher | `/student/contact` | messages | MessageRepository (shared w/ Saba) |

- **Foundation tasks (do first, Phase 0.5):** role reconciliation (§1.1); write RLS
  policies for student self-access (student sees only own rows); build shared
  `NoticeRepository`, `AttendanceRepository`, `TimetableRepository`, `MessageRepository`
  interfaces so Saba/Wayez reuse them.
- **DoD student-specific:** all screens read-only for student; RLS proven (student
  cannot query another student).

### 4B. 🟩 Saba — Teacher Module

| Screen | Route | Tables | Repository |
|---|---|---|---|
| Teacher Dashboard | `/teacher/dashboard` | attendance, subjects, class_sections | TeacherRepository |
| Mark Attendance | `/teacher/attendance` | attendance (write), students | AttendanceRepository (write) |
| Enter Marks | `/teacher/marks` | results (write), exams, subjects | ResultRepository (write) |
| Assignments | `/teacher/assignments` | assignments (CRUD) | AssignmentRepository |
| Homework | `/teacher/homework` | homework (CRUD) | HomeworkRepository (shared) |
| My Timetable | `/teacher/timetable` | timetable_slots | TimetableRepository (shared) |
| My Students | `/teacher/students` | students (scoped to taught classes) | StudentRepository (read) |
| Notices | `/teacher/notices` | notices | NoticeRepository (shared) |

- **Key flows:** Mark Attendance = Present/Absent/Leave buttons per student, bulk save,
  optimistic UI. Enter Marks = grid per subject/exam, validation on marks range.
- **Integration contract with Ayesha:** Teacher marks attendance → Student `/student/attendance`
  must reflect it (same `attendance` table + RLS). Test this in Phase 3.
- **DoD:** teacher can only write for their assigned classes (RLS enforced, not just UI).

### 4C. 🟨 Wayez — Finance Module

> **STATUS (2026-07-12): built end-to-end on mock data and wired under the ADMIN
> shell** (see §1.1 update — finance is an admin module, not a `/finance` login).
> Every screen below is implemented and reachable via Admin → "Fees & Finance"
> (Transport via the top-level admin Transport leaf). The routes render at
> `/admin/<path>` (e.g. `/admin/class-fee-plan`); the `/finance/*` column below is
> the original plan and is now the dormant-shell path. Mock students/classes are
> the shared roster (`cls-6a/7b/8a`, `std-01..10`) so Students/Attendance/Finance
> agree. Remaining for Phase 2: real Supabase datasources/DTOs + RLS, challan
> PDF/print, Edge-Function challan generation.

| Screen | Route | Tables | Repository |
|---|---|---|---|
| Finance Dashboard (KPIs) | `/finance/dashboard` | fee_challans, fee_plans, scholarships | FeeReportRepository |
| New Admission (fee) | `/finance/new-admission` | students, fee_plans | AdmissionFeeRepository |
| List of New Classes | `/finance/new-classes` | class_sections | (read) |
| Class Fee Plan | `/finance/class-fee-plan` | fee_plans (CRUD, class-scoped) | FeePlanRepository |
| Student Fee Plan | `/finance/student-fee-plan` | fee_plans (student-scoped), scholarships | FeePlanRepository |
| Challan | `/finance/challans` | fee_challans (generate/CRUD) | ChallanRepository |
| Scholarship | `/finance/scholarships` | scholarships (CRUD) | ScholarshipRepository |
| List of Scholarship Given | `/finance/scholarships-given` | scholarships | ScholarshipRepository |
| Complete Fee Reports | `/finance/reports/complete` | fee_challans (aggregate) | FeeReportRepository |
| Yearly Reports | `/finance/reports/yearly` | fee_challans, academic_years | FeeReportRepository |
| Transport (bundled) | `/finance/transport` | transport_routes, students | TransportRepository |

- **KPIs:** Expected · Collected · Pending · Defaulters (from `fee_challans` by status).
- **Challan generation** should eventually be an Edge Function (`generate-challans`,
  idempotent) — for the student project, a client-side bulk insert is acceptable in
  Phase 1, migrate to Edge Function in Phase 4 if time allows.
- **Integration contract with Ayesha:** Wayez writes `fee_challans` → Student
  `/student/fees` shows read-only status. Same table, RLS: student reads only own.

### 4D. ⬜ Admin + Examination Boards — DECISION NEEDED

The original assignment covers only Student/Teacher/Finance. The **Admin surface**
(School Setup, Students-admin, Teachers-admin, Attendance-admin, Exams core,
**Examination Boards**, Timetable-admin, Library, Reports, Documents, Settings) has
**no owner yet**. Since you flagged examination as important, here is a **recommended**
split to bring to your supervisor (nothing built until confirmed):

| Admin area | Recommended owner | Rationale |
|---|---|---|
| School Setup + Terms + Settings | Ayesha | foundation-adjacent, she owns core |
| Students-admin (admission workflow, transfers, exits) | Ayesha | shares Student tables |
| Teachers-admin (add teacher, staff transfers) | Saba | shares Teacher tables |
| Attendance-admin + Holidays + Timetable-admin | Saba | shares Attendance/Timetable |
| Exams core (schedule, GAT/LAPLA, Report Card gen) | Saba | shares marks/results |
| **Examination Boards — Junior + Middle** | Saba | academic continuation of marks |
| **Examination Boards — Board + Cambridge** | Wayez | after Finance; registry/results heavy |
| Reports (usage/staff/student/exam) | Wayez | reporting overlaps finance reports |
| Documents + Library + Notice-admin | Ayesha | file/Storage + notices already shared |

> Examination Boards share a **common exam core** (strategy pattern): one
> `exams`/`results` engine, four rule-sets (Junior points/extra-classes, Middle
> success/fail tables, Board groups/subjects/registry, Cambridge subjects/results).
> Build the core once (Saba), then each board is config + a few screens.

**➡️ Confirm this split with your supervisor before Phase 1 starts.**

---

## 5. Supabase schema — migration sequence (ONE project, shared)

Add tables in numbered migrations. Each business table: `school_id` FK, timestamps,
`deleted_at`, RLS enabled, tenant + role policy (pattern in `0001_init.sql`).

| Migration | Tables | Owner |
|---|---|---|
| `0001_init.sql` ✅ | schools, profiles, user_role, RLS helpers | Ayesha (done) |
| `0002_academic_structure.sql` | sections, class_sections, subjects, students, enrollments, academic_years, terms | Ayesha |
| `0003_attendance_timetable.sql` | attendance, holidays, timetable_slots | Saba |
| `0004_exams_results.sql` | exams, results, report_cards, assignments, homework | Saba |
| `0005_finance.sql` | fee_plans, fee_challans, scholarships, payments | Wayez |
| `0006_boards.sql` | board_groups, board_subjects, board_results, cambridge_* , junior/middle points | Saba/Wayez (§4D) |
| `0007_facilities_docs.sql` | transport_routes, library_books, library_issues, documents, notices, messages, audit_log | shared |

**FK contracts (agree now, never change silently):**
`attendance.student_id → students.id` · `results.student_id → students.id` ·
`results.exam_id → exams.id` · `fee_challans.student_id → students.id` ·
`fee_challans.fee_plan_id → fee_plans.id` · `students.class_id → class_sections.id`.

**RLS owner:** Ayesha writes all policies (one security surface). Rule of thumb:
student=own rows, teacher=assigned classes, finance/admin=whole school.

---

## 6. Route registry (single source of truth — prevents conflicts)

All routes live under a role shell in `nav_config.dart`. Each dev adds only their
own `NavItem`s. **Do not invent routes outside your base.**

- `/login` — Ayesha (done)
- `/student/*` — Ayesha (§4A)
- `/teacher/*` — Saba (§4B)
- `/finance/*` — Wayez (§4C)
- `/admin/*` — per §4D once assigned

When you add a route: (1) add `NavItem` to the correct role list in `nav_config.dart`,
(2) map it in `_pageFor` in `app_router.dart`, (3) commit that change in a small PR
so others rebase quickly. Unbuilt routes already render `FeaturePlaceholder` — the
app is never blank.

---

## 7. Git workflow (from roadmap — enforced)

```
main     → always stable/working
develop  → everyone merges here
feature/student  (Ayesha)   feature/teacher (Saba)   feature/finance (Wayez)
```
- Never push to `main`. PR into `develop`, one peer review, then merge.
- Pull `develop` every 1–2 days to avoid merge hell.
- `.gitignore` already covers `build/`, `.dart_tool/`. Do **not** commit generated
  `*.g.dart` / `*.freezed.dart`? → For a student project, **DO commit them** so
  teammates don't need to run build_runner on every pull. Agree on this once.
- `flutter analyze` clean before every PR.

---

## 8. Timeline (mapped to your roadmap)

| Phase | Duration | Deliverable | Who |
|---|---|---|---|
| **0 — Foundation** ✅ mostly done | 1–2 days | Auth, theme, router, shell, base repo, `0001` migration | Ayesha |
| **0.5 — Role/route reconcile** | 0.5 day | 4-role model, shells, shared repos, `0002` schema | Ayesha |
| **1 — Parallel UI (mock data)** | 1.5–2 wks | Each module's screens on mock data | all |
| **2 — Supabase connect** | 3–4 days | Replace mocks with real queries + RLS | all |
| **3 — Integration** | 2–3 days | Merge to `develop`; cross-module tests (attendance→student, challan→student) | all |
| **4 — Testing & polish** | 3–4 days | Bugs, loading/empty/error states, exam boards | all |
| **5 — Submission** | 1–2 days | Build APK/web, demo, README per module | all |

---

## 9. Definition of Done (every screen) + weekly sync

**Screen DoD:** built from shared widgets · Riverpod controller · repository (no raw
Supabase in UI) · loading + empty + error states · RLS enforced (not just hidden in
UI) · route in `nav_config` · analyze clean · peer-reviewed.

**Weekly sync checklist:**
- [ ] Any shared model field added/removed? Announce it.
- [ ] Any table/migration added? Numbered file committed?
- [ ] Route names conflict-free?
- [ ] `flutter analyze` clean on each branch?
- [ ] Pulled each other's branch and run locally before final merge?

---

## 10. Immediate next actions (this week)

**Ayesha:** (1) role/route reconciliation §1.1, (2) `0002_academic_structure.sql`,
(3) shared repo interfaces (Notice/Attendance/Timetable/Message), (4) Student
Dashboard on mock data as the pattern for the others to copy.

**Saba:** (1) branch `feature/teacher`, (2) Teacher Dashboard + Mark Attendance on
mock data, (3) draft `0003`/`0004` table columns for Ayesha to review.

**Wayez:** (1) branch `feature/finance`, (2) Finance Dashboard KPIs + Challan screen
on mock data, (3) draft `0005_finance.sql` columns.

**All three:** confirm the §4D Admin/Examination ownership with your supervisor.
```
