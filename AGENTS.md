# AGENTS.md

## Project Overview

EduManage is a multi-tenant School Management SaaS built in Flutter, serving many schools
from one codebase and one Supabase database. Four roles — **Admin, Teacher, Student, Finance**
— get role-scoped dashboards for admissions, attendance, exams, fees, transport, and
messaging. The Phase 0 foundation (auth, theme, router, base repo) is built; the full spec
and team plan live in `docs/` and must be followed from there.

**✅ Role model reconciled (build_plan §1.1):** `AppRole` is now the 4-role model
(`admin, teacher, student, finance`) — the old `vice_principal`/`parent` values were
retired (`parent` merged into `student`). `AppNav` (`shellBase`/`forRole` + per-role nav
lists) and the router `_shellRoles`/`_pageFor` are all on the 4 roles, with shells at
`/admin`, `/teacher`, `/student`, `/finance`. NOTE: the Postgres `user_role` enum gains
`finance` in `0002_academic_structure.sql`; the dormant `vice_principal`/`parent` values
remain in the DB enum (Postgres can't easily drop enum values) but are unused by the app.

**⚠️ Finance is an ADMIN MODULE, not a separate login (decided 2026-07-11 by Wayez).**
Finance is surfaced under the Admin dashboard's "Fees & Finance" section (and the
top-level Transport leaf); the student inherits a read-only Fee Status view. There is
**no Finance role tile on the welcome screen and no finance demo account** — no one signs
in "as finance". The `AppRole.finance` enum value + the dormant `/finance` shell/nav are
kept only for the Postgres `user_role` enum + RLS (`0005_finance.sql`) and possible future
use; `_pageFor` wires the finance pages for `AppRole.admin` (via
`AppRole.finance || AppRole.admin` patterns). This supersedes build_plan §1.1/§4C's
"finance = accountant with its own `/finance` shell login".

**This repo is built by 3 people (Ayesha/Student, Saba/Teacher, Wayez/Finance) but
integrated into one codebase by a single maintainer.** See "Integrating Teammate Code"
below — it is not optional, it is the main defense against the codebase ending up with
three different coding styles.

**Read these before writing code — they are the source of truth, not this file:**
- [docs/build_plan.md](docs/build_plan.md) — master team build plan: module ownership, route registry, migration sequence, timeline
- [docs/implementation_plan.md](docs/implementation_plan.md) — full architecture, schema, RLS policies, folder structure, phased roadmap
- [docs/team_roadmap.md](docs/team_roadmap.md) — original 3-person team roadmap (foundation rules, git workflow, module division)
- [docs/features_guide.md](docs/features_guide.md) — how to structure a new `features/<name>` vertical slice
- [resources/EduManage-prototype_2 (1).html](resources/EduManage-prototype_2%20(1).html) — visual/UX reference (single-file HTML prototype, 3 switchable themes via `data-theme`)
- [resources/edumanage_clean_class_diagram.html](resources/edumanage_clean_class_diagram.html) — canonical entity/relationship model (mermaid class diagram)
- [resources/activity_diagram.png](resources/activity_diagram.png) — role workflows (admissions, approvals, etc.)

## Tech Stack

- **Language:** Dart 3.x (SDK `^3.12.2`)
- **Framework:** Flutter 3.x — targets web, Android, iOS, desktop from one codebase
- **State / DI:** Riverpod 2 — hand-written providers (`Provider`, `NotifierProvider`, `AsyncNotifierProvider`). NOTE: `riverpod_generator` codegen is intentionally **not** used yet; its toolchain (`custom_lint_core` → `analyzer_plugin`) conflicts with the analyzer this SDK resolves. Re-introduce `@riverpod` once that chain is compatible.
- **Routing:** go_router, with role-based redirect guards
- **Models:** freezed + json_serializable (immutable DTOs/entities, zero hand-written boilerplate)
- **Backend:** Supabase — Postgres 15 + Row-Level Security, Auth, Storage, Realtime, Edge Functions (Deno/TypeScript)
- **Charts:** fl_chart · **Errors:** fpdart `Either` · **PDF:** `pdf` package · **Monitoring:** sentry_flutter

None of these packages are installed yet — add them to `pubspec.yaml` as each feature needs
them, per the "Recommended Package Set" (§13 of the implementation plan).

## Project Structure

Target structure (feature-first + shared core — see plan §5.1). Build it incrementally per
the phased roadmap, not all at once:

