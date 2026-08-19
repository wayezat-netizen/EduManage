import 'package:fl_chart/fl_chart.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../dashboard/presentation/widgets/notification_bell.dart';
import '../../../notices/domain/entities/notice.dart';
import '../../../notices/presentation/controllers/notice_providers.dart';
import '../../../students/domain/entities/student.dart';
import '../../../students/presentation/controllers/student_providers.dart';
import '../../../teachers/domain/entities/teacher_assignment.dart';
import '../../../teachers/presentation/controllers/current_staff_provider.dart';
import '../../../teachers/presentation/controllers/staff_providers.dart';
import '../../../testing/domain/entities/test_submission.dart';
import '../../../testing/presentation/controllers/test_submission_providers.dart';
import '../../../exams/domain/entities/exam.dart';
import '../../../exams/presentation/controllers/leaderboard_providers.dart';
import '../../domain/entities/teacher_dashboard_summary.dart';
import '../../domain/entities/teacher_homework_item.dart';
import '../controllers/teacher_dashboard_controller.dart';
import '../controllers/teacher_homework_providers.dart';
import '../controllers/teacher_stats_providers.dart';

class TeacherDashboardPage extends ConsumerWidget {
  const TeacherDashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(teacherDashboardControllerProvider);
    final user = ref.watch(authControllerProvider).valueOrNull;
    final staffAsync = ref.watch(currentStaffProvider);
    final staffId = ref.watch(currentStaffIdProvider);
    final studentsAsync = ref.watch(studentsProvider);
    final stats = ref.watch(teacherTodayStatsProvider).valueOrNull ??
        TeacherTodayStats.empty;
    final assignments = staffId == null
        ? const <TeacherAssignment>[]
        : ref.watch(teacherAssignmentsProvider(staffId)).valueOrNull ??
            const <TeacherAssignment>[];

    final t = Theme.of(context).extension<AppTokens>()!;
    final fullName = user?.fullName ?? 'Monica Howard';
    final firstName = fullName.split(' ').first;

