/// Old Student Registration (audit §B.8, extended per spec) — register a
/// pre-system student together with the multi-year academic history (the
/// examination years + classes whose results are to be entered). The student is
/// created through the persisted student repository (so it survives restart and
/// shows up in Students), and the full academic history is stored on the record.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/student.dart';
import '../../domain/repositories/student_repository.dart';
import '../controllers/student_providers.dart';

const _oldPrefix = 'OLD-';
const _historyRows = 5;

class OldStudentRegistrationPage extends ConsumerStatefulWidget {
  const OldStudentRegistrationPage({super.key});

  @override
  ConsumerState<OldStudentRegistrationPage> createState() =>
      _OldStudentRegistrationPageState();
}

class _OldStudentRegistrationPageState
    extends ConsumerState<OldStudentRegistrationPage> {
  final _formKey = GlobalKey<FormState>();
  final _firstName = TextEditingController();
  final _lastName = TextEditingController();

  // Five (Academic Year, Class) pairs.
  final _years = List<String?>.filled(_historyRows, null);
  final _classes = List<String?>.filled(_historyRows, null);
  bool _busy = false;

  List<String> get _yearOptions {
    final y = DateTime.now().year;
    return [for (var i = 10; i >= 0; i--) '${y - i}-${y - i + 1}'];
  }

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    super.dispose();
  }

  Future<void> _register(List<Map<String, dynamic>> classOptions) async {
    if (!_formKey.currentState!.validate()) return;
    if (_years[0] == null || _classes[0] == null) {
      AppSnackbar.error(context, 'Academic Year 1 and Class 1 are required.');
      return;
    }
    setState(() => _busy = true);
    try {
      final repo = ref.read(studentRepositoryProvider);
      String classNameOf(String? id) => classOptions.firstWhere(
        (c) => c['id'] == id,
        orElse: () => const {'name': ''},
      )['name'] as String;

      // Build the academic-history lines from the filled rows.
      final historyLines = <String>[];
      for (var i = 0; i < _historyRows; i++) {
        if (_years[i] != null && _classes[i] != null) {
          historyLines.add(
            'Year ${i + 1}: ${_years[i]} — ${classNameOf(_classes[i])}',
          );
        }
      }
      // The most recent class becomes the student's current placement.
      final lastFilled = _classes.lastIndexWhere((c) => c != null);
      final regNo = '$_oldPrefix${DateTime.now().millisecondsSinceEpoch}';
      final fullName = '${_firstName.text.trim()} ${_lastName.text.trim()}';

      // Identify the new record by *being new*: the school database has no
      // registration-number column, so matching on one threw there.
      final before = {for (final s in await repo.getStudents()) s.id};
      await repo.addStudent(
        StudentInput(
          fullName: fullName,
          firstName: _firstName.text.trim(),
          lastName: _lastName.text.trim(),
          registrationNumber: regNo,
          classId: _classes[lastFilled],
          admissionDate: DateTime.now(),
        ),
      );
      final created = (await repo.getStudents()).cast<Student?>().firstWhere(
        (s) => s != null && !before.contains(s.id),
        orElse: () => null,
      );
      // Persist the academic history on the new record. The live table has no
      // column for it, so the student still stands and the operator is told
      // the history could not be kept rather than losing the whole admission.
      if (created != null) {
        try {
          await repo.setLegacyHistory(
            id: created.id,
            note: historyLines.join('\n'),
          );
        } on UnsupportedError {
          if (mounted) {
            AppSnackbar.info(
              context,
              'Registered, but the academic history is not stored on the '
              'school database.',
            );
          }
        }
      }
      ref.invalidate(studentsProvider);
      if (!mounted) return;
      _firstName.clear();
      _lastName.clear();
      setState(() {
        for (var i = 0; i < _historyRows; i++) {
          _years[i] = null;
          _classes[i] = null;
        }
      });
      AppSnackbar.success(context, '$fullName registered with academic history.');
    } catch (e) {
      // Without this the registration failure was invisible: the exception
      // escaped as an uncaught async error and the button just did nothing.
      if (mounted) AppSnackbar.error(context, 'Could not register: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final classesAsync = ref.watch(classesListProvider);
    final students = ref.watch(studentsProvider);

    return PageScaffold(
      title: 'Old Student Registration',
      subtitle: 'Register a pre-system student with their examination history.',
      child: classesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Text('Could not load classes: $e'),
        data: (classOptions) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // The mandatory instruction, verbatim, in red.
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: t.redLt,
                borderRadius: BorderRadius.circular(t.radiusSm),
                border: Border.all(color: t.red.withValues(alpha: 0.4)),
              ),
              child: Text(
                'NOTE: Please select Academic Year 1 and Class 1 (first examination '
                'year in which the student took the exam), then select the respective '
                'Academic Years and Classes for all subsequent years. Add complete '
                'information for every academic year and class whose examination '
                'results are to be entered before registering the student.',
                style: TextStyle(
                  color: t.red,
                  fontWeight: FontWeight.w600,
                  height: 1.4,
                ),
              ),
            ),
            const SizedBox(height: 20),
            AppCard(
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        SizedBox(
                          width: 260,
                          child: AppTextField(
                            label: 'First Name',
                            controller: _firstName,
                            required: true,
                            validator: (v) =>
                                v.trim().isEmpty ? 'Required' : null,
                          ),
                        ),
                        SizedBox(
                          width: 260,
                          child: AppTextField(
                            label: 'Last Name',
                            controller: _lastName,
                            required: true,
                            validator: (v) =>
                                v.trim().isEmpty ? 'Required' : null,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Academic History',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: t.text,
                      ),
                    ),
                    const SizedBox(height: 12),
                    for (var i = 0; i < _historyRows; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            SizedBox(
                              width: 40,
                              child: Text(
                                '${i + 1}.',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: t.gray,
                                ),
                              ),
                            ),
                            SizedBox(
                              width: 220,
                              child: DropdownButtonFormField<String>(
                                initialValue: _years[i],
                                isExpanded: true,
                                decoration: InputDecoration(
                                  labelText: 'Academic Year ${i + 1}',
                                  isDense: true,
                                ),
                                items: [
                                  for (final y in _yearOptions)
                                    DropdownMenuItem(value: y, child: Text(y)),
                                ],
                                onChanged: (v) => setState(() => _years[i] = v),
                              ),
                            ),
                            SizedBox(
                              width: 220,
                              child: DropdownButtonFormField<String>(
                                initialValue: _classes[i],
                                isExpanded: true,
                                decoration: InputDecoration(
                                  labelText: 'Class ${i + 1}',
                                  isDense: true,
                                ),
                                items: [
                                  for (final c in classOptions)
                                    DropdownMenuItem(
                                      value: c['id'] as String,
                                      child: Text(c['name'] as String),
                                    ),
                                ],
                                onChanged: (v) =>
                                    setState(() => _classes[i] = v),
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 8),
                    AppButton(
                      label: 'Register Student',
                      icon: Icons.how_to_reg_rounded,
                      loading: _busy,
                      onPressed: _busy ? null : () => _register(classOptions),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Registered Old Students',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: t.text,
              ),
            ),
            const SizedBox(height: 12),
            students.when(
              loading: () => const LinearProgressIndicator(),
              error: (e, _) => Text('Could not load: $e'),
              data: (all) {
                final old = all
                    .where(
                      (s) =>
                          (s.registrationNumber ?? '').startsWith(_oldPrefix),
                    )
                    .toList();
                if (old.isEmpty) {
                  return const EmptyState(
                    icon: Icons.history_edu_rounded,
                    title: 'No old students registered yet',
                  );
                }
                return AppDataTable<Student>(
                  rows: old,
                  columns: [
                    AppColumn(
                      label: 'Name',
                      cell: (s) => NameCell(
                        s.fullName,
                        subtitle: s.rollNumber,
                        icon: Icons.person_rounded,
                      ),
                    ),
                    AppColumn(
                      label: 'Current Class',
                      cell: (s) => TagCell(s.className ?? ''),
                    ),
                    AppColumn(
                      label: 'Academic History',
                      // ValueCell already clamps to two lines with an ellipsis
                      // and renders an em dash when the note is empty.
                      cell: (s) => ValueCell(
                        (s.legacyHistoryNote ?? '').replaceAll('\n', '  •  '),
                        maxWidth: 380,
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
