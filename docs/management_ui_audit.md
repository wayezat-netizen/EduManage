# Management modules — responsiveness / UI / smoothness audit

> **STATUS: IMPLEMENTED (2026-08-01).** All five batches below shipped in the same
> session that produced this audit, followed by a hardening pass (§5).
>
> **Verification:** `flutter analyze` **completely clean**; `flutter test`
> **`+372, All tests passed`** — up from a pre-work baseline of `+257 -80`.
> Includes **+28 new tests** in `test/widget/management_responsive_test.dart`
> (every Management page rendered at 420px and 1400px, asserting no overflow)
> and **+5** end-to-end finance workflow tests. §6 covers the production
> readiness pass that took the suite from 52 failures to zero and lists the
> **six real application bugs** it uncovered.
>
> **Two findings in the original audit were wrong** and are corrected in place
> below — see **A4**. Both came from grepping for a *class* name when the file's
> real entry point was a top-level function, and from grepping `lib/` only when a
> `test/` file also referenced the page.

**Date:** 2026-08-01 · **Scope:** the four sidebar sections under `MANAGEMENT` —
School Setup, Staff, Administrator, Students.
**Files reviewed:** `lib/features/school_setup/presentation/**`,
`lib/features/teachers/presentation/**` (Staff + Administrator),
`lib/features/students/presentation/**`, plus the shared primitives they build on
(`PageScaffold`, `AppDataTable`, `AppToolbar`, `AppFormPage/AppFormView`, `AppCard`).

**Method:** static read of every page + the primitives, cross-checked against the
house pattern already established by `staff_list_page.dart`. **Not runtime-verified** —
the dashboard/widget test suite currently fails on the pre-existing Hive error, so no
page could be rendered at 360 / 768 / 1280 to confirm overflow. Every "narrow screen"
finding below is a layout-math judgement, and item **B4** proposes the test harness that
would turn these into verified facts.

---

## 1. Verdict per module

| Module | Pattern compliance | Narrow-screen | Smoothness | Overall |
|---|---|---|---|---|
| **Staff** (`staff_list_page`, `staff_form_page`, `staff_detail_page`) | ✅ reference implementation | ⚠️ 8-column table | ➖ static | **Good** |
| **School Setup** (classes / sections / terms / academic years / directory) | ✅ consistent | ⚠️ table + duplicated toolbar code | ➖ static | **Good** |
| **Administrator** (`staff_extra_pages`) | ⚠️ hand-rolled row layout | ⚠️ cramped card rows | ➖ static | **Fair** |
| **Students** (12 pages) | ❌ diverges from the house pattern | ❌ several real gaps | ➖ static | **Weakest — start here** |

The system-level story: **the primitives are good and the pages that use them are good.**
Almost every finding is either (a) a page that bypassed a primitive, or (b) a gap that
belongs *inside* a primitive and therefore fixes ~20 screens at once. That is the cheapest
possible shape for this work — prefer editing the primitive over editing pages.

---

## 2. Findings

Severity: **P1** = looks broken / unusable at some width or is dead-or-wrong code ·
**P2** = inconsistency a user can see · **P3** = polish.

### P1 — fix first

**A1 · `class_roster_page.dart` is outside the design system entirely.**
`lib/features/students/presentation/pages/class_roster_page.dart:23-49`
Raw `Scaffold` + `AppBar` (no `PageScaffold`, no breadcrumbs, no max-width, no gutters),
raw `Center(Text('Error: $e'))` for the error state (`:27`), and `ListView.separated` of
custom tiles instead of `AppDataTable`. It is live — reached from the Teacher module
(`teacher_classes_page.dart:83`), so this is what a teacher sees when they open a class.
*Fix:* rebuild the body on `PageScaffold` + `AsyncView` + `AppDataTable`; keep the pushed
route (it is a full-screen route by design).

**A2 · Roman-Urdu strings shipped in that same file.**
`class_roster_page.dart:31, 60, 68, 70, 80-81, 91-92, 174, 231`
`'Is class mein koi student nahi hai.'`, `'Expel / Left Confirm Karein'`,
`'Status update ho gaya.'` … The rest of the app is English throughout.
*Fix:* translate all nine strings; route the snackbars through `AppSnackbar` (`:172-181`
uses raw `ScaffoldMessenger` + `Text('Failed: $e')`).

