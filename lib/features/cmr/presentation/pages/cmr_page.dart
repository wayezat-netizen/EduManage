/// Class Management Report (CMR) — the monthly sheet a subject teacher fills
/// in per class: four monthly tests, attendance, presentation and
/// assignment/project (each total + obtained), the copy / homework /
/// responsive judgements, and a remark.
///
/// Class, month, teacher and subject choose the sheet; the class roster is
/// loaded from the shared roster and merged with whatever was saved before, so
/// an existing report opens filled in and ready to edit.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/cmr_record.dart';
import '../controllers/cmr_providers.dart';

/// How many months back the month picker offers.
const _monthChoices = 18;

class CmrPage extends ConsumerStatefulWidget {
  const CmrPage({super.key});

  @override
  ConsumerState<CmrPage> createState() => _CmrPageState();
}

class _CmrPageState extends ConsumerState<CmrPage> {
  String? _classId;
  String _className = '';
  late String _month = cmrMonthKey(DateTime.now());
  String? _teacherName;
  String? _subjectName;

  bool _saving = false;

  /// Edit buffer for the sheet currently on screen, keyed by student id. Null
  /// until a sheet has been loaded for the current selection.
  Map<String, _RowDraft>? _draft;

  /// The selection [_draft] was built for, so a change of class/month/subject
  /// discards the previous sheet's edits instead of writing them to the new
  /// one.
  CmrSheetKey? _draftKey;

  /// Bumped on every save so the buffer is rebuilt from what the store
  /// actually returned, instead of the copy that was on screen when the save
  /// was issued.
  int _reloadToken = 0;
  int _draftToken = -1;

  @override
  void dispose() {
    _disposeDraft();
    super.dispose();
  }

  void _disposeDraft() {
    for (final row in _draft?.values ?? const <_RowDraft>[]) {
      row.dispose();
    }
    _draft = null;
  }

  CmrSheetKey? get _sheetKey {
    final classId = _classId;
    final subject = _subjectName;
    if (classId == null || classId.isEmpty || subject == null) return null;
    return CmrSheetKey(classId: classId, month: _month, subjectName: subject);
  }

  List<String> get _monthOptions {
    final now = DateTime.now();
    return [
      for (var i = 0; i < _monthChoices; i++)
        cmrMonthKey(DateTime(now.year, now.month - i)),
    ];
  }

  /// Builds (or rebuilds) the edit buffer from the roster + whatever is saved.
  ///
  /// The roster is the row set — every student in the class gets a line even
  /// when nothing was saved for them — and saved values are merged onto it by
  /// student id.
  void _syncDraft(
    CmrSheetKey key,
    List<CmrStudent> students,
    List<CmrRecord> saved,
  ) {
    if (_draftKey == key && _draftToken == _reloadToken && _draft != null) {
      return;
    }
    _disposeDraft();
    final savedById = {for (final r in saved) r.studentId: r};
    final draft = <String, _RowDraft>{};
    for (var i = 0; i < students.length; i++) {
      final s = students[i];
      draft[s.id] = _RowDraft.from(savedById[s.id]);
    }
    // A saved row whose student has since left the class must still be
    // visible, otherwise saving would silently delete their record.
    for (final r in saved) {
      draft.putIfAbsent(r.studentId, () => _RowDraft.from(r));
    }
    _draft = draft;
    _draftKey = key;
    _draftToken = _reloadToken;
  }

  /// Every row currently on screen, roster order first then any saved-only
  /// students, as records ready to persist.
  List<CmrRecord> _collect(
    CmrSheetKey key,
    List<CmrStudent> students,
    List<CmrRecord> saved,
  ) {
    final draft = _draft ?? const <String, _RowDraft>{};
    final savedById = {for (final r in saved) r.studentId: r};
    final ordered = <({String id, String name, String roll})>[
      for (final s in students) (id: s.id, name: s.name, roll: s.rollNo),
      for (final r in saved)
        if (!students.any((s) => s.id == r.studentId))
          (id: r.studentId, name: r.studentName, roll: r.rollNo),
    ];
    final out = <CmrRecord>[];
    for (var i = 0; i < ordered.length; i++) {
      final row = ordered[i];
      final d = draft[row.id];
      if (d == null) continue;
      out.add(
        d.toRecord(
          id: savedById[row.id]?.id ?? 'cmr-${key.classId}-${key.month}-${row.id}',
          schoolId: savedById[row.id]?.schoolId ?? '',
          key: key,
          className: _className,
          teacherName: _teacherName ?? '',
          subjectName: key.subjectName,
          studentId: row.id,
          studentName: row.name,
          rollNo: row.roll,
          serialNo: i + 1,
        ),
      );
    }
    return out;
  }

