import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/widgets.dart';
import '../../../school_setup/presentation/controllers/class_providers.dart';
import '../../../school_setup/presentation/controllers/section_providers.dart';
import '../../data/subjects_repository.dart';

/// Add Subject — routed inside the app shell, so it uses [AppFormView] rather
/// than a pushed [AppFormPage]: the sidebar stays visible and the form matches
/// every other School Setup form exactly.
///
/// Classes/teachers now come from the same providers [ClassesPage] uses, so
/// anything added there shows up here immediately instead of a separate
/// hardcoded list.
class AddSubjectScreen extends ConsumerStatefulWidget {
  const AddSubjectScreen({super.key});

  @override
  ConsumerState<AddSubjectScreen> createState() => _AddSubjectScreenState();
}

class _AddSubjectScreenState extends ConsumerState<AddSubjectScreen> {
  final SubjectsRepository _repo = SubjectsRepository();

void _close() {
  if (context.canPop()) {
    context.pop();
  } else {
    context.go('/admin/subjects');
  }
}

  @override
  Widget build(BuildContext context) {
    final classesAsync = ref.watch(classesProvider);
    final classes = classesAsync.valueOrNull ?? const [];
    final sections = ref.watch(sectionsProvider).valueOrNull ?? const [];
    final teachers = ref.watch(classTeachersProvider).valueOrNull ?? const [];
    final loading = classesAsync.isLoading;

    String sectionName(String id) {
      for (final s in sections) {
        if (s.id == id) return s.name;
      }
      return '';
    }

    return AppFormView(
      title: 'Add Subject',
      subtitle: 'Add a subject to a class and assign who teaches it.',
      icon: Icons.menu_book_rounded,
      breadcrumbs: const ['School Setup', 'Subjects', 'Add Subject'],
      sectionLabel: 'Subject details',
      loading: loading,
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
            for (final c in classes)
              (c.id, '${c.name} (${sectionName(c.sectionId)})'),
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
              for (final t in teachers)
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
      onSubmit: (v) {
        final selectedClass = classes.firstWhere((c) => c.id == v['classId']);
        final teacherId = v['teacherId'] as String?;
        final teacherName = teacherId == null
            ? null
            : teachers.firstWhere(
                (t) => t['id'] == teacherId,
                orElse: () => const {'full_name': null},
              )['full_name'] as String?;

        return _repo.insertSubject(
          classId: selectedClass.id,
          className: selectedClass.name,
          sectionName: sectionName(selectedClass.sectionId),
          name: (v['name'] as String).trim(),
          teacherId: teacherId,
          teacherName: teacherName,
          status: v['status'] as String? ?? 'active',
        );
      },
    );
  }
}