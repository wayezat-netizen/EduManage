# Implementation Plan — Audit → Codebase

This document turns the admin-portal audit (`docs/edumanage_feature_spec.pdf`) into actual build work inside the existing feature-sliced Flutter/Supabase architecture. It exists alongside `features_guide.md` and the class diagram — Claude Code should read all three before writing anything.

---

## 0. How to use this document

1. Claude Code reads, in this order: `docs/edumanage_feature_spec.pdf` (the audit — what the reference site does), `features_guide.md` (your architecture rules), the class diagram (your target data model), then this file (the decisions + build order).
2. Work **one phase at a time**, not the whole plan in one pass. After each phase, produce a short summary (files touched, entities added, any deviation from the plan) before moving to the next — this keeps the work reviewable and matches how you've been auditing in stages already.
3. Where §2 below marks something as a **decision**, that decision is already made — build it that way, don't re-litigate it mid-implementation. Where something is marked **flag and ask**, stop and confirm with the user before proceeding on that specific point.

---

## 1. Non-negotiables (carried directly from the audit's security/structure findings)

- **Hash all credentials** (bcrypt/argon2 via Supabase Auth). Never store or display plaintext passwords, even for admin convenience — the reference site does this and it's a real vulnerability, not a feature to copy.
- **No bare state-changing GET-equivalent actions.** Anything that approves, rejects, promotes, deletes, or removes a record needs an explicit confirmation step server-side, not just a client-side `confirm()` dialog.
- **Follow the existing feature-slice dependency rule strictly**: `presentation → domain ← data`, `domain/` never imports Flutter or Supabase. Use `auth/` as the template for every new feature (entity → DTO+mapper → datasource → repository interface+impl wrapped in `guard()` → Riverpod controller → page).
- **Don't re-implement shared modules per role.** Notices, Timetable, Attendance-view, Report Card: build once, drive with role-aware controllers — this is already your stated rule, and the audit confirms the reference site violates it badly (see Exam, below).

---

## 2. Architecture decisions locked in from the audit

The audit repeatedly found places where the reference site's behavior is a **choice to react to**, not a spec to copy. These are now decided:

| Area | Reference site does | Decision for this build | Why |
|---|---|---|---|
| **Exam** | 4 separate implementations (Junior/Middle, Board, Cambridge) — different fields, different exam-type vocab, no shared table | **One `Exam` entity** with a `curriculum_type` enum (junior, middle, board, cambridge) and a `type_config` (jsonb or child table) holding curriculum-specific exam-type vocab and grouping key | Matches your own "build once, role/type-parameterize" principle; avoids 4 codepaths for one concept |
| **Parent** | No entity, no account, no portal — embedded fields on Student only | **Real `Parent` entity** with its own account, linked via `Student.parent_id` (as your class diagram already models) | This is a genuine site gap, not a pattern worth copying |
| **VicePrincipal** | Privilege label only, no Section-scoping enforced anywhere | **Enforce scoping**: VP role's queries/RLS scoped to their assigned `section_id` | Matches your class diagram's 1–1 "headed by" relationship; the reference site's failure to enforce this is a bug, not a design choice |
| **FeePlan → FeeChallan** | Fully decoupled — a FeePlan can exist with computed balances while zero Challans exist | **Auto-generate Challans on FeePlan save** (one per installment) | A parent-facing fee-status view showing a balance with nothing actually payable is a bad UX to inherit |
| **Late fee / fine** | Confirmed absent entirely | **Add a configurable late-fee field** on FeePlan (flat or %, applied past due date) | Real-world requirement the reference site simply never had; cheap to add now vs. retrofit later |
| **Messaging** | One-way broadcast only (SMS + Notices), no Parent↔Teacher thread | **Build real two-way threads** for Parent↔Teacher (per your `messaging` module in features_guide.md) | Your architecture already scopes this as its own module; the data model implies two-way |
| **Cambridge/curriculum-track enrollment** | Student × Subject many-to-many, scoped to Class Type + Academic Year | Model as a proper `enrollment` junction row (Student, Subject, ClassSection/CurriculumTrack, AcademicYear) rather than a flag | More accurate than a boolean; matches what was actually confirmed on-site |
| **Attendance statuses** | Present / Absent / Late / Leave (4 states) | Use these 4 as the enum — don't default to a binary present/absent | Confirmed field-by-field on the reference site |
| **Staff role types** | Far more granular than Admin/VP/Teacher — Admin Officer, Hostel Warden, School Software Administrator, Principal, Coordinator, HOD, Librarian, Cook, etc. | Keep `Staff` as the base entity with a `post` field (extensible string/enum, not hardcoded to 4 types), and a separate `privilege` field for admin-level access — mirrors the reference site's actual (better) pattern here | This part of the reference design is genuinely sound — staff records and login privileges are separable |
| **Report Card layout** | Unconfirmed — no data existed to render one | **Flag and ask**: confirm with your sir directly what fields a completed report card should show, since the audit couldn't observe one | Not resolvable by more code archaeology |
| **Peripheral features** (Admission Target, Remark templates, Points/merit system, Extra Classes, reading-program tracking, Achievements log) | All exist and were documented | **Backlog, not MVP** — see Phase 8 | None of these block core Teachers/Students/Exams/Finance functionality |

