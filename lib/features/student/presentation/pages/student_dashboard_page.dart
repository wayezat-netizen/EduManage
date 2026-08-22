import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/money_format.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../students/domain/entities/student.dart';
import '../../../subjects/data/subject_model.dart';
import '../../../subjects/data/subjects_repository.dart';
import '../../../testing/domain/entities/test_submission.dart';
import '../../../testing/presentation/controllers/test_submission_providers.dart';
import '../../domain/entities/student_dashboard_summary.dart';
import '../controllers/student_providers.dart';

class StudentDashboardPage extends ConsumerWidget {
  const StudentDashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final studentAsync = ref.watch(currentStudentProvider);
    // Only the subjects this student's class actually takes — the school-wide
    // catalogue listed every subject the school teaches on every student's page.
    final subjectsAsync = ref.watch(
      subjectsForClassProvider(studentAsync.valueOrNull?.classId ?? ''),
    );
    final summary = ref.watch(studentDashboardControllerProvider);

    return studentAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Padding(
        padding: const EdgeInsets.all(24),
        child: EmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Could not load your profile',
          message: error.toString(),
        ),
      ),
      data: (student) {
        return subjectsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Padding(
            padding: const EdgeInsets.all(24),
            child: EmptyState(
              icon: Icons.error_outline_rounded,
              title: 'Could not load subjects',
              message: error.toString(),
            ),
          ),
          data: (allSubjects) {
            return summary.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => Padding(
                padding: const EdgeInsets.all(24),
                child: EmptyState(
                  icon: Icons.error_outline_rounded,
                  title: 'Could not load your dashboard',
                  message: error is Failure ? error.message : error.toString(),
                  action: FilledButton(
                    onPressed: () => ref.invalidate(studentDashboardControllerProvider),
                    child: const Text('Retry'),
                  ),
                ),
              ),
              data: (s) {
                final mySubjects = allSubjects
                    .where((sub) => sub.classId == student?.classId)
                    .toList();

                return _SummaryView(
                  summary: s,
                  student: student,
                  subjects: mySubjects,
                );
              },
            );
          },
        );
      },
    );
  }
}

class _SummaryView extends ConsumerWidget {
  const _SummaryView({
    required this.summary,
    required this.student,
    required this.subjects,
  });

  final StudentDashboardSummary summary;
  final Student? student;
  final List<SubjectModel> subjects;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).extension<AppTokens>()!;

    String fmtDate(DateTime? dt) {
      if (dt == null) return '';
      final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
    }

    final tableCardContent = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (summary.nextClass != null) ...[
          _NextClassCard(nextClass: summary.nextClass!),
          const SizedBox(height: 16),
        ],
        if (student != null) ...[
          _Section(
            'My Profile Information',
            Icons.person_outline_rounded,
            [
              _KV('Full Name', student!.fullName),
              _KV('Roll Number', student!.rollNumber),
              _KV('Class & Section', student!.className),
              _KV('Registration Number', student!.registrationNumber),
              _KV('Gender', student!.gender),
              _KV('Nationality', student!.nationality),
              _KV('Date of Birth', fmtDate(student!.dateOfBirth)),
              _KV('Father\'s Name', student!.fatherName),
              _KV('Mother\'s Name', student!.motherName),
              _KV('Guardian Phone', student!.guardianPhone),
              _KV('Status', student!.status.toUpperCase()),
            ],
          ),
          const SizedBox(height: 16),
        ],
        _Section(
          'My Subjects & Teachers',
          Icons.menu_book_rounded,
          [
            for (final sub in subjects)
              _KV(sub.name, sub.teacherName ?? '— Not Assigned —'),
          ],
        ),
        const SizedBox(height: 16),
        _TestUploadSection(student: student, subjects: subjects),
      ],
    );

    return DashboardShell(
      greeting: 'Hello, ${student?.fullName ?? "Student"}',
      subtitle: 'Here is your day at a glance.',
      kpis: [
        StatCard(
          label: 'My Attendance',
          value: '${(summary.attendancePct * 100).round()}%',
          icon: Icons.event_available_rounded,
          tint: t.green,
        ),
        StatCard(
          label: 'Fees Due',
          // Was 'Rs ${x.round()}' — no thousands separators, so a big balance
          // read as one long digit run and disagreed with every other screen.
          value: summary.hasDues ? formatPkr(summary.feesDue) : 'Cleared',
          icon: Icons.payments_rounded,
          tint: summary.hasDues ? t.red : t.green,
        ),
        StatCard(
          label: 'Unread Notices',
          value: summary.unreadNotices.toString(),
          icon: Icons.campaign_rounded,
          tint: t.royal,
        ),
        StatCard(
          label: 'Classes Today',
          value: summary.classesToday.toString(),
          icon: Icons.schedule_rounded,
          tint: t.royal,
        ),
        StatCard(
          label: 'My Performance',
          value: 'View report',
          icon: Icons.insights_rounded,
          tint: t.royal,
          caption: 'Monthly and term progress',
          onTap: () => context.go('/student/reportcard'),
        ),
      ],
      tableCard: tableCardContent,
    );
  }
}

class _NextClassCard extends StatelessWidget {
  const _NextClassCard({required this.nextClass});

