import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';


import '../../../../core/persistence/hive_boxes.dart';
import '../../../../core/persistence/json_box_store.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../attendance/domain/entities/class_info.dart';
import '../../../attendance/domain/entities/student_attendance.dart';
import '../../../attendance/presentation/controllers/attendance_providers.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/academic_calendar.dart';
import '../../domain/entities/exam.dart';
import '../controllers/exam_providers.dart';

/// A single overview for class performance, homework, quizzes and final marks.
/// It is deliberately separate from curriculum-specific exam setup pages.
///
/// The evaluation sheet behind each row reads the **real roster** of the
/// selected class (the shared attendance roster, which is the single source of
/// truth for who is in a class) and persists what is entered, keyed by
/// class/term/subject/assessment. It previously showed three hardcoded names
/// and held marks in a field that died with the page.
class ExamAssessmentPage extends ConsumerStatefulWidget {
  const ExamAssessmentPage({super.key});

  @override
  ConsumerState<ExamAssessmentPage> createState() => _ExamAssessmentPageState();
}

/// How many mark columns an evaluation sheet carries.
const _markColumns = 5;

/// The assessments whose marks make up a student's academic result. Homework
/// and term remarks are deliberately excluded from the average.
const _averagedAssessments = ['Class Performance', 'Quiz', 'Final Marks'];

class _ExamAssessmentPageState extends ConsumerState<ExamAssessmentPage> {
  String? _classId;
  String? _termId;

  @override
  Widget build(BuildContext context) {
    final classes =
        ref.watch(teacherClassesProvider).valueOrNull ?? const <ClassInfo>[];
    final terms = ref.watch(termsProvider).valueOrNull ?? const <Term>[];

    // Selections are resolved against the lists that actually loaded, so a
    // dropdown can never hold a value its items don't contain (which asserts)
    // and the page opens on a usable class instead of a blank one.
    final klass = classes.where((c) => c.id == _classId).firstOrNull ??
        classes.firstOrNull;
    final term = terms.where((t) => t.id == _termId).firstOrNull ??
        terms.firstOrNull;

    return PageScaffold(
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
                _select<Term>(
                  label: 'Exam name',
                  value: term,
                  options: terms,
                  labelOf: (t) => t.name,
                  emptyText: 'No terms in the academic calendar',
                  onChanged: (t) => setState(() => _termId = t?.id),
                ),
                _select<ClassInfo>(
                  label: 'Class',
                  value: klass,
                  options: classes,
                  labelOf: (c) => c.name,
                  emptyText: 'No classes available',
                  onChanged: (c) => setState(() => _classId = c?.id),
                ),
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
                  // Without a class there is no roster to evaluate, so the
                  // sheet stays shut rather than opening onto nothing.
                  onPressed: (klass == null || term == null)
                      ? null
                      : () => _openEvaluation(a, klass, term),
                  child: const Text('Open'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _select<T extends Object>({
    required String label,
    required T? value,
    required List<T> options,
    required String Function(T) labelOf,
    required String emptyText,
    required ValueChanged<T?> onChanged,
  }) => SizedBox(
    width: 260,
    child: DropdownButtonFormField<T>(
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        helperText: options.isEmpty ? emptyText : null,
      ),
      items: [
        for (final option in options)
          DropdownMenuItem(value: option, child: Text(labelOf(option))),
      ],
      onChanged: options.isEmpty ? null : onChanged,
    ),
  );

  /// Loads the class roster, then opens the evaluation sheet on it.
  Future<void> _openEvaluation(
    _Assessment assessment,
    ClassInfo klass,
    Term term,
  ) async {
    final result = await ref
        .read(attendanceRepositoryProvider)
        .rosterForClass(classId: klass.id, date: dateOnly(DateTime.now()));
    if (!mounted) return;
    final roster = result.getOrElse((_) => const <StudentAttendance>[]);

    final subjects =
        await ref.read(subjectCatalogProvider(klass.curriculumType).future);
    if (!mounted) return;

    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => _EvaluationDialog(
        assessment: assessment,
        klass: klass,
        term: term,
        roster: roster,
        subjects: subjects,
        teacherName:
            ref.read(authControllerProvider).valueOrNull?.fullName ?? '',
      ),
    );
    if (!mounted) return;
    if (saved ?? false) {
      AppSnackbar.success(context, '${assessment.name} marks saved.');
    }
  }
}

/// The evaluation sheet: one row per student, [_markColumns] mark boxes each,
/// and a running average across the assessments that count towards the result.
class _EvaluationDialog extends StatefulWidget {
  const _EvaluationDialog({
    required this.assessment,
    required this.klass,
    required this.term,
    required this.roster,
    required this.subjects,
    required this.teacherName,
  });

