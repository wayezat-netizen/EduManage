import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/widgets.dart';
import '../../data/subjects_repository.dart';

/// Add Subject — routed inside the app shell, so it uses [AppFormView] rather
/// than a pushed [AppFormPage]: the sidebar stays visible and the form matches
/// every other School Setup form exactly.
class AddSubjectScreen extends StatefulWidget {
  const AddSubjectScreen({super.key});

  @override
  State<AddSubjectScreen> createState() => _AddSubjectScreenState();
}

class _AddSubjectScreenState extends State<AddSubjectScreen> {
  final SubjectsRepository _repo = SubjectsRepository();

  List<Map<String, dynamic>> _classes = const [];
  List<Map<String, dynamic>> _teachers = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadOptions();
  }

  Future<void> _loadOptions() async {
    final classes = await _repo.fetchClasses();
    final teachers = await _repo.fetchTeachers();
    if (!mounted) return;
    setState(() {
      _classes = classes;
      _teachers = teachers;
      _loading = false;
    });
  }

  static String _classLabel(Map<String, dynamic> c) {
    final section = (c['sections'] as Map<String, dynamic>?)?['name'] as String?;
    return section == null ? c['name'] as String : '${c['name']} ($section)';
  }

  void _close() => context.go('/admin/subjects');

  @override
  Widget build(BuildContext context) {
    return AppFormView(
      title: 'Add Subject',
      subtitle: 'Add a subject to a class and assign who teaches it.',
      icon: Icons.menu_book_rounded,
      breadcrumbs: const ['School Setup', 'Subjects', 'Add Subject'],
      sectionLabel: 'Subject details',
      loading: _loading,
      submitLabel: 'Create Subject',
      successMessage: 'Subject added.',
      onCancel: _close,
      onSaved: _close,
      fields: [
        const SectionHeader(
          'What is taught',
          subtitle: 'Name the subject and the class it belongs to.',
        ),
        DropdownSpec(
          'classId',
          'Class',
          required: true,
          items: [
            for (final c in _classes) (c['id'] as String, _classLabel(c)),
          ],
        ),
        const TextSpec(
          'name',
          'Subject Name',
          required: true,
          hintText: 'e.g. Mathematics',
        ),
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
      initialValues: const {
        'classId': null,
        'name': '',
        'teacherId': null,
        'status': 'active',
      },
      onSubmit: (v) => _repo.insertSubject(
        classId: v['classId'] as String,
        name: (v['name'] as String).trim(),
        teacherId: v['teacherId'] as String?,
        status: v['status'] as String? ?? 'active',
      ),
    );
  }
}