```
lib/
├── main.dart                  # bootstrap: Supabase.initialize, ProviderScope
├── app/
│   ├── app.dart                # MaterialApp.router
│   ├── router/                 # go_router config + role guards + shell routes
│   └── di/                     # global providers (supabase client, etc.)
├── core/                       # SHARED — zero feature knowledge
│   ├── config/                 # env, flavors (dev/staging/prod)
│   ├── theme/                  # design tokens, 3 themes, ThemeExtension
│   ├── error/                  # Failure types, exception→failure mapping
│   ├── network/                # SupabaseClient wrapper, guard(), Result/Either helpers
│   ├── data/                   # BaseRepository, BaseRemoteDataSource (generic CRUD)
│   ├── widgets/                # design system: AppButton, AppCard, AppDataTable, EmptyState…
│   ├── utils/                  # formatters, validators, extensions
│   └── constants/               # roles, statuses, storage buckets
├── features/                   # one folder per module (auth, students, attendance, fees, …)
│   └── <feature>/
│       ├── presentation/        # widgets + Riverpod controllers — no Supabase calls here
│       ├── domain/              # entities + repository interfaces + use cases — pure Dart
│       └── data/                 # repository impls + Supabase data sources + DTO↔entity mappers
└── shared_models/               # freezed entities reused across features

supabase/
└── migrations/                 # versioned SQL — never edit prod schema by hand

test/
├── unit/                       # use cases, repositories, mappers, validators
├── widget/                     # design-system widgets, forms, tables
└── integration/                # critical role flows (login → attendance → save)
```

**Dependency rule per feature:** `presentation → domain ← data`. Domain never imports
Flutter or Supabase — that's what keeps business rules unit-testable and backend-swappable.

## Commands

```bash
flutter pub get              # Install dependencies
dart run build_runner build --delete-conflicting-outputs  # Generate freezed/json (*.freezed.dart, *.g.dart)
flutter run -d chrome \      # Run web build in dev (pass config via --dart-define)
  --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
flutter run                  # Run on connected device/emulator
flutter build web            # Production web build
flutter build apk            # Production Android build
flutter test                 # Run all tests
flutter analyze              # Static analysis / lint check
dart format .                # Format code
```

Supabase-side (once a project is linked):
```bash
supabase db push             # Apply migrations in supabase/migrations/
supabase functions deploy <name>   # Deploy an Edge Function
```

## Code Style & Conventions

- Naming: `camelCase` for variables/functions, `PascalCase` for classes/widgets, `snake_case.dart` for filenames.
- Every feature is a 3-layer vertical slice (`presentation/domain/data`) — see Project Structure above. Do not put Supabase calls in presentation, and do not put widgets in domain.
- Use the **generic `BaseRemoteDataSource<T>` / `BaseRepository`** for CRUD entities (plan §5.2) — do not write a bespoke data source per entity unless it has genuinely non-CRUD behavior.
- Wrap every remote call in the shared `guard()` helper (plan §5.3) — no scattered `try/catch` per repository method.
- All async state is a Riverpod `Notifier`/`AsyncNotifier` with a matching top-level provider — no manual `ChangeNotifier` or `setState` for business state. (See `features/auth` for the pattern.)
- Navigation is **data-driven**: sidebar and route table are both generated from one `NavItem`/`NavGroup` config per role (plan §5.5) — adding a page means adding a config entry, not new nav widgets.
- Theming: one `ThemeExtension<AppTokens>` holding design tokens (`navy`, `royal`, `gold`, `bg`, `border`, status colors, radii, shadows) drives all 3 themes (Clean Blue / Warm Sage / Soft Lavender) from the prototype — never branch widget code per theme.
- Forms/tables: use the shared `AppFormBuilder` (schema-driven) and `AppDataTable` (sortable/paginated/exportable) instead of building bespoke forms or tables per screen.
- Shared cross-role modules (Notices, Timetable, Report Card, Attendance-view) are built **once** in `features/` and rendered with role-aware controllers — never re-implemented per role.

## Workflow Rules

- Follow the **phased roadmap** in the implementation plan (§11): Foundation → Org & People → Daily Ops → Academics → Finance → Engagement → Hardening. Don't jump ahead to later-phase features before earlier ones work end-to-end.
- Every new business table needs `school_id`, and RLS policies for tenant isolation + role scoping (plan §4) before the feature is considered done — the client must never filter by `school_id` manually for security.
- Privileged/multi-step operations (provisioning a school, inviting a user, generating challans, generating report card PDFs, approving admissions, sending notices) belong in **Edge Functions**, not client-side code (plan §4.3).
- Run `flutter analyze` and `flutter test` before considering a task done.
- Write/update tests for any new logic — unit tests for use cases/repositories/mappers, widget tests for design-system components, `pgTAP` tests for any new RLS policy (RLS tests are non-negotiable per plan §9).
- Schema changes go through a new file in `supabase/migrations/` — never hand-edit prod schema.
- Ask before installing new dependencies not already listed in the plan's recommended package set (§13).