---

## 3. Data model additions (beyond the original class diagram)

Add these entities/fields when building the relevant phase — don't add them all upfront.
_(✅ = added to schema/code already; the rest are pending their phase.)_

- `Parent` (new entity: id, full_name, email, phone, address, login credentials) — ⬜ Phase 2
- ✅ `Staff.post` (string/enum, extensible — not limited to Teacher/Admin/VP) — **added** in `0006_staff.sql` + `Staff` entity, alongside a separate `privilege` field
- `ClassSection.capacity`, `ClassSection.days_of_week`, `ClassSection.teacher_id` (class teacher), `ClassSection.locked` (bool) — ⬜ (only `class_teacher_id` exists so far, from `0002`)
- ✅ `Subject` — confirm no direct teacher FK; linkage happens via a `teacher_subject_assignment` junction (teacher_id, subject_id, class_id, curriculum_track) — **junction added** in `0006_staff.sql` as `teacher_subject_assignments`
- `Exam.curriculum_type`, `Exam.type_config` — ⬜ Phase 3
- `FeePlan.increase_pct` (class-level only), `FeePlan.late_fee` (new), `FeeChallan.status` enum (not_paid, paid, overdue — reference only ever showed "not_paid" populated, define the rest from first principles)
- `Scholarship.type` enum (sibling, need_based, staff, hafiz_quran, merit_based, sport_based, other), `Scholarship.scope` enum (tuition_only, admission_only, both — exam fee intentionally excluded per audit), `Scholarship.discount_type` (percent | flat)
- `Attendance.status` enum (present, absent, late, leave)
- `Student.freezed` (bool, distinct from active/expelled/graduated), `Student.expulsion_reason` (free text)

---

## 4. Phased build order

> **Progress legend:** ✅ done · 🟡 partial (see note) · ⬜ not started.
> _Last updated: 2026-07-09 — completed through Phase 1. See per-phase notes below._

