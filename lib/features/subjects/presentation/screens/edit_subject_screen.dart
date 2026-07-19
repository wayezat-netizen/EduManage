import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/widgets.dart';
import '../../data/subject_model.dart';
import '../../data/subjects_repository.dart';

/// Edit Subject — routed inside the app shell, so it shares [AppFormView] with
/// every other School Setup form. A subject's class is fixed once created
/// (moving it would orphan its marks), so the class is shown as context in the
/// header rather than offered as an editable field.
class EditSubjectScreen extends StatefulWidget {
  const EditSubjectScreen({super.key, required this.subjectId, this.initial});

  final String subjectId;

  /// Passed via `extra` when navigating from the list, so the form can render
  /// immediately instead of re-fetching a record we already have.
  final SubjectModel? initial;

  @override
  State<EditSubjectScreen> createState() => _EditSubjectScreenState();
}

class _EditSubjectScreenState extends State<EditSubjectScreen> {
  final SubjectsRepository _repo = SubjectsRepository();

  late final Future<SubjectModel> _subjectFuture = widget.initial != null
      ? Future.value(widget.initial)
      : _repo.fetchSubjectById(widget.subjectId);

  List<Map<String, dynamic>> _teachers = const [];
  bool _teachersLoaded = false;

  @override
  void initState() {
    super.initState();
    _loadTeachers();
  }

  Future<void> _loadTeachers() async {
    final teachers = await _repo.fetchTeachers();
    if (!mounted) return;
    setState(() {
      _teachers = teachers;
      _teachersLoaded = true;
    });
  }

  void _close() => context.go('/admin/subjects');

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<SubjectModel>(
      future: _subjectFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError || !snapshot.hasData) {
          return EmptyState(
            icon: Icons.error_outline_rounded,
            title: 'Could not load subject',
            message: '${snapshot.error ?? 'This subject no longer exists.'}',
            action: FilledButton.icon(
              onPressed: _close,
              icon: const Icon(Icons.arrow_back_rounded, size: 18),
              label: const Text('Back to Subjects'),
            ),
          );
        }

        final subject = snapshot.data!;
        return AppFormView(
          title: 'Edit Subject',
          subtitle:
              '${subject.name} · ${subject.className} · ${subject.sectionName}',
          icon: Icons.menu_book_rounded,
          breadcrumbs: const ['School Setup', 'Subjects', 'Edit Subject'],
          sectionLabel: 'Subject details',
          loading: !_teachersLoaded,
          submitLabel: 'Save Changes',
          successMessage: 'Subject updated.',
          onCancel: _close,
          onSaved: _close,
          fields: [
            const SectionHeader(
              'What is taught',
              subtitle:
                  'The class a subject belongs to cannot be changed after it '
                  'is created.',
            ),
            const TextSpec('name', 'Subject Name', required: true),
            const SectionHeader(
              'Assignment',
              subtitle: 'Who delivers it, and whether it is currently offered.',
            ),
            FieldRow([
              DropdownSpec(
                'teacherId',
                'Teacher',
                items: [
                  for (final t in _teachers)
                    (t['id'] as String, t['full_name'] as String),
                ],
              ),
              const DropdownSpec(
                'status',
                'Status',
                required: true,
                items: [('active', 'Active'), ('inactive', 'Inactive')],
              ),
            ]),
          ],
          initialValues: {
            'name': subject.name,
            'teacherId': subject.teacherId,
            'status': subject.status,
          },
          onSubmit: (v) => _repo.updateSubject(
            id: widget.subjectId,
            name: (v['name'] as String).trim(),
            teacherId: v['teacherId'] as String?,
            status: v['status'] as String? ?? 'active',
          ),
        );
      },
    );
  }
}
