import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../controllers/term_providers.dart';
import '../controllers/academic_year_providers.dart';
import '../../domain/entities/term.dart';
import '../widgets/pretty_card.dart';

class TermsPage extends ConsumerStatefulWidget {
  const TermsPage({super.key});

  @override
  ConsumerState<TermsPage> createState() => _TermsPageState();
}

class _TermsPageState extends ConsumerState<TermsPage> {
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final termsAsync = ref.watch(termsProvider);
    final years = ref.watch(academicYearsProvider).valueOrNull ?? const [];

    return Scaffold(
      backgroundColor: t.bg,
      appBar: AppBar(title: const Text('Terms')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: PrettyCard(
          title: 'Terms',
          subtitle: 'Manage terms within each academic year',
          action: FilledButton.icon(
            onPressed: () => _showTermDialog(context),
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Add Term'),
            style: FilledButton.styleFrom(backgroundColor: t.royal),
          ),
          child: termsAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text('Error: $e', style: TextStyle(color: t.red)),
            ),
            data: (terms) {
              if (terms.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 40),
                  child: Center(
                    child: Text(
                      'No terms yet.',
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
                    DataColumn(label: Text('Academic Year')),
                    DataColumn(label: Text('Start')),
                    DataColumn(label: Text('End')),
                    DataColumn(label: Text('Actions')),
                  ],
                  rows: terms.map((term) {
                    return DataRow(
                      cells: [
                        DataCell(
                          Text(
                            term.name,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        DataCell(Text(term.academicYearName ?? years.where((year) => year.id == term.academicYearId).map((year) => year.name).join())),
                        DataCell(Text(_fmt(term.startDate))),
                        DataCell(Text(_fmt(term.endDate))),
                        DataCell(
                          Row(
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit, size: 18),
                                tooltip: 'Edit',
                                onPressed: () =>
                                    _showTermDialog(context, existing: term),
                              ),
                              IconButton(
                                icon: Icon(
                                  Icons.delete,
                                  size: 18,
                                  color: t.red,
                                ),
                                tooltip: 'Delete',
                                onPressed: () => _confirmDelete(context, term),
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

  void _showTermDialog(BuildContext context, {Term? existing}) {
    showDialog<void>(
      context: context,
      builder: (_) => _TermFormDialog(existing: existing),
    );
  }

  Future<void> _confirmDelete(BuildContext context, Term term) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Delete Term',
      message: 'Remove "${term.name}"? This cannot be undone.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!confirmed) return;

    try {
      await ref.read(termRepositoryProvider).deleteTerm(term.id);
      ref.invalidate(termsProvider);
    } catch (e) {
      if (context.mounted) AppSnackbar.error(context, 'Failed: $e');
    }
  }
}

class _TermFormDialog extends ConsumerWidget {
  const _TermFormDialog({this.existing});

  final Term? existing;

  bool get _isEditing => existing != null;

  List<AppFormFieldSpec> _fields(
    AsyncValue<List<(Object, String)>> yearsAsync,
  ) => [
    const TextSpec(
      'name',
      'Term Name',
      required: true,
      hintText: 'e.g. Term 1',
    ),
    DropdownSpec(
      'academicYearId',
      'Academic Year',
      required: true,
      itemsAsync: yearsAsync,
    ),
    const FieldRow([
      DateSpec('startDate', 'Start Date'),
      DateSpec('endDate', 'End Date'),
    ]),
  ];

  Map<String, dynamic> get _initialValues => {
    'name': existing?.name ?? '',
    'academicYearId': existing?.academicYearId,
    'startDate': existing?.startDate,
    'endDate': existing?.endDate,
  };

  Future<void> _onSubmit(WidgetRef ref, Map<String, dynamic> v) async {
    final repo = ref.read(termRepositoryProvider);
    final name = (v['name'] as String).trim();
    final academicYearId = v['academicYearId'] as String;
    final startDate = v['startDate'] as DateTime?;
    final endDate = v['endDate'] as DateTime?;

    if (_isEditing) {
      await repo.updateTerm(
        id: existing!.id,
        name: name,
        academicYearId: academicYearId,
        startDate: startDate,
        endDate: endDate,
      );
    } else {
      await repo.addTerm(
        name: name,
        academicYearId: academicYearId,
        startDate: startDate,
        endDate: endDate,
      );
    }
    ref.invalidate(termsProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final yearsAsync = ref
        .watch(academicYearsProvider)
        .whenData((years) => [for (final y in years) (y.id, y.name)]);

    return AppFormDialog(
      title: _isEditing ? 'Edit Term' : 'Add Term',
      fields: _fields(yearsAsync),
      initialValues: _initialValues,
      submitLabel: _isEditing ? 'Update' : 'Add',
      successMessage: _isEditing ? 'Term updated.' : 'Term added.',
      onSubmit: (values) => _onSubmit(ref, values),
    );
  }
}