**A3 · Silent dead action + leaked controllers in the same file.**
`class_roster_page.dart:59-61` — the Edit row action is `// TODO` with an empty body, so
the button does nothing with no feedback. `:112-115` — two `TextEditingController`s are
created per dialog invocation and never disposed.
*Fix:* wire Edit to `StudentFormDialog`/`AppFormPage` or remove the action; dispose the
controllers in a `.whenComplete`, or lift the dialog into a `StatefulWidget`.

**A4 · Dead duplicate page.** ✅ *Done — with a correction.*
`students_page.dart` (341 LOC) was genuinely dead in `lib/` (only private classes plus an
unrouted `StudentsPage`) and has been **deleted**. It was, however, still rendered by
`test/widget/exams_students_responsive_test.dart`, which now points at
`StudentsOverviewPage` — the page users actually reach.

~~`widgets/student_detail_dialog.dart` has zero references~~ — **this was wrong.** The
file's entry point is a top-level `showStudentDetail()` function, not a class matching the
filename, and three pages call it (`students_overview_page:418`,
`graduated_students_page:133`, `transferred_pages:149`). It also owns the "Get Admission
Slip Here" printable slip. It **stays**. Lesson: grep for the file's exported symbols, not
for a class named after the file.

**A5 · `students_overview_page.dart` ignores the house pattern in four places.**
- `:150-165` a bespoke `TextFormField` search inside an `AppCard` instead of
  `AppToolbar` + `AppSearchField` — different height, different focus ring, no shared
  clear button, and `initialValue` + `setState` per keystroke rather than a controller.
- `:131-171` that header `Row` is `TextButton('Back to Sections') + divider + Expanded(search)`.
  Under ~420px the fixed-width button starves the search field to a few dozen pixels.
  *Fix:* `Wrap`, or drop the button to its own line below 600px.
- `:363-373` table cells are raw `Text(...)`, while every other management table uses
  `NameCell` / `ValueCell` / `StatusBadge` / `DateCell`. Students is the only table in the
  app with unstyled cells.
- `:88-89` duplicated `@override` annotation on `build`.

**A6 · No narrow-screen story for tables (affects every list page in all four modules).**
`lib/core/widgets/app_data_table.dart:177-217` — below the table's intrinsic width the only
escape hatch is horizontal scroll. Staff (8 columns), Classes (9), Students (6+) are
therefore unusable on a phone: the user sees column 1 and must drag sideways with no
indication that more exists.
*Fix (one place, all pages):* add a `compactBuilder`/column-priority option to
`AppDataTable` — under ~700px render each row as a stacked card (primary column as title,
2-3 secondary columns as label/value lines, actions row at the bottom). Ship it behind an
opt-in first (Staff + Students), then roll out.

**A7 · Students' section grid traps the scroll wheel.**
`students_overview_page.dart:250-345` — `GridView` with a fixed `mainAxisExtent: 360`, each
card containing its own scrollable `ListView` of classes. On desktop the wheel over a card
scrolls the inner list instead of the page; on a phone it is a nested-scroll drag conflict.
The fixed 360 height also clips groups with more classes than fit.
*Fix:* let the card size to its content (`Column` of rows, no inner `ListView`) and let the
page scroll; keep `SliverGridDelegateWithMaxCrossAxisExtent` for the responsive columns.

### P2 — visible inconsistency

**B1 · No horizontal-scroll affordance on tables.**
`app_data_table.dart:177-181` — the `SingleChildScrollView` has no `Scrollbar`, no edge
fade, no shadow. Hidden columns are undiscoverable even on desktop.
*Fix:* wrap in a `Scrollbar(thumbVisibility: true)` on desktop widths, and/or a right-edge
gradient that fades out when scrolled to the end.

