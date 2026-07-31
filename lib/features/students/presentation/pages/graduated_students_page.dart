/// Graduated Students (audit §B.2) — a searchable roster of students whose
/// lifecycle status is `graduated`. Filterable by Graduation Year, Roll Number
/// and Student Name; every row can open the full read-only profile. Reads from
/// the persisted student repository.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/widgets.dart';
import '../../data/repositories/mock/mock_student_data.dart' show StudentStatus;
import '../../domain/entities/student.dart';
import '../controllers/student_providers.dart';
import '../widgets/student_detail_dialog.dart';

class GraduatedStudentsPage extends ConsumerStatefulWidget {
  const GraduatedStudentsPage({super.key});

  @override
  ConsumerState<GraduatedStudentsPage> createState() =>
      _GraduatedStudentsPageState();
}

class _GraduatedStudentsPageState extends ConsumerState<GraduatedStudentsPage> {
  final _roll = TextEditingController();
  final _name = TextEditingController();
  int? _year;

  // Applied filter snapshot (updated by Search / Go).
  int? _appliedYear;
  String _appliedRoll = '';
  String _appliedName = '';

  @override
  void dispose() {
    _roll.dispose();
    _name.dispose();
    super.dispose();
  }

  void _applySearch() => setState(() {
    _appliedRoll = _roll.text.trim().toLowerCase();
    _appliedName = _name.text.trim().toLowerCase();
    _appliedYear = _year;
  });

  void _go() => setState(() => _appliedYear = _year);

  bool _matches(Student s) {
    if (_appliedYear != null && s.graduationYear != _appliedYear) return false;
    if (_appliedRoll.isNotEmpty &&
        !(s.rollNumber ?? '').toLowerCase().contains(_appliedRoll)) {
      return false;
    }
    if (_appliedName.isNotEmpty &&
        !s.fullName.toLowerCase().contains(_appliedName)) {
      return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final students = ref.watch(studentsProvider);
    return PageScaffold(
      title: 'Graduated Students',
      subtitle: 'Search the graduated roster by year, roll number or name.',
      child: AsyncView<List<Student>>(
        value: students,
        refresh: studentsProvider,
        emptyIcon: Icons.school_rounded,
        emptyTitle: 'No graduated students',
        builder: (all) {
          final graduated = all
              .where((s) => s.status == StudentStatus.graduated)
              .toList();
          final years =
              graduated
                  .map((s) => s.graduationYear)
                  .whereType<int>()
                  .toSet()
                  .toList()
                ..sort((a, b) => b.compareTo(a));
          final rows = graduated.where(_matches).toList();

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SearchBar(
                yearOptions: years,
                year: _year,
                roll: _roll,
                name: _name,
                onYearChanged: (v) => setState(() => _year = v),
                onSearch: _applySearch,
                onGo: _go,
              ),
              const SizedBox(height: 16),
              if (rows.isEmpty)
                const EmptyState(
                  icon: Icons.search_off_rounded,
                  title: 'No graduated students match your search',
                )
              else
                AppDataTable<Student>(
                  rows: rows,
                  columns: [
                    AppColumn(
                      label: 'Name',
                      cell: (s) => NameCell(
                        s.fullName,
                        subtitle: s.rollNumber,
                        icon: Icons.school_rounded,
                      ),
                    ),
                    AppColumn(
                      label: 'Class',
                      cell: (s) => TagCell(s.className ?? ''),
                    ),
                    AppColumn(
                      label: 'Graduation Year',
                      numeric: true,
                      cell: (s) => s.graduationYear == null
                          ? const ValueCell(null)
                          : CountCell(s.graduationYear!),
                    ),
                    AppColumn(
                      label: '',
                      cell: (s) => RowActions([
                        RowAction(
                          icon: Icons.person_search_rounded,
                          tooltip: 'View profile',
                          onPressed: () => showStudentDetail(context, s),
                        ),
                      ]),
                    ),
                  ],
                ),
            ],
          );
        },
      ),
    );
  }
}

class _SearchBar extends StatelessWidget {
  const _SearchBar({
    required this.yearOptions,
    required this.year,
    required this.roll,
    required this.name,
    required this.onYearChanged,
    required this.onSearch,
    required this.onGo,
  });

  final List<int> yearOptions;
  final int? year;
  final TextEditingController roll;
  final TextEditingController name;
  final ValueChanged<int?> onYearChanged;
  final VoidCallback onSearch;
  final VoidCallback onGo;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        SizedBox(
          width: 190,
          child: DropdownButtonFormField<int?>(
            initialValue: year,
            decoration: const InputDecoration(
              labelText: 'Graduation Year',
              isDense: true,
            ),
            items: [
              const DropdownMenuItem(value: null, child: Text('All years')),
              for (final y in yearOptions)
                DropdownMenuItem(value: y, child: Text('$y')),
            ],
            onChanged: onYearChanged,
          ),
        ),
        AppButton(
          label: 'Go',
          icon: Icons.arrow_forward_rounded,
          variant: AppButtonVariant.ghost,
          onPressed: onGo,
        ),
        SizedBox(
          width: 180,
          child: AppTextField(label: 'Roll Number', controller: roll),
        ),
        SizedBox(
          width: 200,
          child: AppTextField(label: 'Student Name', controller: name),
        ),
        AppButton(
          label: 'Search',
          icon: Icons.search_rounded,
          onPressed: onSearch,
        ),
      ],
    );
  }
}