  Future<void> _save(
    CmrSheetKey key,
    List<CmrStudent> students,
    List<CmrRecord> saved,
  ) async {
    if (_teacherName == null || _teacherName!.isEmpty) {
      AppSnackbar.warning(context, 'Choose the teacher before saving.');
      return;
    }
    final records = _collect(key, students, saved);
    if (records.every((r) => r.isBlank)) {
      AppSnackbar.warning(
        context,
        'Enter at least one value before saving the report.',
      );
      return;
    }
    setState(() => _saving = true);
    try {
      await ref.read(cmrRepositoryProvider).saveSheet(key, records);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      AppSnackbar.error(context, 'Could not save the report: $e');
      return;
    }
    if (!mounted) return;
    setState(() => _saving = false);
    // Drop the buffer so the sheet is rebuilt from what was actually stored —
    // a save that silently dropped a value must show up here, not next month.
    _disposeDraft();
    _draftKey = null;
    _reloadToken++;
    ref.invalidate(cmrSheetProvider(key));
    AppSnackbar.success(
      context,
      'CMR saved for $_className — ${cmrMonthLabel(key.month)} '
      '(${key.subjectName}).',
    );
  }

  @override
  Widget build(BuildContext context) {
    final classesAsync = ref.watch(cmrClassOptionsProvider);
    final key = _sheetKey;

    return PageScaffold(
      title: 'Class Management Report (CMR)',
      subtitle:
          'Monthly tests, attendance, presentation, assignment and conduct — '
          'one sheet per class, month and subject.',
      icon: Icons.fact_check_rounded,
      actions: [
        if (key != null)
          AppButton(
            label: 'Save Report',
            icon: Icons.save_rounded,
            loading: _saving,
            onPressed: _saving ? null : () => _saveFromState(key),
          ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppCard(child: _selectors(classesAsync)),
          const SizedBox(height: 16),
          if (key == null)
            const EmptyState(
              icon: Icons.fact_check_outlined,
              title: 'Choose a class, month and subject',
              message:
                  'Pick the class, month, teacher and subject above to open '
                  'that report sheet.',
            )
          else
            _sheet(key),
        ],
      ),
    );
  }

  /// Reads the roster + saved sheet that are already in the provider cache and
  /// hands them to [_save]. The button lives in the page header, above the
  /// widget that watches them.
  void _saveFromState(CmrSheetKey key) {
    final rosterAsync = ref.read(cmrClassRosterProvider(key.classId));
    final sheetAsync = ref.read(cmrSheetProvider(key));
    final students = rosterAsync.valueOrNull ?? const <CmrStudent>[];
    final saved = sheetAsync.valueOrNull;
    // The edit buffer only exists once the sheet has finished loading; saving
    // before then would write an empty sheet over a real one.
    if (saved == null ||
        _draft == null ||
        rosterAsync.isLoading ||
        sheetAsync.isLoading) {
      AppSnackbar.warning(context, 'The report is still loading.');
      return;
    }
    if (students.isEmpty && saved.isEmpty) {
      AppSnackbar.warning(context, 'This class has no students to report on.');
      return;
    }
    _save(key, students, saved);
  }

