# EduManage — Flutter + Supabase Team Roadmap
### Team: Ayesha (Student Module) · Saba (Teacher Module) · Wayez (Finance Module)

---

## 1. Golden Rule (sabse zaroori baat)

**"No errors will occur" ka guarantee sirf tab milta hai jab teeno log ek hi FOUNDATION share karte hain.**

Agar har banda apna alag `main.dart`, apna alag Supabase table naming, apna alag navigation likhega — to merge karte waqt sab tootega. Isliye pehle **1 din** sirf shared foundation banane pe lagao (Ayesha lead kar sakti hai kyunke aap ke paas already 22-file Flutter codebase hai).

---

## 2. Shared Foundation (yeh EK banda banaye — recommend: Ayesha, kyunke aap sab se aage ho)

Yeh cheezein **common** honi chahiye, koi bhi module ise duplicate na kare:

| Item | Kya hoga |
|---|---|
| `main.dart` + app entry | Ek hi file, sab modules yahan se route hongi |
| Supabase client setup | `lib/core/supabase_client.dart` — ek hi initialization |
| Auth (login/signup/role check) | `lib/core/auth/` — Admin/Teacher/Student login yahin se |
| Theme (colors, fonts se match Deep Blue/Gold ya jo bhi final ho) | `lib/core/theme/app_theme.dart` |
| Sidebar / Bottom nav shell | `lib/core/widgets/app_shell.dart` |
| Shared models (Student, Teacher, ClassSection, Subject) | `lib/models/` |
| Shared widgets (KPI card, data table, badge, button) | `lib/widgets/` |
| Router (go_router recommended) | `lib/core/router.dart` — routes list mein sab apne module ke routes add karenge |

> Roman Urdu note: Yeh foundation jitni jaldi ban jaye, baaki 3 modules utni jaldi parallel mein kaam kar sakte hain bina ek dusre ko block kiye.

---

## 3. Supabase Database Schema (SHARED — ek hi project, ek hi schema)

Aap ke pehle se bane hue ER diagram (6 modules: Core, People, Academics, Finance, Examination Boards, Facilities) ko directly Supabase tables mein map karo:

```
-- Core
schools, academic_years, terms, sections, classes

-- People
students, teachers, parents_guardians (agar rakhna ho), users (auth link), roles

-- Academics
attendance, exams, marks, subjects, timetable, assignments

-- Finance
fee_plans, invoices/challans, payments, scholarships

-- Examination Boards
board_groups, board_subjects, board_results, cambridge_results

-- Facilities
transport_routes, library_books, library_issues
```

**Rules to avoid conflict:**
1. **Ek hi Supabase project** banao (free tier), sab teeno ko invite karo as collaborators.
2. Table naming: `snake_case`, plural (e.g. `students`, `fee_invoices`) — sab isi convention pe agree karo.
3. Migrations ek shared folder mein: `supabase/migrations/` — jo bhi naya table banaye, naming: `0001_create_students.sql`, `0002_create_invoices.sql` (sequential number se conflict nahi hoga).
4. **Row Level Security (RLS):** Har role ke liye alag policy — Student apna data dekh sakta hai, Teacher apni class ka, Admin/Finance sab dekh sakta hai. Yeh Ayesha ya jo backend lead ho, woh likhe taake security ek jagah se control ho.
5. Foreign keys pehle hi decide karo (e.g. `attendance.student_id → students.id`), taake teeno modules ek hi student ID reference karein — warna joins tootenge.

---

## 4. Module Division (prototype ke hisaab se)

### 🟦 Ayesha — Student Module
- Student dashboard (profile, attendance %, grade, rank)
- Student attendance view (read-only, month-wise history jaisa prototype mein hai)
- Report card view
- Fee status (view-only for student side)
- Contact teacher (messaging)
- Notices view