  final _Assessment assessment;
  final ClassInfo klass;
  final Term term;
  final List<StudentAttendance> roster;
  final List<ExamSubject> subjects;
  final String teacherName;

  @override
  State<_EvaluationDialog> createState() => _EvaluationDialogState();
}

class _EvaluationDialogState extends State<_EvaluationDialog> {
  late final TextEditingController _teacher = TextEditingController(
    text: widget.teacherName,
  );
  late String _subject =
      widget.subjects.firstOrNull?.subjectName ?? 'General';

  /// One row per student, in sheet order. Rebuilt whenever the subject changes,
  /// since each subject has its own sheet.
  var _rows = <_EvaluationRow>[];

  /// studentId → every mark recorded for this class/term/subject in the OTHER
  /// assessments that count towards the result.
  ///
  /// Read once per sheet, not once per cell: the average column used to reach
  /// into the store for all three assessments on every rebuild, so a single
  /// keystroke decoded the whole term's marks once per student.
  var _otherScores = <String, List<int>>{};

  @override
  void initState() {
    super.initState();
    _loadRows();
  }

  @override
  void dispose() {
    _teacher.dispose();
    _disposeRows();
    super.dispose();
  }

  void _disposeRows() {
    // The heaviest leak in the app: this sheet builds one controller per
    // student per mark column, and none of them used to be disposed — every
    // open added another full grid.
    for (final row in _rows) {
      for (final controller in row.controllers) {
        controller.dispose();
      }
    }
  }

  String _keyFor(String assessment) => evaluationSheetKey(
    classId: widget.klass.id,
    termId: widget.term.id,
    subject: _subject,
    assessment: assessment,
  );

  String get _sheetKey => _keyFor(widget.assessment.name);

  /// Merges the class roster with whatever was saved for this sheet: the
  /// roster decides who is on it, the saved marks fill it in, and students
  /// added by hand (who are in the save but not the roster) are kept at the
  /// end rather than being dropped on reopen.
  void _loadRows() {
    final saved = {
      for (final row in evaluationMarksStore.read(_sheetKey)) row.studentId: row,
    };
    final rows = <_EvaluationRow>[];
    for (final student in widget.roster) {
      rows.add(
        _EvaluationRow.from(
          studentId: student.studentId,
          rollNo: student.rollNo,
          name: student.studentName,
          marks: saved.remove(student.studentId)?.marks,
        ),
      );
    }
    for (final extra in saved.values) {
      rows.add(
        _EvaluationRow.from(
          studentId: extra.studentId,
          rollNo: extra.rollNo,
          name: extra.studentName,
          marks: extra.marks,
        ),
      );
    }
    _rows = rows;

    final other = <String, List<int>>{};
    for (final name in _averagedAssessments) {
      if (name == widget.assessment.name) continue;
      for (final saved in evaluationMarksStore.read(_keyFor(name))) {
        (other[saved.studentId] ??= []).addAll(
          saved.marks.map(int.tryParse).whereType<int>(),
        );
      }
    }
    _otherScores = other;
  }

  void _changeSubject(String subject) {
    setState(() {
      _disposeRows();
      _subject = subject;
      _loadRows();
    });
  }

