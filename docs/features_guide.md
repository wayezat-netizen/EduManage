# Features

Every feature is a **vertical slice** with three layers. The dependency rule is
`presentation → domain ← data` — `domain/` never imports Flutter or Supabase.

```
features/<feature>/
├── domain/
│   ├── entities/         # pure-Dart freezed entities
│   ├── repositories/     # abstract repository interfaces
│   └── usecases/         # (optional) single-purpose business actions
├── data/
│   ├── dtos/             # freezed + json_serializable DTOs + toEntity() mappers
│   ├── datasources/      # the ONLY place that imports the Supabase SDK
│   └── repositories/     # repository impls (wrap datasource in guard())
└── presentation/
    ├── controllers/      # @riverpod notifiers/providers — no Supabase calls
    └── pages/            # widgets built from the core/ design-system kit
```

## Reference slice

**`auth/`** is fully implemented end-to-end as the pattern to copy — entity, DTO
+ mapper, data source, repository interface + impl, Riverpod controller, and page.

## Modules to build (per plan §7 and the roadmap §11)

| Module        | Roles            | Notes                                             |
|---------------|------------------|---------------------------------------------------|
| `dashboard`   | all              | Role-specific KPIs + charts (skeleton stub exists)|
| `school_setup`| admin            | profile, sections, classes, subjects, terms       |
| `students`    | admin, vp        | list, admission workflow, transfers, exits        |
| `teachers`    | admin, vp        | list, add, staff transfers                        |
| `attendance`  | teacher, admin   | mark, history, holidays                           |
| `exams`       | admin, vp, teacher| junior/middle/board/cambridge share an exam core |
| `reportcards` | admin, parent    | PDF via Edge Function                             |
| `timetable`   | all              | shared module, role-parameterized                 |
| `fees`        | admin, parent    | plans, challans, scholarships, reports            |
| `transport`   | admin            | routes, vehicles                                  |
| `notices`     | all              | realtime; shared module                           |
| `messaging`   | parent, teacher  | Parent ↔ Teacher threads                          |
| `documents`   | all              | Storage-backed                                    |
| `settings`    | all              | theme switch, profile                             |

**Do not** re-implement shared modules (Notices, Timetable, Attendance-view,
Report Card) per role — build them once and drive them with role-aware controllers.
