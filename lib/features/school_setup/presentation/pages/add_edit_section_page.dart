import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/section.dart';
import '../controllers/class_providers.dart';
import '../controllers/section_providers.dart';

const _groupTypes = <String>['Junior', 'Middle', 'Board', 'Cambridge'];

/// Add / Edit Section — a routed screen inside the app shell (the sidebar stays
/// visible), built on the shared [AppFormView] so it is identical in layout,
/// validation and feedback to every other School Setup form.
class AddEditSectionPage extends ConsumerWidget {
  const AddEditSectionPage({super.key, this.sectionId, this.initial});

  final String? sectionId;
  final Section? initial;

  bool get isEdit => sectionId != null;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final teachersAsync = ref.watch(classTeachersProvider);
    final teachers = teachersAsync.valueOrNull ?? const [];

    void close() {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/admin/sections');
      }
    }

    return AppFormView(
      title: isEdit ? 'Edit Section' : 'Add Section',
      subtitle: isEdit
          ? 'Update ${initial?.name ?? 'this section'} and its availability.'
          : 'Sections are the top level of the school structure — classes sit '
                'inside them.',
      icon: Icons.category_rounded,
      breadcrumbs: const ['School Setup', 'Sections'],
      sectionLabel: 'Section details',
      loading: teachersAsync.isLoading,
      submitLabel: isEdit ? 'Save Changes' : 'Create Section',
      successMessage: isEdit ? 'Section updated.' : 'Section created.',
      onCancel: close,
      onSaved: close,
      fields: [
        const SectionHeader(
          'Identity',
          subtitle: 'How this section is named across the school.',
        ),
        const TextSpec(
          'name',
          'Section Name',
          required: true,
          hintText: 'e.g. Senior Section',
        ),
        FieldRow([
          DropdownSpec(
            'groupType',
            'Group Type',
            items: [for (final g in _groupTypes) (g, g)],
          ),
          DropdownSpec(
            'vicePrincipalId',
            'Section Vice Principal',
            items: [
              for (final row in teachers)
                (row['id'] as String, row['full_name'] as String),
            ],
          ),
        ]),
        const SectionHeader(
          'Availability',
          subtitle:
              'A locked section stays visible but cannot take new classes.',
        ),
        // Status only exists on a section that has already been created —
        // a brand-new section is always active.
        if (isEdit)
          const DropdownSpec(
            'status',
            'Status',
            required: true,
            items: [('active', 'Active'), ('locked', 'Locked')],
          ),
        const DateSpec('createdAt', 'Added Date'),
        const TextSpec(
          'description',
          'Description',
          maxLines: 4,
          hintText: 'Describe the classes, grades or purpose of this section.',
        ),
      ],
      initialValues: {
        'name': initial?.name ?? '',
        'groupType': initial?.groupType,
        'vicePrincipalId': initial?.vicePrincipalId,
        'status': initial?.status ?? 'active',
        'createdAt': initial?.createdAt ?? DateTime.now(),
        'description': initial?.description ?? '',
      },
      onSubmit: (v) async {
        final repo = ref.read(sectionRepositoryProvider);
        final name = (v['name'] as String).trim();
        final description = (v['description'] as String? ?? '').trim();
        final groupType = v['groupType'] as String?;
        final vicePrincipalId = v['vicePrincipalId'] as String?;
        final createdAt = v['createdAt'] as DateTime? ?? DateTime.now();

        // Denormalised alongside the id so the list can render a name without
        // resolving staff on every row.
        String? vicePrincipalName;
        for (final row in teachers) {
          if (row['id'] == vicePrincipalId) {
            vicePrincipalName = row['full_name'] as String?;
          }
        }
        vicePrincipalName ??= vicePrincipalId == initial?.vicePrincipalId
            ? initial?.vicePrincipalName
            : null;

        if (isEdit) {
          await repo.updateSection(
            id: sectionId!,
            name: name,
            description: description,
            status: v['status'] as String? ?? 'active',
            vicePrincipalId: vicePrincipalId,
            vicePrincipalName: vicePrincipalName,
            groupType: groupType,
            createdAt: createdAt,
          );
        } else {
          await repo.addSection(
            name: name,
            description: description,
            vicePrincipalId: vicePrincipalId,
            vicePrincipalName: vicePrincipalName,
            groupType: groupType,
            createdAt: createdAt,
          );
        }
        ref.invalidate(sectionsProvider);
      },
    );
  }
}