    return staffAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Padding(
        padding: const EdgeInsets.all(24),
        child: EmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Could not load your profile',
          message: error.toString(),
        ),
      ),
      data: (staff) {
        final post = staff?.post ?? 'Maths teacher';

        return summary.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Padding(
            padding: const EdgeInsets.all(24),
            child: EmptyState(
              icon: Icons.error_outline_rounded,
              title: 'Could not load your dashboard summary',
              message: error.toString(),
            ),
          ),
          data: (sum) {
            return studentsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => Padding(
                padding: const EdgeInsets.all(24),
                child: EmptyState(
                  icon: Icons.error_outline_rounded,
                  title: 'Could not load students',
                  message: error.toString(),
                ),
              ),
              data: (allStudents) {
                final myClassIds = sum.classes.map((c) => c.id).toSet();
                final myStudents = allStudents
                    .where((s) =>
                        myClassIds.contains(s.classId) && s.status == 'active')
                    .toList();

                final displayStudents = myStudents.isNotEmpty
                    ? myStudents
                    : allStudents.where((s) => s.status == 'active').toList();

                final classAverage = displayStudents.isEmpty
                    ? 0.0
                    : displayStudents
                            .map((s) => s.marksPercent ?? 0)
                            .reduce((a, b) => a + b) /
                        displayStudents.length;

                final submissionsAsync = ref.watch(teacherSubmissionsProvider);

                return Scaffold(
                  backgroundColor: t.bg2,
                  body: SafeArea(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final isWide = constraints.maxWidth >= 1040;

                        final header = _buildHeader(
                            context, ref, t, firstName, fullName);
                        final leftColumn = _buildLeftColumn(
                          context,
                          ref,
                          t,
                          sum,
                          displayStudents,
                          stats,
                          classAverage,
                          assignments,
                          submissionsAsync,
                          staffId,
                        );
                        final rightColumn = _buildRightColumn(
                          context,
                          ref,
                          t,
                          fullName,
                          post,
                          staff?.classTeacherOf,
                        );

                        return SingleChildScrollView(
                          physics: const ClampingScrollPhysics(),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 24, vertical: 20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              header,
                              const SizedBox(height: 20),
                              if (isWide)
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(child: leftColumn),
                                    const SizedBox(width: 16),
                                    SizedBox(width: 320, child: rightColumn),
                                  ],
                                )
                              else
                                Column(
                                  children: [
                                    rightColumn,
                                    const SizedBox(height: 16),
                                    leftColumn,
                                  ],
                                ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildHeader(BuildContext context, WidgetRef ref, AppTokens t,
      String firstName, String fullName) {
    final initials = fullName.trim().isEmpty
        ? 'M'
        : fullName
            .trim()
            .split(RegExp(r'\s+'))
            .take(2)
            .map((w) => w[0].toUpperCase())
            .join();

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: t.royal.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: t.royal.withValues(alpha: 0.12),
                  width: 1,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.sensors_rounded, color: t.royal, size: 15),
                  const SizedBox(width: 8),
                  Text(
                    'Good Morning, $firstName 👋',
                    style: TextStyle(
                      color: t.royal,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.1,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Here\'s what\'s happening in your classes today.',
              style: TextStyle(color: t.gray, fontSize: 13.5),
            ),
          ],
        ),
        Row(
          children: [
            const NotificationBell(),
            const SizedBox(width: 12),
            PopupMenuButton<String>(
              tooltip: 'Profile',
              offset: const Offset(0, 42),
              position: PopupMenuPosition.under,
              shape:
                  RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              onSelected: (v) {
                if (v == 'signout') {
                  ref.read(authControllerProvider.notifier).signOut();
                } else if (v == 'career') {
                  context.go('/teacher/pay');
                }
              },
              itemBuilder: (context) => const [
                PopupMenuItem(
                  value: 'career',
                  child: Row(
                    children: [
                      Icon(Icons.badge_rounded, size: 18),
                      SizedBox(width: 10),
                      Text('Salary & Career'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'signout',
                  child: Row(
                    children: [
                      Icon(Icons.logout_rounded, size: 18),
                      SizedBox(width: 10),
                      Text('Sign out'),
                    ],
                  ),
                ),
              ],
              child: Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: t.royal.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Text(
                  initials,
                  style: TextStyle(
                    color: t.royal,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ── LEFT COLUMN ──────────────────────────────────────────────────────────

  Widget _buildLeftColumn(
    BuildContext context,
    WidgetRef ref,
    AppTokens t,
    TeacherDashboardSummary sum,
    List<Student> displayStudents,
    TeacherTodayStats stats,
    double classAverage,
    List<TeacherAssignment> assignments,
    AsyncValue<List<TestSubmission>> submissionsAsync,
    String? staffId,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. 4 clickable stat cards
        _buildStatCards(context, t, sum, stats, classAverage),
        const SizedBox(height: 16),

        // 2. 4 clickable quick actions
        _buildQuickActions(context, ref, t),
        const SizedBox(height: 20),

        // 3. Purple Gradient Banner Card
        Container(
          height: 128,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [t.royal, t.royalHover, t.navyDeep],
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: t.royal.withValues(alpha: 0.25),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              Positioned(
                right: -20,
                bottom: -20,
                child: Opacity(
                  opacity: 0.08,
                  child: Container(
                    width: 160,
                    height: 160,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 30,
                top: -10,
                child: Opacity(
                  opacity: 0.05,
                  child: Container(
                    width: 100,
                    height: 100,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                child: Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            'Your students are doing great 60% students has completed the test.',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      flex: 1,
                      child: Container(
                        alignment: Alignment.centerRight,
                        child: Icon(
                          Icons.auto_stories_rounded,
                          size: 64,
                          color: Colors.white.withValues(alpha: 0.8),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // 4. Submitted Tests Table Card (real data)
        AppCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Submitted Tests',
                style: TextStyle(
                    color: t.text, fontSize: 15, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 14),
              submissionsAsync.when(
                loading: () => const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (e, _) => Text('Could not load submissions',
                    style: TextStyle(color: t.red, fontSize: 12)),
                data: (subs) {
                  if (subs.isEmpty) {
                    return Text('No tests submitted yet.',
                        style: TextStyle(color: t.gray, fontSize: 13));
                  }
                  return Column(
                    children: [
                      for (final s in subs.take(6))
                        _buildSubmissionRow(context, ref, t, s),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // 5. Bottom Row: Top Students & Groups
        LayoutBuilder(
          builder: (context, c) {
            final wide = c.maxWidth >= 600;
            final topStudents = _TopStudentsLeaderboardCard(staffId: staffId);
            final groups = _buildGroupsCard(t);

            if (wide) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: topStudents),
                  const SizedBox(width: 16),
                  Expanded(child: groups),
                ],
              );
            }
            return Column(
              children: [topStudents, const SizedBox(height: 16), groups],
            );
          },
        ),
        const SizedBox(height: 20),

        // 6. Class Performance — Final Exam graph (scoped to teacher's subjects)
        _buildPerformanceGraph(t, assignments, displayStudents),
      ],
    );
  }

  Widget _buildStatCards(
    BuildContext context,
    AppTokens t,
    TeacherDashboardSummary sum,
    TeacherTodayStats stats,
    double classAverage,
  ) {
    return StatCardGrid(
      children: [
        StatCard(
          label: 'Present Today',
          value: '${stats.presentToday}',
          icon: Icons.how_to_reg_rounded,
          tint: t.green,
          caption: '${stats.absentToday} absent today',
          onTap: () => context.go('/teacher/attendance'),
        ),
        StatCard(
          label: 'Classes Today',
          value: '${stats.classesToday}',
          icon: Icons.today_rounded,
          tint: t.royal,
          onTap: () => context.go('/teacher/timetable'),
        ),
        StatCard(
          label: 'Class Average',
          value: '${classAverage.toStringAsFixed(0)}%',
          icon: Icons.insights_rounded,
          tint: t.amber,
          onTap: () => context.go('/teacher/marks'),
        ),
        StatCard(
          label: 'Pending Marks',
          value: '${sum.pendingMarks}',
          icon: Icons.assignment_late_rounded,
          tint: t.red,
          onTap: () => context.go('/teacher/marks'),
        ),
      ],
    );
  }

  Widget _buildQuickActions(BuildContext context, WidgetRef ref, AppTokens t) {
    Widget action(IconData icon, String label, VoidCallback onTap) {
      return Expanded(
        child: AppCard(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
          onTap: onTap,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: t.royal, size: 22),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: t.text, fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      );
    }

    return Row(
      children: [
        action(Icons.checklist_rounded, 'Mark Attendance',
            () => context.go('/teacher/attendance')),
        const SizedBox(width: 12),
        action(Icons.edit_note_rounded, 'Enter Marks',
            () => context.go('/teacher/marks')),
        const SizedBox(width: 12),
        action(Icons.campaign_rounded, 'Post Notice',
            () => _showPostNoticeDialog(context, ref)),
        const SizedBox(width: 12),
        action(Icons.groups_2_rounded, 'View Students',
            () => context.go('/teacher/students')),
      ],
    );
  }

  Future<void> _showPostNoticeDialog(BuildContext context, WidgetRef ref) async {
    final titleCtrl = TextEditingController();
    final bodyCtrl = TextEditingController();

    await showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Post Notice'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleCtrl,
              decoration: const InputDecoration(labelText: 'Title'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: bodyCtrl,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Message'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              if (titleCtrl.text.trim().isEmpty) return;
              final ok = await guardedAction(
                dialogContext,
                () => ref.read(noticesControllerProvider.notifier).addNotice(
                      title: titleCtrl.text.trim(),
                      body: bodyCtrl.text.trim(),
                      audience: 'students',
                    ),
                failureMessage: 'Could not post the notice',
              );
              if (ok && dialogContext.mounted) Navigator.pop(dialogContext);
            },
            child: const Text('Post'),
          ),
        ],
      ),
    );
    // Dialog-scoped controllers: owned here, disposed here once the route is
    // gone. Without this each open leaked a pair.
    titleCtrl.dispose();
    bodyCtrl.dispose();
  }

  Widget _buildPerformanceGraph(
    AppTokens t,
    List<TeacherAssignment> assignments,
    List<Student> displayStudents,
  ) {
    final byClass = <String, List<double>>{};
    for (final s in displayStudents) {
      final classId = s.classId;
      if (classId == null) continue;
      (byClass[classId] ??= []).add(s.marksPercent ?? 0);
    }

    final subjectByClass = <String, String>{};
    for (final a in assignments) {
      subjectByClass.putIfAbsent(
          a.classId.split('|').first, () => a.subjectName);
    }

    final bars = <String, double>{};
    byClass.forEach((classId, marks) {
      final subject = subjectByClass[classId] ?? classId;
      final avg = marks.isEmpty
          ? 0.0
          : marks.reduce((a, b) => a + b) / marks.length;
      bars[subject] = avg;
    });

    final entries = bars.entries.toList();

    return AppCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Class Performance — Final Exam',
            style: TextStyle(
                color: t.text, fontSize: 15, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            'Average score by subject you teach.',
            style: TextStyle(color: t.gray, fontSize: 12),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 220,
            child: entries.isEmpty
                ? Center(
                    child: Text('No exam data yet',
                        style: TextStyle(color: t.gray, fontSize: 13)))
                : BarChart(
                    BarChartData(
                      maxY: 100,
                      gridData: FlGridData(
                        drawVerticalLine: false,
                        getDrawingHorizontalLine: (_) =>
                            FlLine(color: t.border, strokeWidth: 1),
                      ),
                      borderData: FlBorderData(show: false),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false)),
                        rightTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false)),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                              showTitles: true, reservedSize: 30, interval: 25),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 32,
                            getTitlesWidget: (value, meta) {
                              final i = value.toInt();
                              if (i < 0 || i >= entries.length) {
                                return const SizedBox.shrink();
                              }
                              return Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text(
                                  entries[i].key,
                                  style:
                                      TextStyle(color: t.grayLt, fontSize: 10),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      barGroups: [
                        for (var i = 0; i < entries.length; i++)
                          BarChartGroupData(x: i, barRods: [
                            BarChartRodData(
                              toY: entries[i].value,
                              color: t.royal,
                              width: 22,
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ]),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubmissionRow(
      BuildContext context, WidgetRef ref, AppTokens t, TestSubmission s) {
    final statusColor = s.status == 'graded' ? t.green : t.amber;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Avatar.forName(s.studentName, size: 24),
          const SizedBox(width: 8),
          Expanded(
            flex: 2,
            child: Text(
              s.studentName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  color: t.text, fontSize: 12.5, fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              '${s.submittedAt.day}/${s.submittedAt.month}/${s.submittedAt.year}',
              style: TextStyle(color: t.gray, fontSize: 12),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              s.status == 'graded'
                  ? '${s.marksObtained?.toStringAsFixed(0)}/${s.maxMarks.toStringAsFixed(0)}'
                  : 'Submitted',
              style: TextStyle(
                  color: statusColor, fontSize: 10, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: 8),
          InkWell(
            onTap: () => _downloadSubmission(context, s),
            child: Icon(Icons.download_rounded, size: 16, color: t.grayLt),
          ),
          const SizedBox(width: 8),
          InkWell(
            onTap: () => _gradeDialog(context, ref, s),
            child: Icon(Icons.visibility_rounded, size: 16, color: t.grayLt),
          ),
        ],
      ),
    );
  }

  Future<void> _downloadSubmission(
      BuildContext context, TestSubmission s) async {
    if (s.fileBytes == null) {
      AppSnackbar.info(context, 'No file attached to this submission.');
      return;
    }
    try {
      final path = await FilePicker.platform.saveFile(
        dialogTitle: 'Save test file',
        fileName: s.fileName,
        bytes: s.fileBytes,
      );
      if (context.mounted && path != null) {
        AppSnackbar.info(context, 'Saved to $path');
      }
    } catch (e) {
      if (context.mounted) {
        AppSnackbar.info(context, 'Could not save file: $e');
      }
    }
  }

  Future<void> _gradeDialog(
      BuildContext context, WidgetRef ref, TestSubmission s) async {
    final marksCtrl =
        TextEditingController(text: s.marksObtained?.toStringAsFixed(0) ?? '');
    final remarksCtrl = TextEditingController(text: s.remarks ?? '');

    await showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Grade — ${s.studentName}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('File: ${s.fileName}',
                style: const TextStyle(fontSize: 12)),
            const SizedBox(height: 12),
            TextField(
              controller: marksCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                  labelText:
                      'Marks obtained (out of ${s.maxMarks.toStringAsFixed(0)})'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: remarksCtrl,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Remarks'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final marks = double.tryParse(marksCtrl.text.trim());
              if (marks == null) return;
              final ok = await guardedAction(
                dialogContext,
                () => ref
                    .read(testSubmissionControllerProvider.notifier)
                    .gradeTest(
                      submissionId: s.id,
                      studentId: s.studentId,
                      marksObtained: marks,
                      remarks: remarksCtrl.text.trim(),
                    ),
                failureMessage: 'Could not save the grade',
              );
              if (ok && dialogContext.mounted) Navigator.pop(dialogContext);
            },
            child: const Text('Save Grade'),
          ),
        ],
      ),
    );
    marksCtrl.dispose();
    remarksCtrl.dispose();
  }

  Widget _buildGroupsCard(AppTokens t) {
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Groups',
                style: TextStyle(
                    color: t.text, fontSize: 13.5, fontWeight: FontWeight.w700),
              ),
              Text('View All',
                  style: TextStyle(
                      color: t.royal, fontSize: 11.5, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 12),
          _buildGroupRow(t, "Teacher's Group",
              "Wade Warren: i'm facing issues in downladdin..",
              badge: '3+'),
          const SizedBox(height: 10),
          _buildGroupRow(t, 'Class 5th', 'You: Lesson 05'),
          const SizedBox(height: 10),
          _buildGroupRow(t, 'Class 6th', 'You: Lesson 10'),
        ],
      ),
    );
  }

  Widget _buildGroupRow(AppTokens t, String title, String snippet,
      {String? badge}) {
    return Row(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: t.royal.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Icon(Icons.groups_rounded, color: t.royal, size: 14),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    color: t.text, fontSize: 12.5, fontWeight: FontWeight.w600),
              ),
              Text(
                snippet,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: t.gray, fontSize: 11),
              ),
            ],
          ),
        ),
        if (badge != null) ...[
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration:
                BoxDecoration(color: t.royal, borderRadius: BorderRadius.circular(10)),
            child: Text(
              badge,
              style: const TextStyle(
                  color: Colors.white, fontSize: 9, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ],
    );
  }

  // ── RIGHT COLUMN ─────────────────────────────────────────────────────────

  Widget _buildRightColumn(BuildContext context, WidgetRef ref, AppTokens t,
      String name, String post, String? classTeacherOf) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Avatar.forName(name, size: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color: t.text, fontSize: 14, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      post,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: t.gray, fontSize: 11.5),
                    ),
                    if (classTeacherOf != null &&
                        classTeacherOf.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: t.royal.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          'Class Teacher of $classTeacherOf',
                          style: TextStyle(
                              color: t.royal,
                              fontSize: 10,
                              fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: t.green.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                        width: 6,
                        height: 6,
                        decoration:
                            BoxDecoration(color: t.green, shape: BoxShape.circle)),
                    const SizedBox(width: 4),
                    Text('online',
                        style: TextStyle(
                            color: t.green, fontSize: 10, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const _DashboardCalendarCard(),
        const SizedBox(height: 16),
        _buildTimelineCard(context, ref, t),
      ],
    );
  }

  Widget _buildTimelineCard(BuildContext context, WidgetRef ref, AppTokens t) {
    final noticesAsync = ref.watch(noticesControllerProvider);
    final homeworkAsync = ref.watch(teacherHomeworkControllerProvider);

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Timeline',
            style: TextStyle(color: t.text, fontSize: 14, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 14),
          noticesAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => Text('Could not load notices',
                style: TextStyle(color: t.red, fontSize: 12)),
            data: (notices) {
              return homeworkAsync.when(
                loading: () => const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (e, _) => Text('Could not load homework',
                    style: TextStyle(color: t.red, fontSize: 12)),
                data: (homework) {
                  final relevantNotices = notices
                      .where((n) => n.audience == 'all' || n.audience == 'teachers')
                      .toList()
                    ..sort((a, b) => b.publishedAt.compareTo(a.publishedAt));
                  final sortedHomework = [...homework]
                    ..sort((a, b) => a.dueDate.compareTo(b.dueDate));

                  if (relevantNotices.isEmpty && sortedHomework.isEmpty) {
                    return Text('Nothing scheduled right now.',
                        style: TextStyle(color: t.gray, fontSize: 12));
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final n in relevantNotices.take(3)) ...[
                        _buildNoticeRow(t, n),
                        const Divider(height: 20),
                      ],
                      for (var i = 0; i < sortedHomework.length; i++) ...[
                        _buildHomeworkRow(context, ref, t, sortedHomework[i]),
                        if (i != sortedHomework.length - 1)
                          const Divider(height: 20),
                      ],
                    ],
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildNoticeRow(AppTokens t, Notice n) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 4,
          height: 34,
          decoration:
              BoxDecoration(color: t.violet, borderRadius: BorderRadius.circular(2)),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.campaign_rounded, size: 13, color: t.violet),
                  const SizedBox(width: 4),
                  Text('Notice',
                      style: TextStyle(
                          color: t.violet, fontSize: 10, fontWeight: FontWeight.w700)),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                n.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    color: t.text, fontSize: 12.5, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 2),
              Text(
                '${n.publishedAt.day}/${n.publishedAt.month}/${n.publishedAt.year}',
                style: TextStyle(color: t.gray, fontSize: 11),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildHomeworkRow(
      BuildContext context, WidgetRef ref, AppTokens t, TeacherHomeworkItem h) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 4,
          height: 44,
          decoration: BoxDecoration(
            color: h.done ? t.green : t.amber,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.menu_book_rounded, size: 13, color: t.amber),
                  const SizedBox(width: 4),
                  Text('Homework',
                      style: TextStyle(
                          color: t.amber, fontSize: 10, fontWeight: FontWeight.w700)),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                h.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    color: t.text, fontSize: 12.5, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 2),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${h.className} · ${h.dueDate.day}/${h.dueDate.month}',
                    style: TextStyle(color: t.gray, fontSize: 11),
                  ),
                  Text(h.dueTime,
                      style: TextStyle(
                          color: t.royal, fontSize: 11, fontWeight: FontWeight.w600)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Column(
          children: [
            InkWell(
              onTap: () => _editHomeworkDialog(context, ref, h),
              child: Icon(Icons.edit_outlined, size: 16, color: t.grayLt),
            ),
            const SizedBox(height: 10),
            InkWell(
              onTap: () =>
                  ref.read(teacherHomeworkControllerProvider.notifier).toggleDone(h.id),
              child: Icon(
                h.done
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                size: 18,
                color: h.done ? t.green : t.grayLt,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _editHomeworkDialog(
      BuildContext context, WidgetRef ref, TeacherHomeworkItem h) async {
    final titleCtrl = TextEditingController(text: h.title);
    final timeCtrl = TextEditingController(text: h.dueTime);
    DateTime selectedDate = h.dueDate;

    await showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setState) => AlertDialog(
          title: const Text('Edit Homework'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(labelText: 'Title'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: timeCtrl,
                decoration:
                    const InputDecoration(labelText: 'Due time (e.g. 10:00 AM)'),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                      child: Text(
                          'Due: ${selectedDate.day}/${selectedDate.month}/${selectedDate.year}')),
                  TextButton(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: dialogContext,
                        initialDate: selectedDate,
                        firstDate: DateTime.now().subtract(const Duration(days: 30)),
                        lastDate: DateTime.now().add(const Duration(days: 365)),
                      );
                      if (picked != null) setState(() => selectedDate = picked);
                    },
                    child: const Text('Change'),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                ref.read(teacherHomeworkControllerProvider.notifier).edit(
                      h.id,
                      title: titleCtrl.text.trim().isEmpty
                          ? null
                          : titleCtrl.text.trim(),
                      dueDate: selectedDate,
                      dueTime:
                          timeCtrl.text.trim().isEmpty ? null : timeCtrl.text.trim(),
                    );
                Navigator.pop(dialogContext);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    titleCtrl.dispose();
    timeCtrl.dispose();
  }
}

class _DashboardCalendarCard extends StatefulWidget {
  const _DashboardCalendarCard();

  @override
  State<_DashboardCalendarCard> createState() => _DashboardCalendarCardState();
}

class _DashboardCalendarCardState extends State<_DashboardCalendarCard> {
  static const _dow = ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su'];
  static const _days = [
    [1, 2, 3, 4, 5, 6, 7],
    [8, 9, 10, 11, 12, 13, 14],
    [15, 16, 17, 18, 19, 20, 21],
    [22, 23, 24, 25, 26, 27, 28],
    [29, 30, 31, 1, 2, 3, 4]
  ];
  int _selectedDay = 18;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'December 2021',
                style: TextStyle(
                    color: t.text, fontSize: 12.5, fontWeight: FontWeight.w700),
              ),
              Row(
                children: [
                  Icon(Icons.chevron_left_rounded, size: 16, color: t.gray),
                  const SizedBox(width: 8),
                  Icon(Icons.chevron_right_rounded, size: 16, color: t.gray),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final d in _dow)
                Expanded(
                  child: Center(
                    child: Text(d,
                        style: TextStyle(
                            color: t.gray, fontSize: 10, fontWeight: FontWeight.w700)),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          for (var r = 0; r < _days.length; r++) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (var c = 0; c < 7; c++)
                  Expanded(
                    child: Builder(
                      builder: (context) {
                        final day = _days[r][c];
                        final isMuted = (r == 4 && day < 10);
                        final isSelected = day == _selectedDay && !isMuted;

                        return InkWell(
                          onTap:
                              isMuted ? null : () => setState(() => _selectedDay = day),
                          child: Container(
                            height: 28,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: isSelected ? t.royal : Colors.transparent,
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              '$day',
                              style: TextStyle(
                                color: isSelected
                                    ? Colors.white
                                    : (isMuted ? t.grayLt : t.text),
                                fontSize: 11,
                                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 4),
        ],
      ),
    );
  }
}

/// Real "Top Students" leaderboard for the exams-based ranking (replaces the
/// old static-data card). Lets the teacher pick which of their classes' exams
/// to rank by via a dropdown, then shows the top 5 by percentage.
class _TopStudentsLeaderboardCard extends ConsumerStatefulWidget {
  const _TopStudentsLeaderboardCard({required this.staffId});

  final String? staffId;

  @override
  ConsumerState<_TopStudentsLeaderboardCard> createState() =>
      _TopStudentsLeaderboardCardState();
}

class _TopStudentsLeaderboardCardState
    extends ConsumerState<_TopStudentsLeaderboardCard> {
  Exam? _selectedExam;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final staffId = widget.staffId;

    if (staffId == null) {
      return AppCard(
        padding: const EdgeInsets.all(16),
        child: Text(
          'Top Students',
          style: TextStyle(
              color: t.text, fontSize: 13.5, fontWeight: FontWeight.w700),
        ),
      );
    }

    final examsAsync = ref.watch(teacherClassExamsProvider(staffId));

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Top Students',
                style: TextStyle(
                    color: t.text, fontSize: 13.5, fontWeight: FontWeight.w700),
              ),
              examsAsync.maybeWhen(
                data: (exams) {
                  if (exams.isEmpty) return const SizedBox.shrink();
                  _selectedExam ??= exams.first;
                  final currentId = exams
                          .any((e) => e.id == _selectedExam?.id)
                      ? _selectedExam!.id
                      : exams.first.id;
                  return DropdownButton<String>(
                    value: currentId,
                    underline: const SizedBox.shrink(),
                    isDense: true,
                    style: TextStyle(
                        color: t.gray, fontSize: 11, fontWeight: FontWeight.w600),
                    items: [
                      for (final e in exams)
                        DropdownMenuItem(
                          value: e.id,
                          child: Text(
                            '${e.className} · ${e.termName}',
                            style: const TextStyle(fontSize: 11),
                          ),
                        ),
                    ],
                    onChanged: (id) {
                      setState(() {
                        _selectedExam = exams.firstWhere((e) => e.id == id);
                      });
                    },
                  );
                },
                orElse: () => const SizedBox.shrink(),
              ),
            ],
          ),
          const SizedBox(height: 12),
          examsAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => Text('Could not load exams',
                style: TextStyle(color: t.red, fontSize: 12)),
            data: (exams) {
              if (exams.isEmpty) {
                return Text(
                  'No exams found for your classes yet.',
                  style: TextStyle(color: t.gray, fontSize: 12.5),
                );
              }
              final exam = _selectedExam ?? exams.first;
              final leaderboardAsync =
                  ref.watch(examLeaderboardProvider(exam));
              return leaderboardAsync.when(
                loading: () => const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (e, _) => Text('Could not load results',
                    style: TextStyle(color: t.red, fontSize: 12)),
                data: (entries) {
                  if (entries.isEmpty) {
                    return Text(
                      'No marks entered for this exam yet.',
                      style: TextStyle(color: t.gray, fontSize: 12.5),
                    );
                  }
                  final top = entries.take(5).toList();
                  return Column(
                    children: [
                      for (var i = 0; i < top.length; i++) ...[
                        if (i > 0) const SizedBox(height: 10),
                        _buildLeaderboardRow(t, top[i]),
                      ],
                    ],
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildLeaderboardRow(AppTokens t, LeaderboardEntry entry) {
    return Row(
      children: [
        SizedBox(
          width: 22,
          child: Text(
            '#${entry.rank}',
            style: TextStyle(
                color: t.gray, fontSize: 11, fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(width: 6),
        Avatar.forName(entry.result.studentName, size: 28),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                entry.result.studentName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    color: t.text, fontSize: 12.5, fontWeight: FontWeight.w600),
              ),
              Text(
                '${entry.result.percentage.toStringAsFixed(0)}% · Grade ${entry.result.grade}',
                style: TextStyle(color: t.gray, fontSize: 11),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
