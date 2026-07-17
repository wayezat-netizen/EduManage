import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../controllers/academic_year_providers.dart';
import '../../domain/entities/academic_year.dart';
import '../widgets/pretty_card.dart';

class AcademicYearsPage extends ConsumerStatefulWidget {
  const AcademicYearsPage({super.key});

  @override
  ConsumerState<AcademicYearsPage> createState() => _AcademicYearsPageState();
}

class _AcademicYearsPageState extends ConsumerState<AcademicYearsPage> {
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final yearsAsync = ref.watch(academicYearsProvider);

    return Scaffold(
      backgroundColor: t.bg,
      appBar: AppBar(title: const Text('Academic Years')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: PrettyCard(
          title: 'Academic Years',
          subtitle: 'Manage school years and mark the active one',
          action: FilledButton.icon(
            onPressed: () => _showYearDialog(context),
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Add Year'),
            style: FilledButton.styleFrom(backgroundColor: t.royal),
          ),
          child: yearsAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text('Error: $e', style: TextStyle(color: t.red)),
            ),
            data: (years) {
              if (years.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 40),
                  child: Center(
                    child: Text(
                      'No academic years yet.',
                      style: TextStyle(color: t.gray),
                    ),
                  ),
                );
              }

              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  headingRowColor: WidgetStatePropertyAll(t.bg2),
                  columns: const [
                    DataColumn(label: Text('Name')),
                    DataColumn(label: Text('Start')),
                    DataColumn(label: Text('End')),
                    DataColumn(label: Text('Status')),
                    DataColumn(label: Text('Actions')),
                  ],
                  rows: years.map((y) {
                    return DataRow(
                      cells: [
                        DataCell(
                          Text(
                            y.name,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        DataCell(Text(_fmt(y.startDate))),
                        DataCell(Text(_fmt(y.endDate))),
                        DataCell(_CurrentBadge(isCurrent: y.isCurrent, t: t)),
                        DataCell(
                          Row(
                            children: [
                              if (!y.isCurrent)
                                IconButton(
                                  icon: Icon(
                                    Icons.check_circle_outline,
                                    size: 18,
                                    color: t.royal,
                                  ),
                                  tooltip: 'Set as Current',
                                  onPressed: () => _setCurrent(context, y),
                                ),
                              IconButton(
                                icon: const Icon(Icons.edit, size: 18),
                                tooltip: 'Edit',
                                onPressed: () =>
                                    _showYearDialog(context, existing: y),
                              ),
                              IconButton(
                                icon: Icon(
                                  Icons.delete,
                                  size: 18,
                                  color: t.red,
                                ),
                                tooltip: 'Delete',
                                onPressed: () => _confirmDelete(context, y),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  }).toList(),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  String _fmt(DateTime? d) =>
      d == null ? '-' : DateFormat('dd MMM yyyy').format(d);

  void _showYearDialog(BuildContext context, {AcademicYear? existing}) {
    final isEditing = existing != null;
    AppFormDialog.show(
      context,
      title: isEditing ? 'Edit Academic Year' : 'Add Academic Year',
      fields: const [
        TextSpec('name', 'Name', required: true, hintText: 'e.g. 2026-2027'),
        FieldRow([
          DateSpec('startDate', 'Start Date'),
          DateSpec('endDate', 'End Date'),
        ]),
      ],
      initialValues: {
        'name': existing?.name ?? '',
        'startDate': existing?.startDate,
        'endDate': existing?.endDate,
      },
      submitLabel: isEditing ? 'Update' : 'Add',
      successMessage: isEditing
          ? 'Academic year updated.'
          : 'Academic year added.',
      onSubmit: (values) async {
        final repo = ref.read(academicYearRepositoryProvider);
        if (isEditing) {
          await repo.updateAcademicYear(
            id: existing.id,
            name: (values['name'] as String).trim(),
            startDate: values['startDate'] as DateTime?,
            endDate: values['endDate'] as DateTime?,
          );
        } else {
          await repo.addAcademicYear(
            name: (values['name'] as String).trim(),
            startDate: values['startDate'] as DateTime?,
            endDate: values['endDate'] as DateTime?,
          );
        }
        ref.invalidate(academicYearsProvider);
      },
    );
  }

  Future<void> _setCurrent(BuildContext context, AcademicYear y) async {
    try {
      await ref.read(academicYearRepositoryProvider).setCurrent(y.id);
      ref.invalidate(academicYearsProvider);
    } catch (e) {
      if (context.mounted) AppSnackbar.error(context, 'Failed: $e');
    }
  }

  Future<void> _confirmDelete(BuildContext context, AcademicYear y) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Delete Academic Year',
      message: 'Remove "${y.name}"? This cannot be undone.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!confirmed) return;

    try {
      await ref.read(academicYearRepositoryProvider).deleteAcademicYear(y.id);
      ref.invalidate(academicYearsProvider);
    } catch (e) {
      if (context.mounted) AppSnackbar.error(context, 'Failed: $e');
    }
  }
}

class _CurrentBadge extends StatelessWidget {
  const _CurrentBadge({required this.isCurrent, required this.t});
  final bool isCurrent;
  final AppTokens t;

  @override
  Widget build(BuildContext context) {
    if (!isCurrent) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: t.royal.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: t.royal, width: 1),
      ),
      child: Text(
        'Current',
        style: TextStyle(
          color: t.royal,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
    );
  }
}