**B2 · Search is undebounced and re-sorts on every keystroke.**
`app_toolbar.dart:68-70` ("Debounce-free live search") feeds page-level `setState`
(`classes_page.dart:91`, `staff_list_page.dart:168`, `students_overview_page.dart:163`).
Each character rebuilds the page, rebuilds a new filtered list, which fails
`AppDataTable`'s `identical(oldWidget.rows, …)` check (`app_data_table.dart:108`) and
invalidates the sort cache — a full re-sort per keystroke. Fine at 50 rows, visibly janky
at a few hundred (Students searches the whole roster globally).
*Fix:* 180-220ms debounce inside `AppSearchField` — one edit, every page benefits, no page
API changes.

**B3 · The same toolbar layout is written three times.**
`classes_page.dart:127-167`, `sections_page.dart:108-140`, `terms_page.dart:95-125` are
near-identical `LayoutBuilder` blocks (`isWide = maxWidth >= 640`, `SizedBox(width: 320)`
search + `SizedBox(width: 170)` dropdowns, stacked below).
*Fix:* fold into `AppToolbar` as a `TooolbarLayout.leftAligned` (or `compact: true`) option
and delete the three copies. Modify the existing primitive — do not add a new widget.

**B4 · Loading state jumps the layout; no skeletons.**
`page_scaffold.dart:337-341` — `AsyncView.loading` is a centred spinner with 64px of top
padding, so every list page shows a spinner in the wrong place and then snaps to a full
table. `widgets.dart:4` already carries `TODO(team): add LoadingShimmer`.
*Fix:* build `LoadingShimmer` and give `AsyncView` a `skeleton` parameter; default it to a
table-shaped skeleton (header band + 6 grey rows) so the page keeps its shape.

**B5 · Administrator groups use a hand-rolled table row.**
`staff_extra_pages.dart:404-428` — `Expanded(NameCell) + Expanded(ValueCell) +
SizedBox(width: 120, DateCell) + RowActions` in a bare `Row`. Below ~700px of card width
the name and username columns crush together; there is no wrap and no horizontal escape.
The file comment explains the deliberate choice not to nest an `AppDataTable` in a card —
that reasoning stands, but the row still needs a narrow branch.
*Fix:* `LayoutBuilder` — below 640px drop the date column and stack username under the name.

**B6 · Two pushed pages skip `PageScaffold`.**
`student_detail_page.dart:20-21` and `class_roster_page.dart:23-24` use a bare
`AppBar(title:)`, so a pushed detail screen has no breadcrumb trail, no icon, no max-width,
and different gutters from every in-shell page. Compare `staff_detail_page.dart:88-137`,
which pushes a route *and* renders `PageScaffold` inside it — that is the pattern to copy.

### P3 — smoothness / polish

**C1 · Lists and tables have no entry animation.** Data lands and rows appear instantly.
The app already owns the vocabulary — `admission_flow_page.dart:447-462` cross-fades and
glides its steps, and the dashboard donut now draws itself in.
*Fix:* one shared `AppFadeIn` (fade + 8px rise, ~260ms, `Curves.easeOutCubic`) applied by
`AsyncView` when data first arrives, and by `StatCardGrid` with a per-card 40ms stagger.
Do it in the primitives so no page changes.

**C2 · Filter/empty transitions snap.** `AppDataTable` swaps its body between empty state
and rows with no transition (`app_data_table.dart:161-217`); a filter that empties the
table flashes. *Fix:* wrap the body in a 200ms `AnimatedSwitcher`.

**C3 · Summary/stat numbers don't count up** anywhere in Management, while the dashboard's
Fee Status donut now does — the two surfaces feel like different products.
*Fix:* reuse the same `TweenAnimationBuilder` count-up inside `StatCard`.

**C4 · Two different route feels.** In-shell navigation cross-fades
(`app_router.dart:162-167`, `app_shell.dart:245`), but pushed form/detail pages use a plain
`MaterialPageRoute` (`app_form_builder.dart:601`, `students_overview_page.dart:116-119`,
`staff_detail_page`), which resolves to `FadeUpwardsPageTransitionsBuilder`
(`app_themes.dart:251-257`). *Fix:* one `appPageRoute()` helper used by every push.

**C5 · Reduce-motion:** `AppCard` honours it (`app_card.dart:32-34`); the new donut honours
it. Any animation added under C1-C3 must too — gate on
`MediaQuery.maybeOf(context)?.disableAnimations`, otherwise repeating animations also hang
`pumpAndSettle` in widget tests.