  Widget _selectors(AsyncValue<List<Map<String, dynamic>>> classesAsync) {
    final teachersAsync = ref.watch(cmrTeacherOptionsProvider);
    final subjectsAsync = ref.watch(cmrSubjectOptionsProvider);

    final classes = classesAsync.valueOrNull ?? const [];
    final teachers = teachersAsync.valueOrNull ?? const [];
    final subjects = subjectsAsync.valueOrNull ?? const [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (classesAsync.hasError)
          AlertBanner(
            title: 'Could not load classes',
            message: '${classesAsync.error}',
          ),
        AppToolbar(
          compact: true,
          filterWidth: 200,
          filters: [
            AppFilterDropdown<String>(
              label: 'Class',
              icon: Icons.class_rounded,
              value: _classId,
              allLabel: 'Select class',
              items: [
                for (final c in classes)
                  (c['id'] as String, '${c['name']}'),
              ],
              onChanged: (v) => setState(() {
                _classId = v;
                _className = v == null
                    ? ''
                    : '${classes.firstWhere(
                        (c) => c['id'] == v,
                        orElse: () => {'name': ''},
                      )['name']}';
                _disposeDraft();
                _draftKey = null;
              }),
            ),
            AppFilterDropdown<String>(
              label: 'Month',
              icon: Icons.calendar_month_rounded,
              value: _month,
              allLabel: 'Select month',
              items: [for (final m in _monthOptions) (m, cmrMonthLabel(m))],
              onChanged: (v) => setState(() {
                _month = v ?? cmrMonthKey(DateTime.now());
                _disposeDraft();
                _draftKey = null;
              }),
            ),
            AppFilterDropdown<String>(
              label: 'Teacher Name',
              icon: Icons.person_rounded,
              value: _teacherName,
              allLabel: 'Select teacher',
              items: [for (final s in teachers) (s.fullName, s.fullName)],
              onChanged: (v) => setState(() => _teacherName = v),
            ),
            AppFilterDropdown<String>(
              label: 'Subject',
              icon: Icons.menu_book_rounded,
              value: _subjectName,
              allLabel: 'Select subject',
              items: [for (final s in subjects) (s, s)],
              onChanged: (v) => setState(() {
                _subjectName = v;
                _disposeDraft();
                _draftKey = null;
              }),
            ),
          ],
        ),
      ],
    );
  }

  Widget _sheet(CmrSheetKey key) {
    final rosterAsync = ref.watch(cmrClassRosterProvider(key.classId));
    final sheetAsync = ref.watch(cmrSheetProvider(key));

    if (rosterAsync.hasError) {
      return EmptyState(
        icon: Icons.error_outline_rounded,
        title: 'Could not load the class roster',
        message: '${rosterAsync.error}',
      );
    }
    if (sheetAsync.hasError) {
      return EmptyState(
        icon: Icons.error_outline_rounded,
        title: 'Could not load the saved report',
        message: '${sheetAsync.error}',
      );
    }
    final students = rosterAsync.valueOrNull;
    final saved = sheetAsync.valueOrNull;
    // `isLoading` and not just a null value: after a save the provider is
    // refreshing and still holds the *previous* rows. Rendering those would
    // rebuild the sheet from pre-save data and hide anything the store
    // normalised away.
    if (students == null ||
        saved == null ||
        rosterAsync.isLoading ||
        sheetAsync.isLoading) {
      return const TableSkeleton(rows: 8);
    }
    if (students.isEmpty && saved.isEmpty) {
      return const EmptyState(
        icon: Icons.groups_outlined,
        title: 'No students in this class',
        message:
            'Admit students into this class first — the report lists the '
            'class roster.',
      );
    }

    // Built during build on purpose: the roster and the saved sheet are the
    // inputs, and both arrive asynchronously. `_syncDraft` is a no-op once the
    // buffer for this selection exists, so typing never resets.
    _syncDraft(key, students, saved);

    final rows = <({String id, String name, String roll})>[
      for (final s in students) (id: s.id, name: s.name, roll: s.rollNo),
      for (final r in saved)
        if (!students.any((s) => s.id == r.studentId))
          (id: r.studentId, name: r.studentName, roll: r.rollNo),
    ];

    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: _sheetHeading(key, saved.isNotEmpty),
          ),
          // The sheet is genuinely wide (20 columns); it scrolls inside its own
          // viewport so the page itself never scrolls sideways.
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: _grid(rows),
          ),
        ],
      ),
    );
  }

  Widget _sheetHeading(CmrSheetKey key, bool hasSaved) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Row(
      children: [
        Expanded(
          child: Text(
            '$_className · ${cmrMonthLabel(key.month)} · ${key.subjectName}'
            '${_teacherName == null ? '' : ' · $_teacherName'}',
            style: TextStyle(fontWeight: FontWeight.w700, color: t.text),
          ),
        ),
        StatusBadge(
          hasSaved ? 'Saved report — editing' : 'New report',
          tone: hasSaved ? BadgeTone.success : BadgeTone.info,
        ),
      ],
    );
  }

  Widget _grid(List<({String id, String name, String roll})> rows) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _headerRow(t),
        for (var i = 0; i < rows.length; i++) _bodyRow(t, i, rows[i]),
      ],
    );
  }

  // ── Column widths, shared by the header and every body row ───────────────
  static const _wSerial = 46.0;
  static const _wName = 190.0;
  static const _wScore = 56.0;
  static const _wFlag = 104.0;
  static const _wRemarks = 190.0;

  Widget _headerRow(AppTokens t) {
    Widget cell(String text, double width, {bool leading = false}) => Container(
      width: width,
      height: 46,
      alignment: leading ? Alignment.centerLeft : Alignment.center,
      padding: EdgeInsets.symmetric(horizontal: leading ? 12 : 4),
      decoration: BoxDecoration(
        border: Border(right: BorderSide(color: t.border)),
      ),
      child: Text(
        text,
        textAlign: leading ? TextAlign.left : TextAlign.center,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: t.text,
        ),
      ),
    );

    return Container(
      color: t.bg2,
      child: Row(
        children: [
          cell('S.No', _wSerial),
          cell('Name Of Student', _wName, leading: true),
          for (var i = 1; i <= cmrTestCount; i++) ...[
            cell('T$i T:', _wScore),
            cell('T$i Ob:', _wScore),
          ],
          cell('Att T:', _wScore),
          cell('Att Ob:', _wScore),
          cell('Pres T:', _wScore),
          cell('Pres Ob:', _wScore),
          cell('Ass T:', _wScore),
          cell('Ass Ob:', _wScore),
          cell('Copy', _wFlag),
          cell('H.W', _wFlag),
          cell('Responsive', _wFlag),
          cell('Remarks', _wRemarks, leading: true),
        ],
      ),
    );
  }

  Widget _bodyRow(
    AppTokens t,
    int index,
    ({String id, String name, String roll}) row,
  ) {
    final draft = _draft?[row.id];
    if (draft == null) return const SizedBox.shrink();

    Widget box(Widget child, double width, {bool leading = false}) => Container(
      width: width,
      height: 52,
      alignment: leading ? Alignment.centerLeft : Alignment.center,
      padding: EdgeInsets.symmetric(horizontal: leading ? 12 : 4),
      decoration: BoxDecoration(
        border: Border(
          right: BorderSide(color: t.border),
          top: BorderSide(color: t.border),
        ),
      ),
      child: child,
    );

    return Container(
      color: index.isEven ? Colors.transparent : t.bg,
      child: Row(
        children: [
          box(
            Text('${index + 1}', style: TextStyle(fontSize: 12, color: t.gray)),
            _wSerial,
          ),
          box(
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  row.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: t.text,
                  ),
                ),
                if (row.roll.isNotEmpty)
                  Text(
                    row.roll,
                    style: TextStyle(fontSize: 10.5, color: t.grayLt),
                  ),
              ],
            ),
            _wName,
            leading: true,
          ),
          for (var i = 0; i < cmrTestCount; i++) ...[
            box(_numField(draft.testTotal[i]), _wScore),
            box(_numField(draft.testObtained[i]), _wScore),
          ],
          box(_numField(draft.attendanceTotal), _wScore),
          box(_numField(draft.attendanceObtained), _wScore),
          box(_numField(draft.presentationTotal), _wScore),
          box(_numField(draft.presentationObtained), _wScore),
          box(_numField(draft.assignmentTotal), _wScore),
          box(_numField(draft.assignmentObtained), _wScore),
          box(
            _TriToggle(
              value: draft.copyChecked,
              yesLabel: 'check',
              noLabel: 'un check',
              onChanged: (v) => setState(() => draft.copyChecked = v),
            ),
            _wFlag,
          ),
          box(
            _TriToggle(
              value: draft.homeworkFair,
              yesLabel: 'fair',
              noLabel: 'un fair',
              onChanged: (v) => setState(() => draft.homeworkFair = v),
            ),
            _wFlag,
          ),
          box(
            _TriToggle(
              value: draft.responsive,
              yesLabel: 'Yes',
              noLabel: 'No',
              onChanged: (v) => setState(() => draft.responsive = v),
            ),
            _wFlag,
          ),
          box(
            TextField(
              controller: draft.remarks,
              style: const TextStyle(fontSize: 12),
              decoration: const InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: 'Remarks',
              ),
            ),
            _wRemarks,
            leading: true,
          ),
        ],
      ),
    );
  }

  Widget _numField(TextEditingController controller) => TextField(
    controller: controller,
    textAlign: TextAlign.center,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    // Only a number can be typed, so a stray letter can never turn into a
    // silently-dropped value at save time.
    inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
    style: const TextStyle(fontSize: 12),
    decoration: const InputDecoration(
      isDense: true,
      border: InputBorder.none,
      contentPadding: EdgeInsets.zero,
      hintText: '—',
    ),
  );
}