### 🟩 Saba — Teacher Module
- Teacher dashboard
- Mark attendance (Present/Absent/Leave buttons jaisa prototype)
- Enter marks
- Assignments (create/view)
- Timetable (teacher's own schedule)

### 🟨 Wayez — Finance Module
- Fees & Finance dashboard (KPIs: expected, collected, pending, defaulters)
- Fee plans (class-wise, student-wise)
- Challan generation
- Scholarship management
- Fee reports (complete + yearly)
- Transport (if bundled with finance)

### Admin-only pages (school setup, staff management, examination boards, reports, documents)
Yeh teeno mein se decide karo kaun banayega, ya baad mein divide karo — inhe abhi mention nahi kiya kyunke aap ke sir ne sirf 3 modules assign kiye hain.

---

## 5. Git Workflow (errors avoid karne ka main tareeqa)

```
main            → hamesha stable, working build
develop         → sab yahan merge karte hain
feature/student → Ayesha yahan kaam kare
feature/teacher → Saba yahan kaam kare
feature/finance → Wayez yahan kaam kare
```

**Rules:**
1. Kabhi bhi seedha `main` pe push nahi karna.
2. Roz (ya har 2 din) apni branch ko `develop` se merge/pull karo — isse "merge hell" nahi hoga (ek mahine baad sab ka code milana sabse zyada errors deta hai).
3. Pull Request banao, ek dusre ka code review karo before merge (sirf 5 min ka kaam hai, bohot errors pehle hi pakde jaate hain).
4. `.gitignore` mein `build/`, `.dart_tool/` add karo taake generated files clash na karein.

---

## 6. Folder Structure (feature-first — isse folders clash nahi karte)

```
lib/
  core/              ← shared (Ayesha maintains)
    auth/
    theme/
    router.dart
    supabase_client.dart
  models/            ← shared models
  widgets/           ← shared reusable widgets
  features/
    student/         ← Ayesha ONLY works here
      screens/
      widgets/
      providers/
    teacher/         ← Saba ONLY works here
      screens/
      widgets/
      providers/
    finance/         ← Wayez ONLY works here
      screens/
      widgets/
      providers/
```

Is tarah har banda apne folder ke andar kaam karta hai → **file-level conflicts almost zero** ho jaate hain, sirf `router.dart` mein route add karte waqt thoda coordinate karna padega.

---

## 7. Roadmap / Timeline (suggested — adjust to your deadline)

| Phase | Duration | Kaam |
|---|---|---|
| **Phase 0 – Setup** | 2-3 din | Shared foundation (auth, theme, router, Supabase project + schema) — Ayesha lead |
| **Phase 1 – Parallel Dev** | 1.5-2 hafte | Har banda apna module banaye, dummy/mock data pe pehle UI complete karo |
| **Phase 2 – Supabase Connect** | 3-4 din | Har module apne screens ko real Supabase queries se connect kare |
| **Phase 3 – Integration** | 2-3 din | Sab modules ko `develop` branch mein merge karo, ek dusre ke saath test karo (e.g. Teacher marks attendance → Student side attendance update hoti hai ya nahi) |
| **Phase 4 – Testing & Polish** | 3-4 din | Bug fixing, UI polish, loading states, error handling |
| **Phase 5 – Final Submission** | 1-2 din | Build APK, demo video/screenshots, documentation |

---

## 8. Weekly Sync Checklist (compile errors avoid karne ke liye)

Har hafte mein kam se kam 1 baar sab milkar yeh check karo:
- [ ] Kya kisi ne shared model (Student, Teacher) mein field add/remove ki hai? Sabko batao.
- [ ] Kya Supabase table structure change hua? Migration file add ki?
- [ ] Kya router mein naye routes conflict to nahi kar rahe (same route name)?
- [ ] `flutter analyze` chalao merge se pehle — warnings/errors clear karo.
- [ ] Ek dusre ki branch pull karke locally run karo before final merge.

---

## 9. Quick Tips

- **State management**: Ek hi choose karo (Provider ya Riverpod), teeno usi ko use karein — mix mat karo.
- **Naming clash se bachne ke liye**: class names mein prefix use karo agar zaroori ho (e.g. `StudentDashboardScreen`, `TeacherDashboardScreen`).
- **API/Supabase calls**: Ek common `repository` pattern banao (e.g. `StudentRepository`, `FeeRepository`) taake UI aur data logic alag rahe — testing aasan hogi.
- Har module apna khud ka `README.md` rakhe short notes ke saath (kya complete hai, kya pending hai) — sir ko dikhane ke liye bhi useful hoga.

---

*Yeh roadmap aap teeno WhatsApp group ya Notion mein share kar sakte ho as reference. Jab bhi Flutter code chahiye kisi specific module ka (jaise Student dashboard ka full code Supabase ke saath), bata dena — main woh bhi bana dunga.*