## Integrating Teammate Code (read this before merging anyone else's file)

Ayesha, Saba, and Wayez each write their module independently, possibly with different
habits (StatefulWidget + setState, raw `Supabase.instance.client` calls in a screen, GetX,
Provider, hardcoded colors, a different folder layout, etc.). **A teammate's file is a
business-logic reference, not a drop-in.** When you (the maintainer) bring in their work:

1. **Never paste a teammate's file in as-is if it deviates from the conventions in this
   file.** Extract the business logic (what fields, what queries, what validation, what
   screen flow) and re-express it inside this repo's architecture. The behavior is theirs;
   the code shape is this repo's.
2. **There is exactly one of each of the following in this codebase — never a second:**
   - State management: hand-written Riverpod (`Provider` / `NotifierProvider` /
     `AsyncNotifierProvider`). If their code uses `setState`, `ChangeNotifier`, `GetX`,
     `Provider` (the package), or `BLoC` — convert it.
   - Data access: `BaseRemoteDataSource<T>` + `BaseRepository` (or a domain-interface
     implementation) wrapped in `guard()`. If their code calls `Supabase.instance.client`
     directly from a widget — convert it to a data source + repository.
   - Theming: `AppTokens` via `Theme.of(context).extension<AppTokens>()`. If their code
     hardcodes hex colors or `Colors.blue` — replace with token references.
   - Navigation: `go_router` routes generated from `nav_config.dart`. If they hand-rolled
     `Navigator.push` or their own route table — fold their screens into the role's
     `NavItem`/`NavGroup` list in `nav_config.dart` instead.
   - Folder shape: `features/<name>/{domain,data,presentation}`. If their files are flat
     (`screens/`, `widgets/`, `providers/` per the original team_roadmap sketch) — split them
     into the 3-layer slice on import.
   - Models: `freezed` + `json_serializable`. If they hand-wrote a plain Dart class with a
     manual `fromJson`/`toJson` — convert it to a freezed DTO + entity pair.
3. **Use `features/auth/**` as the template every time.** It is the fully-worked reference
   slice (entity → DTO+mapper → data source → repository → Riverpod controller → page).
   When normalizing a teammate's screen, copy that file structure, not theirs.
4. **Checklist for every incoming screen/module before it's considered merged:**
   - [ ] Lives under `features/<module>/{domain,data,presentation}` (see `docs/features_guide.md`)
   - [ ] No Supabase calls outside `data/datasources/`
   - [ ] State is a `Notifier`/`AsyncNotifier` + top-level provider, not `setState`
   - [ ] Colors/spacing/radii come from `AppTokens`, not hardcoded values
   - [ ] Route added to `nav_config.dart` for the correct role, not a standalone `Navigator` call
   - [ ] Screen/class names are unambiguous (`StudentDashboardPage`, not `Dashboard`) —
     prevents collisions when 3 people independently name things "Dashboard"
   - [ ] `flutter analyze` clean after the conversion
5. **If a teammate's approach is genuinely better than what's documented here** (e.g. a
   cleaner form pattern), don't adopt it quietly in just their module. Stop, update this
   AGENTS.md and `docs/build_plan.md` with the new convention, then apply it consistently
   — otherwise you've just created variant #2 instead of #3.
6. **Shared/cross-module tables and repos are never forked per person.** If Saba and Ayesha
   both need `AttendanceRepository`, there is one `AttendanceRepository` in
   `features/attendance/` (or wherever it's decided to live) that both consume — see
   `docs/build_plan.md` §4A for which shared repos Ayesha owns building first.

## Do NOT

- Do not implement authorization/role checks only in Dart — RLS in Postgres is the security boundary; UI-level hiding is defense-in-depth, not the actual control.
- Do not create a bespoke CRUD data source/repository for a new entity if it fits the generic `BaseRemoteDataSource<T>` pattern.
- Do not hand-write model classes — use `freezed` + `json_serializable` codegen.
- Do not put Supabase/network calls in `presentation/` or Flutter imports in `domain/`.
- Do not remove or weaken RLS policies to "make a query work" — fix the policy or the query, not the isolation guarantee.
- Do not embed the service-role key in the Flutter app — it belongs only in Edge Functions.
- Do not change the class diagram's core entity relationships (resources/edumanage_clean_class_diagram.html) without confirming with the user first.
