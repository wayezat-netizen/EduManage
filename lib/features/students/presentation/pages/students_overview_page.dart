import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../controllers/student_providers.dart';
import 'class_roster_page.dart';

class StudentsOverviewPage extends ConsumerWidget {
  const StudentsOverviewPage({super.key, this.statusFilter});

  /// When set (e.g. 'expelled', 'graduated', 'frozen', 'rejected'), shows a
  /// flat filtered list instead of the section → class drill-down, and hides
  /// the Add Student action (status views are manage-only, not creation).
  final String? statusFilter;

  static const _titles = <String, (String, String)>{
    'rejected': ('Rejected', 'Students whose admission was rejected.'),
    'expelled': ('Expelled / Left', 'Students who have left the school.'),
    'graduated': ('Graduated', 'Students who have graduated.'),
    'frozen': ('Freezed', 'Students on a temporary hold.'),
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final filter = statusFilter;

    if (filter != null) {
      final (title, subtitle) = _titles[filter] ?? ('Students', '');
      return Scaffold(
        backgroundColor: t.bg,
        appBar: AppBar(
          backgroundColor: t.surface,
          foregroundColor: t.text,
          title: Text(title),
        ),
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (subtitle.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(subtitle, style: TextStyle(color: t.gray)),
                ),
              Expanded(child: _FilteredStudentList(status: filter)),
            ],
          ),
        ),
      );
    }

    final sectionsAsync = ref.watch(sectionsProvider);

    return Scaffold(
      backgroundColor: t.bg,
      appBar: AppBar(
        backgroundColor: t.surface,
        foregroundColor: t.text,
        title: const Text('Students'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton.icon(
              onPressed: () => _openAddStudentDialog(context, ref),
              icon: const Icon(Icons.person_add_rounded, size: 18),
              label: const Text('Add Student'),
            ),
          ),
        ],
      ),
      body: sectionsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => EmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Could not load sections',
          message: '$e',
          action: FilledButton(
            onPressed: () => ref.invalidate(sectionsProvider),
            child: const Text('Retry'),
          ),
        ),
        data: (sections) {
          if (sections.isEmpty) {
            return const EmptyState(
              icon: Icons.category_outlined,
              title: 'Koi section nahi mila',
              message: 'Pehle School Setup se sections add karein.',
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: sections.length,
            itemBuilder: (context, index) {
              final section = sections[index];
              return _SectionTile(
                sectionId: section['id'] as String,
                sectionName: section['name'] as String,
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _openAddStudentDialog(BuildContext context, WidgetRef ref) {
    return showDialog<void>(
      context: context,
      builder: (_) => const _StudentFormDialog(),
    );
  }
}

/// Flat list of students matching [status] — used by the Rejected / Expelled /
/// Graduated / Freezed views. Reuses the same [studentsProvider] the main
/// overview already loads.
class _FilteredStudentList extends ConsumerWidget {
  const _FilteredStudentList({required this.status});

  final String status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final studentsAsync = ref.watch(studentsProvider);

    return studentsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => EmptyState(
        icon: Icons.error_outline_rounded,
        title: 'Could not load students',
        message: '$e',
        action: FilledButton(
          onPressed: () => ref.invalidate(studentsProvider),
          child: const Text('Retry'),
        ),
      ),
      data: (all) {
        final rows = all.where((s) => s.status == status).toList();
        if (rows.isEmpty) {
          return const EmptyState(
            icon: Icons.filter_alt_off_rounded,
            title: 'No students in this list',
          );
        }
        return ListView.separated(
          itemCount: rows.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, i) {
            final s = rows[i];
            return AppCard(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s.fullName,
                            style: TextStyle(
                                color: t.text, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 2),
                        Text(
                          'Roll ${s.rollNumber ?? "-"} • ${s.className ?? "-"}',
                          style: TextStyle(color: t.gray, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  StatusBadge.forStatus(s.status),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _SectionTile extends ConsumerWidget {
  const _SectionTile({required this.sectionId, required this.sectionName});

  final String sectionId;
  final String sectionName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final classesAsync = ref.watch(classesForSectionProvider(sectionId));

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        decoration: BoxDecoration(
          color: t.surface,
          borderRadius: BorderRadius.circular(t.radius),
          border: Border.all(color: t.border),
          boxShadow: t.shadowMd,
        ),
        child: Theme(
          // Keep ExpansionTile's own splash but drop the default divider look.
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            iconColor: t.royal,
            collapsedIconColor: t.gray,
            title: Row(
              children: [
                Icon(Icons.category_rounded, color: t.royal, size: 20),
                const SizedBox(width: 10),
                Text(
                  sectionName,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: t.text,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
            children: [
              classesAsync.when(
                loading: () => const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (e, _) => Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text('Error: $e', style: TextStyle(color: t.red)),
                ),
                data: (classes) {
                  if (classes.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        'Is section mein koi class nahi hai.',
                        style: TextStyle(color: t.gray),
                      ),
                    );
                  }
                  return Column(
                    children: [
                      for (final c in classes)
                        Material(
                          type: MaterialType.transparency,
                          child: ListTile(
                            title: Text(
                              c['name'] as String,
                              style: TextStyle(color: t.text),
                            ),
                            trailing: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: t.sidebarActiveBg,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                '${c['count']} students',
                                style: TextStyle(
                                  color: t.sidebarActiveColor,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => ClassRosterPage(
                                  classId: c['id'] as String,
                                  className: c['name'] as String,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 4),
            ],
          ),
        ),
      ),
    );
  }
}

/// Themed add-student form. Uses the existing classesListProvider /
/// sectionsListProvider + studentRepositoryProvider.addStudent — no new
/// dependencies required.
class _StudentFormDialog extends ConsumerStatefulWidget {
  const _StudentFormDialog();

  @override
  ConsumerState<_StudentFormDialog> createState() => _StudentFormDialogState();
}

class _StudentFormDialogState extends ConsumerState<_StudentFormDialog> {
  final _nameController = TextEditingController();
  final _rollController = TextEditingController();
  final _guardianNameController = TextEditingController();
  final _guardianPhoneController = TextEditingController();
  String? _classId;
  String? _sectionId;
  var _submitting = false;

  @override
  void dispose() {
    _nameController.dispose();
    _rollController.dispose();
    _guardianNameController.dispose();
    _guardianPhoneController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_nameController.text.trim().isEmpty) return;
    setState(() => _submitting = true);
    await ref.read(studentRepositoryProvider).addStudent(
          fullName: _nameController.text.trim(),
          rollNumber: _rollController.text.trim().isEmpty
              ? null
              : _rollController.text.trim(),
          classId: _classId,
          sectionId: _sectionId,
          guardianName: _guardianNameController.text.trim().isEmpty
              ? null
              : _guardianNameController.text.trim(),
          guardianPhone: _guardianPhoneController.text.trim().isEmpty
              ? null
              : _guardianPhoneController.text.trim(),
        );
    ref.invalidate(studentsProvider);
    ref.invalidate(classesForSectionProvider);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final classesAsync = ref.watch(classesListProvider);
    final sectionsAsync = ref.watch(sectionsListProvider);

    return AlertDialog(
      title: const Text('Add Student'),
      content: SizedBox(
        width: 400,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Full Name'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _rollController,
                decoration: const InputDecoration(labelText: 'Roll Number'),
              ),
              const SizedBox(height: 10),
              sectionsAsync.when(
                loading: () => const LinearProgressIndicator(),
                error: (_, __) => const Text('Could not load sections'),
                data: (sections) => DropdownButtonFormField<String>(
                  initialValue: _sectionId,
                  decoration: const InputDecoration(labelText: 'Section'),
                  items: [
                    for (final s in sections)
                      DropdownMenuItem(
                        value: s['id'] as String,
                        child: Text(s['name'] as String),
                      ),
                  ],
                  onChanged: (v) => setState(() => _sectionId = v),
                ),
              ),
              const SizedBox(height: 10),
              classesAsync.when(
                loading: () => const LinearProgressIndicator(),
                error: (_, __) => const Text('Could not load classes'),
                data: (classes) => DropdownButtonFormField<String>(
                  initialValue: _classId,
                  decoration: const InputDecoration(labelText: 'Class'),
                  items: [
                    for (final c in classes)
                      DropdownMenuItem(
                        value: c['id'] as String,
                        child: Text(c['name'] as String),
                      ),
                  ],
                  onChanged: (v) => setState(() => _classId = v),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _guardianNameController,
                decoration: const InputDecoration(labelText: 'Guardian Name'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _guardianPhoneController,
                decoration: const InputDecoration(labelText: 'Guardian Phone'),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _submitting ? null : _submit,
          child: _submitting
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Add'),
        ),
      ],
    );
  }
}