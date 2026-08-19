import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../attendance/data/repositories/mock/mock_attendance_data.dart' as roster;
import '../../domain/entities/student.dart';
import '../controllers/student_providers.dart';
import 'student_detail_page.dart';

class ClassSectionStudentDirectoryPage extends ConsumerStatefulWidget {
  const ClassSectionStudentDirectoryPage({super.key});

  @override
  ConsumerState<ClassSectionStudentDirectoryPage> createState() =>
      _ClassSectionStudentDirectoryPageState();
}

class _ClassSectionStudentDirectoryPageState
    extends ConsumerState<ClassSectionStudentDirectoryPage> {
  String? _selectedClassId = 'g-class-6';
  String? _selectedCategory; // null = All, 'junior', 'middle', 'board', 'cambridge'
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showStudentQuickSheet(BuildContext context, Student student, AppTokens t) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _StudentQuickDetailSheet(student: student),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final studentsAsync = ref.watch(studentsProvider);

    final classes = roster.seedClasses;
    final currentClass = _selectedClassId != null
        ? classes.firstWhere((c) => c.id == _selectedClassId, orElse: () => classes.first)
        : null;

    return PageScaffold(
      title: 'Student Directory',
      subtitle: 'Organized by Class and Section with fast access and minimal scrolling.',
      icon: Icons.groups_rounded,
      child: AsyncView<List<Student>>(
        value: studentsAsync,
        refresh: studentsProvider,
        builder: (allStudents) {
          String getCurriculumLabel(String? type) {
            return switch (type) {
              'junior' => 'Junior',
              'middle' => 'Middle',
              'board' => 'Board / SSC',
              'cambridge' => 'Junior Cambridge',
              _ => 'General',
            };
          }

          // Filter students by selected class, category, and search query
          List<Student> filtered = allStudents;

          if (_selectedClassId != null) {
            filtered = filtered.where((s) => s.classId == _selectedClassId || s.className == currentClass?.name).toList();
            if (filtered.isEmpty) {
              final rosterMap = roster.seedRosters();
              final seedList = rosterMap[_selectedClassId] ?? [];
              filtered = seedList
                  .map(
                    (r) => Student(
                      id: r.studentId,
                      fullName: r.studentName,
                      rollNumber: r.rollNo,
                      classId: _selectedClassId,
                      className: currentClass?.name ?? 'Class',
                      fatherName: null,
                      guardianPhone: null,
                      registrationNumber: 'REG-2026-${r.rollNo.padLeft(3, '0')}',
                      status: 'approved',
                    ),
                  )
                  .toList();
            }
          } else if (_selectedCategory != null) {
            final categoryClassIds = classes.where((c) => c.curriculumType == _selectedCategory).map((c) => c.id).toSet();
            final categoryClassNames = classes.where((c) => c.curriculumType == _selectedCategory).map((c) => c.name).toSet();
            filtered = filtered.where((s) => categoryClassIds.contains(s.classId) || categoryClassNames.contains(s.className)).toList();
          }

          if (_searchQuery.trim().isNotEmpty) {
            final q = _searchQuery.trim().toLowerCase();
            filtered = filtered.where((s) {
              final nameMatch = s.fullName.toLowerCase().contains(q);
              final rollMatch = (s.rollNumber ?? '').toLowerCase().contains(q);
              final regMatch = (s.registrationNumber ?? '').toLowerCase().contains(q);
              return nameMatch || rollMatch || regMatch;
            }).toList();
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top Class & Section selector chips bar organized by Curriculum to reduce scrolling
              AppCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.class_rounded, color: t.royal, size: 18),
                        const SizedBox(width: 8),
                        Text(
                          'Select Class & Section',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: t.text,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '${classes.length} Sections',
                          style: TextStyle(fontSize: 12, color: t.gray),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    // Curriculum category selector
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          ChoiceChip(
                            label: const Text('All Curriculums'),
                            selected: _selectedCategory == null,
                            selectedColor: t.royal.withValues(alpha: 0.15),
                            labelStyle: TextStyle(
                              color: _selectedCategory == null ? t.royal : t.text,
                              fontWeight: _selectedCategory == null ? FontWeight.bold : FontWeight.normal,
                            ),
                            onSelected: (selected) {
                              if (selected) {
                                setState(() {
                                  _selectedCategory = null;
                                  _selectedClassId = null;
                                });
                              }
                            },
                          ),
                          const SizedBox(width: 8),
                          for (final cat in ['junior', 'middle', 'board', 'cambridge']) ...[
                            ChoiceChip(
                              label: Text(getCurriculumLabel(cat)),
                              selected: _selectedCategory == cat,
                              selectedColor: t.royal.withValues(alpha: 0.15),
                              labelStyle: TextStyle(
                                color: _selectedCategory == cat ? t.royal : t.text,
                                fontWeight: _selectedCategory == cat ? FontWeight.bold : FontWeight.normal,
                              ),
                              onSelected: (selected) {
                                if (selected) {
                                  setState(() {
                                    _selectedCategory = cat;
                                    final catClasses = classes.where((c) => c.curriculumType == cat).toList();
                                    _selectedClassId = catClasses.isNotEmpty ? catClasses.first.id : null;
                                  });
                                }
                              },
                            ),
                            const SizedBox(width: 8),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    // Section selector for current category
                    const Divider(height: 1),
                    const SizedBox(height: 12),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          ChoiceChip(
                            label: const Text('All Sections'),
                            selected: _selectedClassId == null,
                            onSelected: (selected) {
                              if (selected) setState(() => _selectedClassId = null);
                            },
                          ),
                          const SizedBox(width: 8),
                          for (final cls in (_selectedCategory == null ? classes : classes.where((c) => c.curriculumType == _selectedCategory))) ...[
                            ChoiceChip(
                              label: Text('${cls.name} (${cls.studentCount})'),
                              selected: _selectedClassId == cls.id,
                              selectedColor: t.royal.withValues(alpha: 0.15),
                              labelStyle: TextStyle(
                                color: _selectedClassId == cls.id ? t.royal : t.text,
                                fontWeight: _selectedClassId == cls.id ? FontWeight.bold : FontWeight.normal,
                              ),
                              onSelected: (selected) {
                                if (selected) setState(() => _selectedClassId = cls.id);
                              },
                            ),
                            const SizedBox(width: 8),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Search bar & count
              Row(
                children: [
                  Expanded(
                    child: AppTextField(
                      label: 'Search Student',
                      controller: _searchController,
                      hintText: 'Quick search student by name, roll no, or registration ID...',
                      onChanged: (v) => setState(() => _searchQuery = v),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Chip(
                    avatar: const Icon(Icons.person_rounded, size: 16),
                    label: Text('${filtered.length} Students'),
                    backgroundColor: t.surface,
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Student roster compact grid (minimal vertical scrolling)
              if (filtered.isEmpty)
                const EmptyState(
                  icon: Icons.person_off_rounded,
                  title: 'No students found',
                  message: 'No student records match the selected section and search criteria.',
                )
              else
                LayoutBuilder(
                  builder: (context, constraints) {
                    final crossCount = constraints.maxWidth > 900 ? 3 : (constraints.maxWidth > 600 ? 2 : 1);
                    return GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: crossCount,
                        childAspectRatio: 2.6,
                        crossAxisSpacing: 14,
                        mainAxisSpacing: 14,
                      ),
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final student = filtered[index];
                        final studentClass = classes.firstWhere(
                          (c) => c.id == student.classId || c.name == student.className,
                          orElse: () => classes.first,
                        );
                        final labelCurriculum = getCurriculumLabel(studentClass.curriculumType);
                        return InkWell(
                          onTap: () => _showStudentQuickSheet(context, student, t),
                          borderRadius: BorderRadius.circular(t.radiusSm),
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: t.surface,
                              borderRadius: BorderRadius.circular(t.radiusSm),
                              border: Border.all(color: t.border),
                            ),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 22,
                                  backgroundColor: t.royal.withValues(alpha: 0.12),
                                  child: Text(
                                    student.fullName.isNotEmpty ? student.fullName[0] : 'S',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: t.royal,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        student.fullName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14,
                                          color: t.text,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'Roll #${student.rollNumber ?? "${index + 1}"} · ${student.className} ($labelCurriculum)',
                                        style: TextStyle(fontSize: 12, color: t.gray),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          const StatusBadge('ACTIVE', tone: BadgeTone.success),
                                          const Spacer(),
                                          Icon(Icons.chevron_right_rounded, size: 18, color: t.gray),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
            ],
          );
        },
      ),
    );
  }
}

/// Slide-out quick detail drawer / sheet for fast student access
class _StudentQuickDetailSheet extends StatelessWidget {
  const _StudentQuickDetailSheet({required this.student});

  final Student student;

  /// Dials the guardian. Falls back to copying the number when the platform
  /// has no dialer (desktop/web), so the button always does something visible
  /// instead of failing silently.
  Future<void> _callGuardian(BuildContext context, String phone) async {
    final messenger = ScaffoldMessenger.of(context);
    final uri = Uri(scheme: 'tel', path: phone.replaceAll(' ', ''));
    var launched = false;
    try {
      launched = await launchUrl(uri);
    } catch (_) {
      launched = false;
    }
    if (launched) return;
    await Clipboard.setData(ClipboardData(text: phone));
    messenger.showSnackBar(
      SnackBar(content: Text('No dialer available — copied $phone')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;

    return Container(
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: t.royal.withValues(alpha: 0.12),
                child: Text(
                  student.fullName.isNotEmpty ? student.fullName[0] : 'S',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: t.royal),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      student.fullName,
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: t.text),
                    ),
                    Text(
                      '${student.className ?? "Class"} · Roll #${student.rollNumber ?? "N/A"} · Reg: ${student.registrationNumber ?? "N/A"}',
                      style: TextStyle(fontSize: 13, color: t.gray),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
          const Divider(height: 24),

          // Quick stats
          Row(
            children: [
              Expanded(
                child: _QuickStatCard(
                  title: 'Attendance',
                  value: '94%',
                  subtitle: '22 / 24 Days Present',
                  icon: Icons.fact_check_rounded,
                  color: t.green,
                  t: t,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _QuickStatCard(
                  title: 'Fee Status',
                  value: 'Paid',
                  subtitle: 'Zero Pending Balance',
                  icon: Icons.payments_rounded,
                  color: t.royal,
                  t: t,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Guardian info
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: t.bg,
              borderRadius: BorderRadius.circular(t.radiusSm),
            ),
            child: Row(
              children: [
                Icon(Icons.family_restroom_rounded, color: t.gray, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Guardian: ${student.fatherName ?? "Not recorded"}',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: t.text),
                      ),
                      Text(
                        'Contact: ${student.guardianPhone ?? "Not recorded"}',
                        style: TextStyle(fontSize: 12, color: t.gray),
                      ),
                    ],
                  ),
                ),
                // Disabled when there is no number on file, rather than
                // rendering a live-looking button over a placeholder.
                OutlinedButton.icon(
                  onPressed: (student.guardianPhone ?? '').trim().isEmpty
                      ? null
                      : () => _callGuardian(context, student.guardianPhone!.trim()),
                  icon: const Icon(Icons.phone_rounded, size: 14),
                  label: const Text('Call'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              OutlinedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Close'),
              ),
              const SizedBox(width: 12),
              AppButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  Navigator.of(context).push<void>(
                    appPageRoute((_) => StudentDetailPage(student: student)),
                  );
                },
                icon: Icons.visibility_rounded,
                label: 'View Full Student Profile',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuickStatCard extends StatelessWidget {
  const _QuickStatCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.t,
  });

  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color color;
  final AppTokens t;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(t.radiusSm),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: TextStyle(fontSize: 11, color: t.gray)),
              Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: color)),
              Text(subtitle, style: TextStyle(fontSize: 10.5, color: t.gray)),
            ],
          ),
        ],
      ),
    );
  }
}