**Phase 0 — Foundation** — 🟡 **PARTIAL** (schema done; admin `school_setup` UI pending)
Academic Year, Term (with the "start term" gate concept — a term shouldn't unlock downstream exam records until explicitly activated), Section, ClassSection, Subject.
- ✅ **Schema done** in migration `0002_academic_structure.sql` (academic_years, terms, sections, class_sections, subjects, students, enrollments) + RLS.
- ✅ Auth slice (`auth/`), Welcome/Login screens, role router + shells.
- ⬜ **Still needed:** the admin `school_setup/` **UI** (School Profile, Sections, Classes, Subjects screens) — these nav items currently render `FeaturePlaceholder`. Term-activation gate is schema-only, no UI yet.

**Phase 1 — Teachers/Staff** (`features/teachers/`) — ✅ **DONE**
Staff entity with extensible `post`, Add/Edit flows, Transfer, Staff status (active/left), teacher-subject-class assignment junction, Administrator/Privilege assignment layered on top of Staff.
- ✅ Migration `0006_staff.sql` — `staff` (extensible `post` + separate `privilege`) + `teacher_subject_assignments` junction (with `curriculum_type`) + RLS (tenant read for staff roles, admin-only writes, staff-read-self).
- ✅ Full slice `features/teachers/`: `Staff`/`TeacherAssignment` entities, `StaffRepository` (interface + Supabase impl + Phase-1 in-memory mock), `StaffListController`, `StaffListPage` (list + add/edit dialog + confirmed transfer/mark-left).
- ✅ Editable qualification/experience kept in **both** Add and Edit (did NOT copy the reference site's Add/Edit asymmetry).
- ✅ State-changing actions gated by the new shared `core/widgets/ConfirmDialog` + admin-only RLS. No plaintext credentials — staff **login-account provisioning is deferred to an Edge Function** (see migration note); `staff.profile_id` stays null until then.
- ✅ Wired admin `teachers` route → `StaffListPage`. Tests: `test/unit/teachers/in_memory_staff_repository_test.dart`.
- ⬜ **Deferred within this phase:** the assignment-management UI (repository + mock support the junction, but there's no screen yet to add/remove a teacher's subject-class assignments); the Edge Function that provisions a staff login account; pgTAP RLS tests for `0006`.

**Phase 2 — Students** (`features/students/`) — ⬜ **NOT STARTED** (next up)
Student entity, real `Parent` entity + linkage, two-stage Registration→Admission approval flow with proper POST+confirm (not GET links), status states (rejected/expelled/graduated/freezed/transferred), per-student FeePlan hook (ties into Phase 4).
- Note: existing `features/student/` is only the student's **self-view dashboard** (read-only) — the admin-facing student management + Parent entity are still to be built here.

**Phase 3 — Examination** (`features/exams/`) — ⬜ **NOT STARTED**
Unified `Exam` entity per §2, Term-activation gate, bulk marks entry per class/subject, Promotion as an explicit bulk per-class action (not automatic), Report Card generation — build the pipeline even without a confirmed layout (flag and ask per §2 before finalizing the template).
- Note: `0004_exams_results.sql` schema may exist — verify before building the slice.

**Phase 4 — Finance/Fees** (`features/fees/`) — 🟡 **PARTIAL**
Two-tier FeePlan (class default + student override) with auto-Challan generation and late-fee field, Scholarship two-step award→approve workflow, Finance reports (collection summary, per-class breakdown).
- 🟡 Existing `features/finance/` has a Challan list (mark-paid + bulk-generate) and a finance dashboard, on in-memory mocks + `0005_finance.sql`. FeePlan two-tier model, auto-Challan-on-save, late-fee field, and the Scholarship award→approve workflow are **not** built yet.

**Phase 5 — Attendance** (`features/attendance/`) — 🟡 **PARTIAL**
4-state marking (bulk per class), history/reports, holiday calendar (with actual enforcement against marking — this was broken/unverifiable on the reference site, so decide your own behavior rather than copying an absence).
- 🟡 Teacher "Mark Attendance" page exists on the in-memory mock. Note: `0003` schema + `AttendanceStatus` constant currently model only **3** states (present/absent/leave) — must add **`late`** to reach the 4-state enum this phase requires. History/reports + holiday enforcement not built.

**Phase 6 — Communication** (`features/messaging/`, `features/notices/`) — 🟡 **PARTIAL**
Real two-way Parent↔Teacher threads, plus one-way Notices (broadcast) as a separate, simpler feature.
- 🟡 `features/notices/` (one-way broadcast) exists on the in-memory mock. `features/messaging/` (two-way Parent↔Teacher threads) not built.

**Phase 7 — Net-new, no reference pattern** (`features/timetable/`, `features/transport/`) — 🟡 **PARTIAL**
Design from scratch — these don't exist on the reference site at all, so there's nothing to reverse-engineer. Scope these independently once Phases 1–6 are stable.
- 🟡 `features/timetable/` (read-only view) exists on the in-memory mock. `features/transport/` not built.

**Phase 8 — Backlog** (only after core is solid) — ⬜ **NOT STARTED**
Admission Target (seat planning), Remark templates, merit/behavior Points system, Extra Classes (tutoring log), reading-program tracking, Achievements log. None of these block core functionality — treat as nice-to-have.

---

## 5. Prompt to give Claude Code

```
Read, in order: docs/edumanage_feature_spec.pdf, features_guide.md, and the
class diagram already in this repo. Then read this implementation plan
(docs/edumanage_implementation_plan.md) — it contains decisions already
made about places where the audited reference site's behavior shouldn't be
copied directly (see its "Architecture decisions locked in" table). Build
according to those decisions, not the raw reference-site behavior, whenever
the two conflict.

Work one phase at a time, in the order listed in the plan's "Phased build
order" section. Before starting each phase:
- Confirm which parts already exist in the repo vs. need to be built
- Follow the auth/ feature slice as the structural template exactly
  (entity → DTO+mapper → datasource → repository → controller → page)
- Domain layer must never import Flutter or Supabase — data layer is the
  only place that imports the Supabase SDK

After finishing each phase, give me:
1. A list of files created/modified
2. Any point where you had to make a judgment call not explicitly covered
   by the plan
3. Confirmation the dependency rule held (no domain-layer Flutter/Supabase
   imports)

Do not start Phase 2 until Phase 1 is confirmed complete, and so on. If
something in the audit or plan is ambiguous for the specific screen you're
building, stop and ask rather than guessing — especially anything
security-related (auth, RLS policies, who can approve/reject/promote).

Start with Phase 0/1 now: confirm what exists, then build out the Teachers
feature per the plan.
```

---

## 6. A note on model choice for this part

Implementation across multiple phases, each touching domain/data/presentation layers with real architectural decisions (RLS policies, the Exam unification, auth hashing) is a sustained reasoning task, not a quick lookup — Sonnet 5 is the right default in Claude Code for this. If a specific phase gets architecturally gnarly (the Exam unification in Phase 3 is the most likely candidate, since it's collapsing 4 real systems into 1), that's worth escalating just that phase to Opus 4.8 rather than running the whole build on it — same logic as the Chrome extension earlier: match the model to how hard the specific step actually is, not the project as a whole.