/// The mutable edit state for one student's line.
class _RowDraft {
  _RowDraft.from(CmrRecord? saved)
    : testTotal = [
        for (var i = 0; i < cmrTestCount; i++)
          TextEditingController(text: _fmt(saved?.tests[i].total)),
      ],
      testObtained = [
        for (var i = 0; i < cmrTestCount; i++)
          TextEditingController(text: _fmt(saved?.tests[i].obtained)),
      ],
      attendanceTotal = TextEditingController(
        text: _fmt(saved?.attendance.total),
      ),
      attendanceObtained = TextEditingController(
        text: _fmt(saved?.attendance.obtained),
      ),
      presentationTotal = TextEditingController(
        text: _fmt(saved?.presentation.total),
      ),
      presentationObtained = TextEditingController(
        text: _fmt(saved?.presentation.obtained),
      ),
      assignmentTotal = TextEditingController(
        text: _fmt(saved?.assignment.total),
      ),
      assignmentObtained = TextEditingController(
        text: _fmt(saved?.assignment.obtained),
      ),
      remarks = TextEditingController(text: saved?.remarks ?? ''),
      copyChecked = saved?.copyChecked,
      homeworkFair = saved?.homeworkFair,
      responsive = saved?.responsive;

  final List<TextEditingController> testTotal;
  final List<TextEditingController> testObtained;
  final TextEditingController attendanceTotal;
  final TextEditingController attendanceObtained;
  final TextEditingController presentationTotal;
  final TextEditingController presentationObtained;
  final TextEditingController assignmentTotal;
  final TextEditingController assignmentObtained;
  final TextEditingController remarks;

