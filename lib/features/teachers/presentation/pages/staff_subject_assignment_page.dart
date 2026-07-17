/// Dedicated subject-assignment screen for a teacher.  The detail page remains
/// the single place to review all assignments; this page is intentionally for
/// adding/editing one assignment at a time.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/staff.dart';
import '../../domain/entities/teacher_assignment.dart';
import '../controllers/staff_providers.dart';

final teacherAssignmentsProvider = FutureProvider.autoDispose
    .family<List<TeacherAssignment>, String>((ref, staffId) async {
  final result = await ref.watch(staffRepositoryProvider).fetchAssignments(staffId);
  return result.getOrElse((failure) => throw failure);
});

class StaffSubjectAssignmentPage extends ConsumerStatefulWidget {
  const StaffSubjectAssignmentPage({super.key, required this.staff, this.editing});

  final Staff staff;
  final TeacherAssignment? editing;

  @override
  ConsumerState<StaffSubjectAssignmentPage> createState() => _StaffSubjectAssignmentPageState();
}

class _StaffSubjectAssignmentPageState extends ConsumerState<StaffSubjectAssignmentPage> {
  String? _section;
  String? _className;
  String? _subject;
  String? _period;
  String _track = CurriculumType.middle;
  var _saving = false;

  static const _sections = ['SSC Section', 'Middle Section', 'Primary Section', 'Cambridge Section'];
  static const _classes = ['Grade 6', 'Grade 7', 'Grade 8', 'Grade 9', 'Grade 10', 'O Level 1', 'O Level 2'];
  static const _subjects = ['English', 'Mathematics', 'Physics', 'Chemistry', 'Biology', 'Computer Science', 'Urdu'];
  static const _periods = ['Period 1', 'Period 2', 'Period 3', 'Period 4', 'Period 5', 'Period 6', 'Period 7'];

  @override
  void initState() {
    super.initState();
    final current = widget.editing;
    if (current != null) {
      _subject = _subjects.contains(current.subjectName) ? current.subjectName : null;
      _track = current.curriculumType ?? CurriculumType.middle;
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.editing == null ? 'Assign Teacher Subject' : 'Edit Teacher Subject')),
    body: PageScaffold(
      title: widget.editing == null ? 'Assign Subject' : 'Edit Subject Assignment',
      subtitle: 'Assign a class, subject type, and teaching period to ${widget.staff.fullName}.',
      child: AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${widget.staff.fullName} · ${widget.staff.post}', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 20),
          _drop('Class Section Name', _section, _sections, (v) => setState(() => _section = v)),
          const SizedBox(height: 12),
          _drop('Class', _className, _classes, (v) => setState(() => _className = v)),
          const SizedBox(height: 12),
          _drop('Subject', _subject, _subjects, (v) => setState(() => _subject = v)),
          const SizedBox(height: 12),
          _drop('Periods', _period, _periods, (v) => setState(() => _period = v)),
          const SizedBox(height: 12),
          _drop('Subject Type', _track, const [CurriculumType.middle, CurriculumType.cambridge, CurriculumType.board], (v) => setState(() => _track = v!)),
          const SizedBox(height: 20),
          Align(alignment: Alignment.centerRight, child: FilledButton.icon(
            onPressed: _saving ? null : _save,
            icon: const Icon(Icons.add_task_rounded),
            label: Text(widget.editing == null ? 'Add Subject' : 'Save Subject'),
          )),
        ]),
      ),
    ),
  );

  Widget _drop(String label, String? value, List<String> items, ValueChanged<String?> changed) => DropdownButtonFormField<String>(
    initialValue: value, isExpanded: true, decoration: InputDecoration(labelText: label),
    items: [for (final item in items) DropdownMenuItem(value: item, child: Text(item))], onChanged: changed,
  );

  Future<void> _save() async {
    if (_section == null || _className == null || _subject == null || _period == null) {
      AppSnackbar.error(context, 'Choose the section, class, subject, and period.');
      return;
    }
    setState(() => _saving = true);
    final old = widget.editing;
    if (old != null) await ref.read(staffRepositoryProvider).removeAssignment(old.id);
    final result = await ref.read(staffRepositoryProvider).addAssignment(
      staffId: widget.staff.id,
      subjectId: _subject!,
      classId: '$_section · $_className · $_period',
      curriculumType: _track,
    );
    if (!mounted) return;
    result.match((failure) => AppSnackbar.error(context, failure.message), (_) {
      ref.invalidate(teacherAssignmentsProvider(widget.staff.id));
      AppSnackbar.success(context, 'Subject assignment saved.');
      Navigator.of(context).pop();
    });
    if (mounted) setState(() => _saving = false);
  }
}
