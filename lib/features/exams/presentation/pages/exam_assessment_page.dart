import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/widgets/widgets.dart';

/// A single overview for class performance, homework, quizzes and final marks.
/// It is deliberately separate from curriculum-specific exam setup pages.
class ExamAssessmentPage extends StatefulWidget {
  const ExamAssessmentPage({super.key});

  @override
  State<ExamAssessmentPage> createState() => _ExamAssessmentPageState();
}

class _ExamAssessmentPageState extends State<ExamAssessmentPage> {
  String _className = 'Grade 8';
  String _section = 'A';
  String _term = '3rd Term 2026-2027';
  final Map<String, List<List<String>>> _savedMarks = {};
  final List<(String, String)> _evaluationStudents = [
    ('101', 'Ali Khan'),
    ('102', 'Sara Ahmed'),
    ('103', 'Hamza Malik'),
  ];

  @override
  Widget build(BuildContext context) => PageScaffold(
    title: 'Exams & Assessments',
    subtitle:
        'Open class performance, homework, quiz, or final-mark evaluation.',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppCard(
          child: Wrap(
            spacing: 14,
            runSpacing: 12,
            children: [
              _select('Exam name', _term, const [
                '1st Term 2026-2027',
                '2nd Term 2026-2027',
                '3rd Term 2026-2027',
              ], (v) => setState(() => _term = v!)),
              _select('Class', _className, const [
                'Grade 7',
                'Grade 8',
                'Grade 9',
              ], (v) => setState(() => _className = v!)),
              _select('Section', _section, const [
                'A',
                'B',
                'C',
              ], (v) => setState(() => _section = v!)),
            ],
          ),
        ),
        const SizedBox(height: 16),
        AppDataTable<_Assessment>(
          rows: const [
            _Assessment(
              'Class Performance',
              'Continuous class participation and activities',
              20,
            ),
            _Assessment('Homework', 'Homework and assignments', 10),
            _Assessment('Quiz', 'Short subject quizzes', 20),
            _Assessment('Final Marks', 'Final examination', 50),
            _Assessment('Term Remarks', 'Teacher term remarks', 0),
          ],
          columns: [
            AppColumn(label: 'Assessment', cell: (a) => Text(a.name)),
            AppColumn(label: 'Description', cell: (a) => Text(a.description)),
            AppColumn(
              label: 'Max Marks',
              cell: (a) => Text(a.maxMarks == 0 ? '—' : '${a.maxMarks}'),
            ),
            AppColumn(
              label: 'Action',
              cell: (a) => FilledButton.tonal(
                onPressed: () => _openEvaluation(a),
                child: const Text('Open'),
              ),
            ),
          ],
        ),
      ],
    ),
  );

  Widget _select(
    String label,
    String value,
    List<String> options,
    ValueChanged<String?> changed,
  ) => SizedBox(
    width: 210,
    child: DropdownButtonFormField<String>(
      initialValue: value,
      decoration: InputDecoration(labelText: label),
      items: options
          .map((item) => DropdownMenuItem(value: item, child: Text(item)))
          .toList(),
      onChanged: changed,
    ),
  );

  void _openEvaluation(_Assessment assessment) {
    final teacher = TextEditingController(text: 'Ms. Ayesha');
    String subject = 'Mathematics';
    final students = List<(String, String)>.from(_evaluationStudents);
    final initialMarks = _savedMarks[assessment.name] ??
        List.generate(
          students.length,
          (_) => List.filled(5, ''),
        );
    final markControllers = [
      for (final row in initialMarks)
        [for (final mark in row) TextEditingController(text: mark)],
    ];
    showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text('${assessment.name} evaluation'),
          content: SizedBox(
            width: 760,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: teacher,
                          decoration: const InputDecoration(
                            labelText: 'Teacher name',
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: subject,
                          decoration: const InputDecoration(
                            labelText: 'Subject',
                          ),
                          items: const ['Mathematics', 'English', 'Science']
                              .map(
                                (s) =>
                                    DropdownMenuItem(value: s, child: Text(s)),
                              )
                              .toList(),
                          onChanged: (v) =>
                              setState(() => subject = v ?? subject),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  DataTable(
                    columns: const [
                      DataColumn(label: Text('Roll No.')),
                      DataColumn(label: Text('Picture')),
                      DataColumn(label: Text('Student Name')),
                      DataColumn(label: Text('Marks 1')),
                      DataColumn(label: Text('Marks 2')),
                      DataColumn(label: Text('Marks 3')),
                      DataColumn(label: Text('Marks 4')),
                      DataColumn(label: Text('Marks 5')),
                      DataColumn(label: Text('Average\nCP + Quiz + Final')),
                    ],
                    rows: [
                      for (final (studentIndex, student) in students.indexed)
                        DataRow(
                          cells: [
                            DataCell(Text(student.$1)),
                            DataCell(
                              const CircleAvatar(
                                radius: 14,
                                child: Icon(Icons.person, size: 16),
                              ),
                            ),
                            DataCell(Text(student.$2)),
                            for (var i = 0; i < 5; i++)
                              DataCell(
                                SizedBox(
                                  width: 54,
                                  child: TextField(
                                    controller: markControllers[studentIndex][i],
                                    keyboardType: TextInputType.number,
                                    textAlign: TextAlign.center,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly,
                                    ],
                                    onChanged: (_) => setState(() {}),
                                    decoration: const InputDecoration(
                                      isDense: true,
                                      contentPadding: EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 9,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            DataCell(
                              Text(
                                _averageForStudent(
                                  studentIndex,
                                  assessment.name,
                                  markControllers[studentIndex],
                                ),
                                style: const TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          actions: [
            OutlinedButton.icon(
              onPressed: () async {
                final student = await _showAddStudentDialog(context);
                if (student == null) return;
                setState(() {
                  students.add(student);
                  _evaluationStudents.add(student);
                  markControllers.add([
                    for (var i = 0; i < 5; i++) TextEditingController(),
                  ]);
                });
              },
              icon: const Icon(Icons.person_add_alt_1_outlined),
              label: const Text('Add Student'),
            ),
            FilledButton.icon(
              onPressed: () {
                _savedMarks[assessment.name] = [
                  for (final row in markControllers)
                    [for (final controller in row) controller.text],
                ];
                Navigator.pop(context);
                ScaffoldMessenger.of(this.context).showSnackBar(
                  SnackBar(content: Text('${assessment.name} marks saved.')),
                );
              },
              icon: const Icon(Icons.save_outlined),
              label: const Text('Save Marks'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        ),
      ),
    ).whenComplete(() {
      // The heaviest leak in the app: this dialog builds one controller per
      // student per mark column (5 × roster size), plus the teacher field, and
      // none of them were disposed — every open added another full grid.
      teacher.dispose();
      for (final row in markControllers) {
        for (final controller in row) {
          controller.dispose();
        }
      }
    });
  }

  /// Computes one student's mean from all entered Class Performance, Quiz,
  /// and Final Marks values. Homework and term remarks are intentionally not
  /// part of the academic result average.
  String _averageForStudent(
    int studentIndex,
    String activeAssessment,
    List<TextEditingController> activeMarks,
  ) {
    const assessmentNames = ['Class Performance', 'Quiz', 'Final Marks'];
    final scores = <int>[];
    for (final name in assessmentNames) {
      final values = name == activeAssessment
          ? activeMarks.map((controller) => controller.text).toList()
          : studentIndex < (_savedMarks[name]?.length ?? 0)
              ? _savedMarks[name]![studentIndex]
              : const <String>[];
      scores.addAll(values.map(int.tryParse).whereType<int>());
    }
    if (scores.isEmpty) return '—';
    final average = scores.reduce((total, score) => total + score) / scores.length;
    return average.toStringAsFixed(1);
  }

  Future<(String, String)?> _showAddStudentDialog(BuildContext context) async {
    final rollNumber = TextEditingController();
    final name = TextEditingController();
    final student = await showDialog<(String, String)>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Student to Evaluation'),
        content: SizedBox(
          width: 360,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(
              controller: rollNumber,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Roll Number'),
            ),
            TextField(
              controller: name,
              decoration: const InputDecoration(labelText: 'Student Name'),
            ),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              if (rollNumber.text.trim().isNotEmpty && name.text.trim().isNotEmpty) {
                Navigator.pop(context, (rollNumber.text.trim(), name.text.trim()));
              }
            },
            child: const Text('Add Student'),
          ),
        ],
      ),
    );
    rollNumber.dispose();
    name.dispose();
    return student;
  }
}

class _Assessment {
  const _Assessment(this.name, this.description, this.maxMarks);
  final String name, description;
  final int maxMarks;
}