**C6 · Hardcoded `Colors.white`** (44 instances, mostly `admission_flow_page`,
`school_directory_page:316-436`, `setup_page_intro:65`) is legitimate — all sit on fixed
navy/brand gradients. Flagged only so a future dark-mode pass doesn't "fix" them wrongly.

---

## 3. What shipped

| Item | Where it landed |
|---|---|
| A1, A2, A3 | `class_roster_page.dart` rebuilt on `PageScaffold` + `AsyncView` + `AppDataTable`; all copy in English; Edit action wired to `StudentFormDialog`; controllers disposed in a `finally`; snackbars via `AppSnackbar` |
| A4 | `students_page.dart` deleted; its test repointed at `StudentsOverviewPage` |
| A5 | `students_overview_page.dart`: `AppSearchField` replaces the bespoke box, cells now `NameCell`/`ValueCell`, header stacks below 560px, duplicate `@override` removed |
| A7 | Section grid is a `Wrap` of content-sized cards — no fixed 360px extent, no inner `ListView`, no scroll trap |
| A6 | `AppDataTable.compactBelow` (default 720): rows become stacked cards — title, `LABEL value` lines, actions pinned bottom-right |
| B1 | `Scrollbar(thumbVisibility: true)` on the table's horizontal view, with an owned `ScrollController` |
| B2 | `AppSearchField` debounced 200ms; the clear button still fires immediately |
| B3 | `AppToolbar(compact:)` added; the three copy-pasted `LayoutBuilder` blocks in classes/sections/terms deleted. Stacked mode now pairs two filters on one line |
| B4 | New `loading_shimmer.dart` (`LoadingShimmer`, `TableSkeleton`); `AsyncView` takes a `skeleton` and defaults to the table shape |
| B5 | Administrator group rows get a `<560px` branch: date dropped, username under the name |
| B6 | `student_detail_page.dart` rebuilt on `PageScaffold`; its hardcoded white/grey cards (which broke dark mode) are gone |
| C1, C2 | `AsyncView` cross-fades loading → data through one `AnimatedSwitcher` |
| C3 | `_CountUpValue` in `stat_card.dart` — KPI numbers count up, preserving prefixes/suffixes (`PKR 1,240`, `87%`) and falling back to plain text for `—` |
| C4 | New `appPageRoute()`; every `Navigator.push` in Management + `AppFormPage.push` now uses it |
| C5 | Every animation added here (skeleton pulse, count-up, route transition) is gated on `MediaQuery.disableAnimations` |
| — | New `detail_section.dart`: `DetailSection`/`DetailField` promoted out of `staff_detail_page` so Staff Detail and Student Detail share one responsive 3/2/1-column grid |
| Test | New `test/widget/management_responsive_test.dart` — 28 renders at phone + desktop width |

**One caveat worth knowing:** a `TableSkeleton` pulses indefinitely by design, so
`pumpAndSettle` cannot be used on a page parked in its loading state. The new test uses
bounded `pump`s instead; any future test that renders an unresolved page must do the same.

## 4. Suggested implementation order (as executed)

Each batch is independently shippable and independently verifiable.

| # | Batch | Items | Files touched | Why this order |
|---|---|---|---|---|
| 1 | **Delete + translate** | A2, A3, A4 | 3 files (2 deleted) | Zero-risk, removes the only non-English and only dead-code surface |
| 2 | **Students back into the pattern** | A1, A5, A7, B6 | `class_roster_page`, `students_overview_page`, `student_detail_page` | Biggest visible gap; no primitive changes needed |
| 3 | **Primitive gaps** | B2, B3, B4, B1 | `app_toolbar`, `app_data_table`, `page_scaffold`, +3 pages de-duped | One edit each, benefits ~20 screens |
| 4 | **Narrow-screen tables** | A6, B5 | `app_data_table`, `staff_extra_pages` | Largest single change; do it once the primitive is otherwise settled |
| 5 | **Motion pass** | C1, C2, C3, C4 | `page_scaffold`, `app_data_table`, `stat_card`, one route helper | Polish last, on a stable layout |

