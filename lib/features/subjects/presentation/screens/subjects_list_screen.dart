import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../data/subject_model.dart';
import '../../data/subjects_repository.dart';

class SubjectsListScreen extends StatefulWidget {
  const SubjectsListScreen({super.key});

  @override
  State<SubjectsListScreen> createState() => _SubjectsListScreenState();
}

class _SubjectsListScreenState extends State<SubjectsListScreen> {
  late final SubjectsRepository _repo = SubjectsRepository();

  final _searchController = TextEditingController();
  late Future<List<SubjectModel>> _future;

  @override
  void initState() {
    super.initState();
    _future = _repo.fetchSubjects();
  }

  void _reload({String? search}) {
    setState(() => _future = _repo.fetchSubjects(searchTerm: search));
  }

  void _goToEdit(SubjectModel subject) {
    context.go('/admin/subjects/edit/${subject.id}', extra: subject);
  }

  void _goToAdd() {
    context.go('/admin/subjects/add');
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;

    return Scaffold(
      backgroundColor: t.bg2,
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Subjects',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: t.text,
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: _goToAdd,
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Add Subject'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: t.royal,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: 320,
              child: TextField(
                controller: _searchController,
                onSubmitted: (v) => _reload(search: v),
                decoration: InputDecoration(
                  hintText: 'Search subjects...',
                  prefixIcon: const Icon(Icons.search),
                  filled: true,
                  fillColor: t.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: t.border),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Expanded(
              child: FutureBuilder<List<SubjectModel>>(
                future: _future,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return Center(
                      child: Text(
                        'Error loading subjects: ${snapshot.error}',
                        style: TextStyle(color: t.text),
                      ),
                    );
                  }
                  final subjects = snapshot.data ?? [];
                  if (subjects.isEmpty) {
                    return Center(
                      child: Text(
                        'No subjects found',
                        style: TextStyle(color: t.gray),
                      ),
                    );
                  }
                  return _SubjectsTable(subjects: subjects, onEdit: _goToEdit);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SubjectsTable extends StatelessWidget {
  const _SubjectsTable({required this.subjects, required this.onEdit});

  final List<SubjectModel> subjects;
  final ValueChanged<SubjectModel> onEdit;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;

    return Container(
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: t.border),
      ),
      child: SingleChildScrollView(
        child: DataTable(
          headingRowColor: WidgetStatePropertyAll(t.bg2),
          columns: const [
            DataColumn(label: Text('Subject Name')),
            DataColumn(label: Text('Class')),
            DataColumn(label: Text('Section')),
            DataColumn(label: Text('Teacher')),
            DataColumn(label: Text('Status')),
            DataColumn(label: Text('Action')),
          ],
          rows: subjects.map((s) {
            return DataRow(
              cells: [
                DataCell(
                  Text(
                    s.name,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: t.text,
                    ),
                  ),
                ),
                DataCell(Text(s.className, style: TextStyle(color: t.text))),
                DataCell(Text(s.sectionName, style: TextStyle(color: t.text))),
                DataCell(
                  Text(s.teacherName ?? '—', style: TextStyle(color: t.text)),
                ),
                DataCell(_StatusChip(status: s.status)),
                DataCell(
                  TextButton(
                    onPressed: () => onEdit(s),
                    child: Text('Edit', style: TextStyle(color: t.royal)),
                  ),
                ),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final isActive = status.toLowerCase() == 'active';
    final color = isActive ? t.green : Colors.redAccent;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
      ),
    );
  }
}
