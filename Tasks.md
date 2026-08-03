# EduManage — Developer Task List
## DB + Flutter Integration Plan

---

## ✅ ALREADY DONE (DB mein store hai)
- Schools table ✅
- Sections (Girls Campus, Boys Campus, ECE I-III, Class 1-12, 9th A/B, 10th A/B, 6-A to 8-B) ✅
- Students (20 per class, gender-correct) ✅
- Subjects (English, Math, Science, Urdu, Sindhi, Islamiat, Computer Science, H.Q, Biology, Chemistry, Physics, Pakistan Studies, General Knowledge, Art, Social Studies) ✅
- RLS Policies (admin sees all, teacher sees only assigned classes) ✅
- auth_role() function ✅

---

## 🔴 TASK 1 — Teacher: Connect Subjects & Students to Supabase

### File: `lib/features/attendance/data/repositories/mock/mock_attendance_data.dart`
- **Problem:** Mock/static data hai — real DB se nahi aa raha
- **Fix:** `supabase_student_repository.dart` already banا hua hai — use karo

### File: `lib/features/attendance/data/repositories/attendance_repository_impl.dart`
- **Problem:** Teacher ki assigned classes mock se aa rahi hain
- **Fix:** Ye query use karo:
```sql
select tsa.class_id, tsa.class_name, tsa.subject_name
from teacher_subject_assignments tsa
join staff s on s.id = tsa.staff_id
where s.profile_id = auth.uid()
and tsa.deleted_at is null;
```

### File: `lib/features/students/data/repositories/supabase/supabase_student_repository.dart`
- **Problem:** Check karo ke mock repository ki jagah ye use ho raha hai ya nahi
- **Fix:** `student_providers.dart` mein mock repository ki jagah supabase repository inject karo

### Steps:
1. `lib/features/students/presentation/controllers/student_providers.dart` kholain
2. `MockStudentRepository` ya `InMemoryStudentRepository` ki jagah `SupabaseStudentRepository` use karo
3. `lib/features/attendance/presentation/controllers/attendance_providers.dart` mein same karo

---

## 🔴 TASK 2 — Teacher Dashboard: Real Subjects & Classes

### File: `lib/features/teacher/presentation/pages/teacher_classes_page.dart`
- **Problem:** Static classes dikh rahi hain
- **Fix:** Supabase se ye query:
```sql
select tsa.class_id, tsa.class_name, tsa.subject_name, tsa.curriculum_type
from teacher_subject_assignments tsa
join staff s on s.id = tsa.staff_id
where s.profile_id = auth.uid()
and tsa.deleted_at is null;
```

### File: `lib/features/teachers/presentation/pages/staff_subject_assignment_page.dart`
- Admin teacher ko subject/class assign kare — ye page already hai, sirf verify karo ke DB mein save ho raha hai ya nahi

---

## 🔴 TASK 3 — Admin Dashboard: Real Counts

### Files to update:
- `lib/features/students/presentation/pages/students_overview_page.dart`
- `lib/features/school_setup/presentation/pages/sections_page.dart`
- `lib/features/school_setup/presentation/pages/classes_page.dart`
- `lib/features/subjects/presentation/screens/subjects_list_screen.dart`

### Fix — har page mein Supabase query se real count lao:
```dart
// Students count
final count = await supabase
  .from('students')
  .select('id', const FetchOptions(count: CountOption.exact))
  .eq('school_id', schoolId)
  .eq('status', 'active')
  .isFilter('deleted_at', null);

// Sections count  
final sections = await supabase
  .from('sections')
  .select('id', const FetchOptions(count: CountOption.exact))
  .eq('school_id', schoolId)
  .isFilter('deleted_at', null);
```

---

## 🔴 TASK 4 — Students: Static Rakhna (Client baad mein dega)

- Students ka real data client baad mein dega
- Abhi ke liye DB mein jo 460 seed students hain wo UI mein dikhenge
- **Koi nayi student registration abhi nahi karni**
- Sirf read karna hai — `supabase_student_repository.dart` use karo

---

## 🔴 TASK 5 — Attendance: Teacher apne class ki attendance mark kare

### File: `lib/features/attendance/presentation/pages/mark_attendance_page.dart`
- Teacher sirf apni assigned class ke students dekhe
- Attendance `attendance` table mein save ho:
```sql
-- attendance table columns:
-- id, school_id, student_id, section_id, attendance_date, status, marked_by, remarks
```

### Fix:
```dart
await supabase.from('attendance').insert({
  'school_id': schoolId,
  'student_id': studentId,
  'section_id': sectionId,
  'attendance_date': date,
  'status': 'present' / 'absent',
  'marked_by': supabase.auth.currentUser!.id,
});
```

---

## 🔴 TASK 6 — Teacher ko Subject + Class Assign karna (Admin kare)

### File: `lib/features/teachers/presentation/pages/staff_subject_assignment_page.dart`
- Admin panel se teacher ko assign karo
- Table: `teacher_subject_assignments`
- Columns: `staff_id, subject_id, subject_name, class_id, class_name, curriculum_type`

---

## 📋 PROVIDER FIXES (Sabse Pehle Karo)

### `lib/features/students/presentation/controllers/student_providers.dart`
```dart
// WRONG (mock):
final studentRepositoryProvider = Provider((ref) => MockStudentRepository());

// CORRECT (supabase):
final studentRepositoryProvider = Provider((ref) => SupabaseStudentRepository(
  supabase: Supabase.instance.client,
));
```

### `lib/features/attendance/presentation/controllers/attendance_providers.dart`
```dart
// WRONG (mock):
final attendanceRepositoryProvider = Provider((ref) => InMemoryAttendanceRepository());

// CORRECT (supabase):
final attendanceRepositoryProvider = Provider((ref) => AttendanceRepositoryImpl(
  supabase: Supabase.instance.client,
));
```

---

## ⚡ PRIORITY ORDER

| Priority | Task | File |
|----------|------|------|
| 1st | Student provider → Supabase | student_providers.dart |
| 2nd | Attendance provider → Supabase | attendance_providers.dart |
| 3rd | Teacher dashboard real data | teacher_classes_page.dart |
| 4th | Admin dashboard real counts | students_overview_page.dart |
| 5th | Attendance marking → DB save | mark_attendance_page.dart |
| 6th | Subject assignment verify | staff_subject_assignment_page.dart |

---

## 🗄️ DB Structure (Reference)

| Table | Key Columns |
|-------|-------------|
| sections | id, school_id, name, class_name |
| students | id, school_id, section_id, full_name, roll_no, gender, status |
| subjects | id, school_id, name |
| staff | id, school_id, profile_id, full_name, post |
| teacher_subject_assignments | id, staff_id, subject_id, subject_name, class_id, class_name |
| attendance | id, school_id, student_id, section_id, attendance_date, status, marked_by |
| profiles | id, school_id, email, full_name, role |