  final String nextClass;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return AppCard(
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: t.royal.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(t.radiusSm),
            ),
            child: Icon(Icons.play_circle_rounded, color: t.royal),
          ),
          const SizedBox(width: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Next class', style: TextStyle(color: t.gray, fontSize: 12)),
              Text(
                nextClass,
                style: TextStyle(color: t.text, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.title, this.icon, this.pairs);

  final String title;
  final IconData icon;
  final List<_KV> pairs;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: t.royal),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: t.text,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 900
                  ? 3
                  : constraints.maxWidth >= 560
                      ? 2
                      : 1;
              const gap = 24.0;
              final width =
                  (constraints.maxWidth - gap * (columns - 1)) / columns;
              return Wrap(
                spacing: gap,
                runSpacing: 14,
                children: [
                  for (final p in pairs) SizedBox(width: width, child: p),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _KV extends StatelessWidget {
  const _KV(this.label, this.value);

  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final empty = value == null || value!.trim().isEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: TextStyle(fontSize: 12, color: t.gray)),
        const SizedBox(height: 3),
        Text(
          empty ? '—' : value!.trim(),
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w500,
            color: empty ? t.grayLt : t.text,
          ),
        ),
      ],
    );
  }
}

class _TestUploadSection extends ConsumerStatefulWidget {
  const _TestUploadSection({required this.student, required this.subjects});

  final Student? student;
  final List<SubjectModel> subjects;

  @override
  ConsumerState<_TestUploadSection> createState() => _TestUploadSectionState();
}

class _TestUploadSectionState extends ConsumerState<_TestUploadSection> {
  String? _selectedSubject;
  bool _uploading = false;

  Future<void> _pickAndUpload() async {
    final student = widget.student;
    if (student == null) return;
    if (_selectedSubject == null) {
      AppSnackbar.info(context, 'Select a subject first.');
      return;
    }

    final FilePickerResult? result;
    try {
      result = await FilePicker.platform.pickFiles(withData: true);
    } catch (e) {
      if (mounted) AppSnackbar.error(context, 'Could not open the file picker: $e');
      return;
    }
    if (result == null || result.files.isEmpty) return;
    final file = result.files.first;

    setState(() => _uploading = true);
    try {
      await ref.read(testSubmissionControllerProvider.notifier).submitTest(
            studentId: student.id,
            studentName: student.fullName,
            // Test submissions are scoped to the roster section, matching
            // teacher_subject_assignments and the RLS policy.
            classId: student.sectionId ?? student.classId ?? '',
            className: student.sectionName ?? student.className ?? '',
            subjectName: _selectedSubject!,
            fileName: file.name,
            fileBytes: file.bytes,
          );
    } catch (e) {
      // Without this the spinner never stopped and the student was told the
      // test had uploaded when nothing had been stored.
      if (mounted) {
        setState(() => _uploading = false);
        AppSnackbar.error(context, 'Upload failed: $e');
      }
      return;
    }
    if (mounted) {
      setState(() => _uploading = false);
      AppSnackbar.info(context, 'Test uploaded: ${file.name}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final student = widget.student;
    final submissionsAsync = student == null
        ? const AsyncValue<List<TestSubmission>>.data([])
        : ref.watch(studentSubmissionsProvider(student.id));

    return AppCard(
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.upload_file_rounded, size: 18, color: t.royal),
              const SizedBox(width: 10),
              Text(
                'Submit a Test',
                style: TextStyle(
                    fontSize: 14.5, fontWeight: FontWeight.w700, color: t.text),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _selectedSubject,
                  decoration: const InputDecoration(labelText: 'Subject'),
                  items: [
                    for (final sub in widget.subjects)
                      DropdownMenuItem(value: sub.name, child: Text(sub.name)),
                  ],
                  onChanged: (v) => setState(() => _selectedSubject = v),
                ),
              ),
              const SizedBox(width: 12),
              FilledButton.icon(
                onPressed: _uploading ? null : _pickAndUpload,
                icon: _uploading
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.attach_file_rounded, size: 16),
                label: const Text('Choose File'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text('My Submissions',
              style: TextStyle(
                  color: t.text, fontSize: 13, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          submissionsAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => Text('Could not load submissions',
                style: TextStyle(color: t.red, fontSize: 12)),
            data: (subs) {
              if (subs.isEmpty) {
                return Text('No submissions yet.',
                    style: TextStyle(color: t.gray, fontSize: 12));
              }
              return Column(
                children: [
                  for (final s in subs) _SubmissionTile(s: s),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _SubmissionTile extends StatelessWidget {
  const _SubmissionTile({required this.s});

  final TestSubmission s;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final graded = s.status == 'graded';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            graded ? Icons.check_circle_rounded : Icons.hourglass_top_rounded,
            size: 16,
            color: graded ? t.green : t.amber,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${s.subjectName} — ${s.fileName}',
                    style: TextStyle(
                        color: t.text, fontSize: 12.5, fontWeight: FontWeight.w600)),
                if (graded) ...[
                  const SizedBox(height: 2),
                  Text(
                    'Marks: ${s.marksObtained?.toStringAsFixed(0)}/${s.maxMarks.toStringAsFixed(0)}',
                    style: TextStyle(
                        color: t.royal, fontSize: 11, fontWeight: FontWeight.w600),
                  ),
                  if (s.remarks != null && s.remarks!.isNotEmpty)
                    Text('Remarks: ${s.remarks}',
                        style: TextStyle(color: t.gray, fontSize: 11)),
                ] else
                  Text('Awaiting grading',
                      style: TextStyle(color: t.gray, fontSize: 11)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