  bool? copyChecked;
  bool? homeworkFair;
  bool? responsive;

  /// Whole numbers print without a trailing `.0` so a re-opened sheet looks
  /// like what the teacher typed.
  static String _fmt(double? v) {
    if (v == null) return '';
    return v == v.roundToDouble() ? v.toInt().toString() : v.toString();
  }

  static double? _parse(TextEditingController c) {
    final text = c.text.trim();
    if (text.isEmpty) return null;
    return double.tryParse(text);
  }

  CmrScore _score(TextEditingController total, TextEditingController obtained) =>
      CmrScore(total: _parse(total), obtained: _parse(obtained));

  CmrRecord toRecord({
    required String id,
    required String schoolId,
    required CmrSheetKey key,
    required String className,
    required String teacherName,
    required String subjectName,
    required String studentId,
    required String studentName,
    required String rollNo,
    required int serialNo,
  }) => CmrRecord(
    id: id,
    schoolId: schoolId,
    classId: key.classId,
    className: className,
    month: key.month,
    teacherName: teacherName,
    subjectName: subjectName,
    studentId: studentId,
    studentName: studentName,
    rollNo: rollNo,
    serialNo: serialNo,
    tests: [
      for (var i = 0; i < cmrTestCount; i++)
        _score(testTotal[i], testObtained[i]),
    ],
    attendance: _score(attendanceTotal, attendanceObtained),
    presentation: _score(presentationTotal, presentationObtained),
    assignment: _score(assignmentTotal, assignmentObtained),
    copyChecked: copyChecked,
    homeworkFair: homeworkFair,
    responsive: responsive,
    remarks: remarks.text.trim(),
    updatedAt: DateTime.now(),
  );

  void dispose() {
    for (final c in [
      ...testTotal,
      ...testObtained,
      attendanceTotal,
      attendanceObtained,
      presentationTotal,
      presentationObtained,
      assignmentTotal,
      assignmentObtained,
      remarks,
    ]) {
      c.dispose();
    }
  }
}

/// Two-chip yes/no control with a real "not set" state: tapping the selected
/// chip clears it, so a teacher can undo a mis-tap instead of being forced
/// into one of the two answers.
class _TriToggle extends StatelessWidget {
  const _TriToggle({
    required this.value,
    required this.yesLabel,
    required this.noLabel,
    required this.onChanged,
  });

  final bool? value;
  final String yesLabel;
  final String noLabel;
  final ValueChanged<bool?> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;

    Widget chip(String label, bool option) {
      final selected = value == option;
      final tone = option ? t.green : t.red;
      return Expanded(
        child: InkWell(
          onTap: () => onChanged(selected ? null : option),
          borderRadius: BorderRadius.circular(t.radiusSm),
          child: Container(
            height: 26,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? tone.withValues(alpha: .14) : Colors.transparent,
              border: Border.all(color: selected ? tone : t.border),
              borderRadius: BorderRadius.circular(t.radiusSm),
            ),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? tone : t.gray,
              ),
            ),
          ),
        ),
      );
    }

    return Row(
      children: [chip(yesLabel, true), const SizedBox(width: 4), chip(noLabel, false)],
    );
  }
}