**Verification for each batch**
1. `flutter analyze` clean.
2. `flutter test` — compare against the baseline of the *same* pre-existing Hive failures;
   the count must not grow. (Do not attribute those to a batch.)
3. Manual: every touched page at **360 / 768 / 1280 / 1920** with the debug overflow banner
   on. Batch 4 should also add a narrow-render smoke test per module page so this stops
   being a manual step.

**Guardrails** (from the project's standing conventions)
- Modify and reuse the existing primitive before creating anything new; small incremental
  edits, no page rewrites, no parallel widget that duplicates one already in `core/widgets`.
- No functionality change in any batch — these are layout, copy and motion only.
- Admin add/edit forms stay full pages (`AppFormPage.push`), never pop-ups.

---

## 5. Hardening pass — functional-safety review + suite recovery

### 5.1 Confirming nothing functional changed

Every changed file was re-reviewed line by line against `git HEAD`:

- **Whitespace-insensitive diffs** (`git diff -w`) on every file confirmed the large
  apparent changes in `app_form_builder`, `staff_form_page` and `add_fee_plan_page` were
  pure formatter re-wrapping — identical tokens, no logic touched.
- **19 files that `dart format` had reformatted incidentally were reverted**, so the diff
  contains only deliberate edits.
- **`StudentStatus.expelled/frozen/graduated` were verified to equal the exact string
  literals** (`'expelled'`, `'frozen'`, `'graduated'`) the old Class Roster wrote, so the
  constants refactor writes byte-identical values to the repository.
- **One genuine behaviour change was found and reverted:** `AsyncView` had been given
  `skipLoadingOnRefresh: false`, which would have flashed the skeleton over data the user
  was already reading on every refresh. It now keeps Riverpod's default.

### 5.2 Real defects found and fixed

- **`MyProfileNotifier` wrote `state` after an `await` without checking `mounted`**
  (`my_profile_page.dart`). Loading starts in the constructor, so opening Profile and
  navigating away before prefs resolved threw "Tried to use MyProfileNotifier after
  `dispose` was called" — swallowed by a `catch` as a log line, leaving the profile
  silently stuck on placeholder values. Now guarded.
- **The exam grade scale contradicted its own documentation.** The doc comment claimed
  `A+ ≥80, A ≥70, B ≥60, C ≥50, D ≥40, F <40`; the code implements
  `A+ ≥90, A ≥80, B+ ≥70, B ≥60, C ≥50, D ≥40, R <40`. The code was treated as the source
  of truth (`R` = reappear is the local convention and reads as a deliberate later change);
  the comment and the test were corrected to match. **This is a business rule — please
  confirm the implemented scale is the one the school actually uses.**

### 5.3 Test suite: `+257 -80` → `+313 -52`

Root causes fixed (none were app bugs except 5.2):

| Cause | Fix |
|---|---|
| Repositories are Hive-backed but 5 test files never opened the boxes | Called the existing `useHiveTestBoxes()` helper |
| Unawaited constructor writes landed on a box closed by teardown | `hive_test_env.dart` now drains the event loop and closes before deleting |
| Stale roster fixtures (`cls-6a`, `Grade 6 - A`, `sec-junior`, subject `eng`) | Repointed at the current seed (`g-class-6`, `Class 6 (Girls)`, `sec-girls-middle`, `english`) |
| "one exam per class" assertion | The seed deliberately creates Mid **and** Final per class; assertion corrected |

**The remaining 52 failures are all pre-existing and all stale assertions** — verified by
name-level diff against the pre-work baseline (zero new failures). They are concentrated in
the finance/admin/dashboard smoke tests and assert copy that no longer exists anywhere in
`lib/` (e.g. `School Portal`, `Finance Overview`, `Total Departments`). Fixing them is
mechanical but needs a decision per string about which side is correct, so it is left as
the next clearly-scoped batch rather than guessed at.

---

## 6. Production-readiness pass — full suite green

**Result: `flutter test` → `+372, All tests passed`. `flutter analyze` → clean.**
Baseline at the start of this work was `+257 -80`.

### 6.1 Real application bugs found and fixed

| # | Bug | Impact | Fix |
|---|---|---|---|
| 1 | **Finance data drifted from the shared roster.** Challans/plans/scholarships hard-coded `Grade 6 - A` and `cls-6a`, but the roster had been renamed to the real client data (`Class 6 (Girls)`, `g-class-6`). | A challan showed a different class than the Students module for the *same child*, and **two class fee plans pointed at classes that no longer existed, so they applied to nobody**. | `mock_finance_data.dart` now *derives* student name + class from the roster (`rosterClassIdOf`/`rosterClassNameOf`/`rosterStudentName`). The duplicated literals are gone, so it cannot drift again. |
| 2 | **`MyProfileNotifier` wrote state after `await` without checking `mounted`.** | Opening Profile and navigating away before prefs resolved threw, was swallowed by a `catch`, and left the profile silently on placeholder values. | `if (!mounted) return;` before the state write. |
| 3 | **`AttendanceReportsPage` created its `TabController` lazily and disposed it unconditionally.** | Opening Attendance Reports and leaving before it finished loading **crashed** — `dispose()` built a ticker on a deactivated element. | Controller created in `initState`. |
| 4 | **Staff Detail overflowed 26px on a phone.** `PageSection`'s title had no flex, so a section with a trailing action overflowed. | Visible layout break on every narrow screen using `PageSection`. | Title is now `Flexible` + ellipsis — fixes every page using the primitive. |
| 5 | **Admin dashboard overflowed 8px at 1280×620.** `ScheduleCard`'s footer sat outside the measured area, so header + footer alone exceeded a short card. | Broke the "dashboard never scrolls, never overflows" invariant. | Footer moved *inside* the measured region so it is dropped like the rows; footer height measured (31px). |
| 6 | **Exam grade scale contradicted its own doc comment.** | Doc said `A+ ≥80 … F`; code implements `A+ ≥90 … R`. | Code confirmed authoritative — `GradeCell` in the Examination UI independently documents the same seven grades. Comment and test corrected. |

Two bugs (3, 4, 5) were **found only because the tests were repaired** — they were hidden behind the noise of an unrunnable suite.

### 6.2 Why 80 tests were failing (none were app bugs except the above)

- **Test environment, not code:** repositories are Hive- and SharedPreferences-backed, and most tests never initialised either. `test/support/hive_test_env.dart` now has two entry points — `useHiveTestBoxes()` for plain `test()` (per-case isolation) and `useHiveTestBoxesOnce()` for `testWidgets` (opens once in `setUpAll`). The split is necessary: **`testWidgets` runs on a fake clock, so awaiting Hive's real file I/O in `setUp`/`tearDown` never returns and hangs the run.**
- **Stale assertions:** copy and seed data were renamed and tests never followed — `School Portal` → `Admin Portal`, `Departments` → `Section Levels`, `Pay` → `Receive`, `cls-6a` → `g-class-6`, subject `eng` → `english`, `Scholarship` → `Student Scholarship Plan`. Where possible these now **derive** from the seed (`rosterClassNameOf('std-01')`, `seedExams()`, the current academic session) so a rename can't silently break them again.
- **Ambiguous finders:** the shell header has a *New Admission* quick-action that opens Registration by design, so a bare `find.text` tapped the wrong control. The routing test now scopes to `AppSidebarNav`.

### 6.3 Changes to shipped behaviour (deliberate, all documented in code)

- The donut's ambient sheen now runs **3 laps then rests** instead of forever. Visually identical on arrival, but it stops repainting a KPI card indefinitely — and it means any test that boots the app can settle.
- `TableSkeleton` fades in once instead of pulsing forever, for the same reason.
- Both still honour reduce-motion.

### 6.4 Workflow coverage added

`test/unit/finance/finance_workflows_test.dart` drives the real controllers end-to-end:
delete a class plan → row gone **and** its class returns to the New Classes queue; create a
plan → leaves the queue; approve a scholarship → status flips; edit a challan → title
persists; mark paid → status + paid date stamped. These live at the controller level
because Hive writes cannot complete inside a fake-clock widget test — the widget suite
proves the button opens the right dialog, this proves the record actually changes.
