# EduManage

A multi-tenant School Management app (Flutter + Riverpod + go_router + Supabase)
covering Admin, Teacher, Student, and Finance workflows — attendance, exams,
fees, timetable, notices, and more.

## Documentation

All project docs live in [`docs/`](docs/):

| Doc | What it's for |
|---|---|
| [docs/build_plan.md](docs/build_plan.md) | **Start here** — team ownership, route registry, migration sequence, timeline |
| [docs/implementation_plan.md](docs/implementation_plan.md) | Full architecture: stack, Supabase schema, RLS, folder structure |
| [docs/team_roadmap.md](docs/team_roadmap.md) | Original team roadmap — foundation rules, git workflow, module division |
| [docs/features_guide.md](docs/features_guide.md) | How to structure a new `features/<name>` vertical slice |
| [CLAUDE.md](CLAUDE.md) | Conventions and guardrails for AI-assisted development in this repo |

## Getting Started

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter run -d chrome --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
```

See [docs/implementation_plan.md](docs/implementation_plan.md) for the full command list and conventions.
