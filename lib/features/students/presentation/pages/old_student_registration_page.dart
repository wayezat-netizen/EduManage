/// Old Student Registration (audit §B.8: "Pre System Students Registration,
/// Board & Cambridge Only") — legacy-data backfill for a student's exam history
/// predating this system. NOT re-enrollment: it attaches a free-text legacy
/// history note to an existing student.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/student.dart';
import '../controllers/student_providers.dart';

class OldStudentRegistrationPage extends ConsumerStatefulWidget {
  const OldStudentRegistrationPage({super.key});

  @override
  ConsumerState<OldStudentRegistrationPage> createState() =>
      _OldStudentRegistrationPageState();
}

class _OldStudentRegistrationPageState
    extends ConsumerState<OldStudentRegistrationPage> {
  String? _studentId;
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final id = _studentId;
    if (id == null || _note.text.trim().isEmpty) return;
    final messenger = ScaffoldMessenger.of(context);
    await ref
        .read(studentRepositoryProvider)
        .setLegacyHistory(id: id, note: _note.text.trim());
    ref.invalidate(studentsProvider);
    if (!mounted) return;
    _note.clear();
    setState(() => _studentId = null);
    messenger.showSnackBar(
      const SnackBar(content: Text('Legacy exam history saved.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final students = ref.watch(studentsProvider);
    return PageScaffold(
      title: 'Old Student Registration',
      subtitle:
          'Board & Cambridge only — backfill a student\'s pre-system exam history.',
      child: AppCard(
        child: students.when(
          loading: () => const LinearProgressIndicator(),
          error: (e, _) => Text('Could not load students: $e'),
          data: (all) {
            final board = all
                .where((s) =>
                    s.status == 'active' &&
                    (s.sectionId == 'sec-board' ||
                        s.sectionId == 'sec-cambridge'))
                .toList();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: _studentId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Student (Board / Cambridge)',
                    isDense: true,
                  ),
                  items: [
                    for (final Student s in board)
                      DropdownMenuItem(
                        value: s.id,
                        child: Text('${s.fullName} — ${s.sectionName ?? ''}'),
                      ),
                  ],
                  onChanged: (v) => setState(() => _studentId = v),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _note,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Legacy exam history',
                    hintText:
                        'e.g. Matric 2018 — 82%, board roll #12345 (pre-system)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton.icon(
                    onPressed: _studentId == null ? null : _save,
                    icon: const Icon(Icons.save_rounded),
                    label: const Text('Save History'),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