  void _save() {
    persistInBackground(
      evaluationMarksStore.put(_sheetKey, [
        for (final row in _rows)
          SavedEvaluationMarks(
            studentId: row.studentId,
            rollNo: row.rollNo,
            studentName: row.name,
            marks: [for (final c in row.controllers) c.text.trim()],
          ),
      ]),
      '${widget.assessment.name} marks',
    );
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    // Sized to the viewport instead of a flat 760px: on a phone the sheet was
    // wider than the screen, so the mark boxes sat off the right edge and the
    // header labels collided.
    final screen = MediaQuery.sizeOf(context);
    final width = screen.width < 800 ? screen.width - 48 : 760.0;

    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      title: Text('${widget.assessment.name} evaluation'),
      content: SizedBox(
        width: width,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${widget.klass.name} · ${widget.term.name}'
                '${widget.assessment.maxMarks == 0 ? '' : ' · max ${widget.assessment.maxMarks} per column'}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              // Wrap, not Row: side by side when there is room, stacked when
              // there isn't.
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  SizedBox(
                    width: width < 520 ? width : (width - 12) / 2,
                    child: TextField(
                      controller: _teacher,
                      decoration: const InputDecoration(
                        labelText: 'Teacher name',
                      ),
                    ),
                  ),
                  SizedBox(
                    width: width < 520 ? width : (width - 12) / 2,
                    child: DropdownButtonFormField<String>(
                      initialValue: _subject,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Subject'),
                      items: [
                        for (final name in _subjectNames)
                          DropdownMenuItem(value: name, child: Text(name)),
                      ],
                      onChanged: (v) => _changeSubject(v ?? _subject),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (_rows.isEmpty)
                const EmptyState(
                  icon: Icons.people_outline_rounded,
                  title: 'No students in this class',
                  message: 'Add a student below to start the sheet.',
                )
              else
                // The grid is wider than a phone and always will be — so it
                // scrolls sideways inside the dialog rather than squeezing its
                // columns into each other.
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    columnSpacing: 18,
                    columns: [
                      const DataColumn(label: Text('Roll No.')),
                      const DataColumn(label: Text('Picture')),
                      const DataColumn(label: Text('Student Name')),
                      if (_isRemarks)
                        const DataColumn(label: Text('Remark'))
                      else ...[
                        for (var i = 1; i <= _markColumns; i++)
                          DataColumn(label: Text('Marks $i')),
                        const DataColumn(
                          label: Text('Average\nCP + Quiz + Final'),
                        ),
                      ],
                    ],
                    rows: [
                      for (final row in _rows) _dataRow(row),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        OutlinedButton.icon(
          onPressed: _addStudent,
          icon: const Icon(Icons.person_add_alt_1_outlined),
          label: const Text('Add Student'),
        ),
        FilledButton.icon(
          onPressed: _rows.isEmpty ? null : _save,
          icon: const Icon(Icons.save_outlined),
          label: Text(_isRemarks ? 'Save Remarks' : 'Save Marks'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    );
  }

  /// The subject list always contains the selected subject, so a class whose
  /// catalogue is empty still has a valid dropdown value.
  List<String> get _subjectNames => <String>{
    for (final s in widget.subjects) s.subjectName,
    _subject,
  }.toList();

  /// Term Remarks is a sentence per student, not a score — five digit-only
  /// boxes and an average made it the one row on this page nobody could fill in.
  bool get _isRemarks => widget.assessment.maxMarks == 0;

  DataRow _dataRow(_EvaluationRow row) => DataRow(
    cells: [
      DataCell(Text(row.rollNo)),
      DataCell(Avatar.forName(row.name, size: 28)),
      DataCell(Text(row.name)),
      if (_isRemarks)
        DataCell(
          SizedBox(
            width: 320,
            child: TextField(
              // The first slot doubles as the remark; the rest stay empty and
              // are saved alongside it, so the sheet keeps one shape on disk.
              controller: row.controllers.first,
              decoration: const InputDecoration(
                isDense: true,
                hintText: 'Teacher remark',
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 9,
                ),
              ),
            ),
          ),
        )
      else ...[
        for (final controller in row.controllers)
          DataCell(
            SizedBox(
              width: 54,
              child: TextField(
                controller: controller,
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  // Nothing above the assessment's own maximum can be entered.
                  _MaxValueFormatter(widget.assessment.maxMarks),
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
            _averageFor(row),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    ],
  );

  /// One student's mean across every Class Performance, Quiz and Final Marks
  /// value recorded for this class/term/subject — the sheet on screen counts
  /// live, the others come from what was saved.
  String _averageFor(_EvaluationRow row) {
    final scores = <int>[...?_otherScores[row.studentId]];
    if (_averagedAssessments.contains(widget.assessment.name)) {
      scores.addAll(
        row.controllers.map((c) => int.tryParse(c.text)).whereType<int>(),
      );
    }
    if (scores.isEmpty) return '—';
    final average =
        scores.reduce((total, score) => total + score) / scores.length;
    return average.toStringAsFixed(1);
  }

  Future<void> _addStudent() async {
    final student = await _showAddStudentDialog(context);
    if (student == null || !mounted) return;
    setState(() {
      _rows.add(
        _EvaluationRow.from(
          // Ad-hoc entries get their own id space so they can never collide
          // with a roster student's id.
          studentId: 'eval-${DateTime.now().microsecondsSinceEpoch}',
          rollNo: student.$1,
          name: student.$2,
          marks: null,
        ),
      );
    });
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

/// Rejects a numeric entry above [max], so a 20-mark column cannot be given
/// 200 — the sheet used to accept any number of digits and average them in.
class _MaxValueFormatter extends TextInputFormatter {
  const _MaxValueFormatter(this.max);

  final int max;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.isEmpty) return newValue;
    final value = int.tryParse(newValue.text);
    return (value == null || value > max) ? oldValue : newValue;
  }
}

/// One editable line of the sheet.
class _EvaluationRow {
  _EvaluationRow.from({
    required this.studentId,
    required this.rollNo,
    required this.name,
    required List<String>? marks,
  }) : controllers = [
         for (var i = 0; i < _markColumns; i++)
           TextEditingController(
             text: (marks != null && i < marks.length) ? marks[i] : '',
           ),
       ];

  final String studentId;
  final String rollNo;
  final String name;
  final List<TextEditingController> controllers;
}

/// One saved line of an evaluation sheet.
class SavedEvaluationMarks {
  const SavedEvaluationMarks({
    required this.studentId,
    required this.rollNo,
    required this.studentName,
    required this.marks,
  });

  final String studentId;
  final String rollNo;
  final String studentName;
  final List<String> marks;

  Map<String, dynamic> toJson() => {
    'studentId': studentId,
    'rollNo': rollNo,
    'studentName': studentName,
    'marks': marks,
  };

  static SavedEvaluationMarks fromJson(Map<String, dynamic> json) =>
      SavedEvaluationMarks(
        studentId: json['studentId'] as String,
        rollNo: json['rollNo'] as String? ?? '—',
        studentName: json['studentName'] as String? ?? '—',
        marks: [for (final m in (json['marks'] as List? ?? const [])) '$m'],
      );
}

/// Which sheet a set of marks belongs to. Marks used to be filed under the
/// assessment name alone, so every class, term and subject shared one grid.
String evaluationSheetKey({
  required String classId,
  required String termId,
  required String subject,
  required String assessment,
}) => '$classId|$termId|$subject|$assessment';

/// The evaluation sheets, one list of student lines per [evaluationSheetKey].
final evaluationMarksStore = JsonListStore<SavedEvaluationMarks>(
  HiveBoxes.evaluationMarks,
  encode: (m) => m.toJson(),
  decode: SavedEvaluationMarks.fromJson,
);

class _Assessment {
  const _Assessment(this.name, this.description, this.maxMarks);
  final String name, description;
  final int maxMarks;
}
