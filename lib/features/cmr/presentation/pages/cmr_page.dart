/// Class Management Report (CMR) — the selection screen.
///
/// Four large pickers that cascade **class → teacher → subject → month**, then
/// the sheet opens on its own full screen ([CmrSheetPage]) so the grid gets the
/// whole viewport. Coming back leaves every choice made, so opening the next
/// month's report is a single tap.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/cmr_record.dart';
import '../controllers/cmr_providers.dart';
import 'cmr_sheet_page.dart';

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
  String? _teacherId;
  String? _teacherName;
  String? _subjectName;


  CmrSheetKey? get _sheetKey {
    final classId = _classId;
    final subject = _subjectName;
    if (classId == null || classId.isEmpty) return null;
    if (subject == null || subject.isEmpty) return null;
    // The flow is class → teacher → subject → month; a sheet is never opened
    // before the teacher who owns it is known.
    if ((_teacherId ?? '').isEmpty) return null;
    if (_month.isEmpty) return null;
    return CmrSheetKey(classId: classId, month: _month, subjectName: subject);
  }

  List<String> get _monthOptions {
    final now = DateTime.now();
    return [
      for (var i = 0; i < _monthChoices; i++)
        cmrMonthKey(DateTime(now.year, now.month - i)),
    ];
  }

  /// Applies a picker change and re-arms the auto-open.
  void _reselect(VoidCallback change) {
    setState(() {
      change();
    });
  }

  /// Pins the teacher fields to the signed-in teacher once their scope
  /// resolves. Done here rather than in `initState` because the scope is
  /// asynchronous; assigning during build is safe as these are plain fields,
  /// not provider state.
  void _adoptTeacherScope(CmrTeacherScope? scope) {
    if (scope == null) return;
    _teacherId = scope.teacherId;
    _teacherName = scope.teacherName;
    // A class or subject left over from an earlier selection must not survive
    // outside what this teacher is allowed to report on.
    final allowedClassIds = {for (final c in scope.classes) '${c['id']}'};
    if (_classId != null && !allowedClassIds.contains(_classId)) {
      _classId = null;
      _className = '';
      _subjectName = null;
    }
    if (_classId != null &&
        _subjectName != null &&
        !scope.subjectsFor(_classId!).contains(_subjectName)) {
      _subjectName = null;
    }
  }

  Future<void> _openSheet() async {
    final key = _sheetKey;
    if (key == null) return;
    // The root navigator, not the shell's: the sheet must cover the sidebar and
    // header so the grid gets the entire window. go_router's ShellRoute nests
    // its own Navigator, and pushing onto that one left the nav bar in place.
    await Navigator.of(context, rootNavigator: true).push<void>(
      appPageRoute(
        (_) => CmrSheetPage(
          sheetKey: key,
          className: _className,
          teacherName: _teacherName ?? '',
        ),
        name: 'cmr-sheet',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final key = _sheetKey;

    return PageScaffold(
      title: 'Class Management Report (CMR)',
      subtitle:
          'Pick the class, teacher, subject and month, then View Report — the '
          'sheet opens full-screen.',
      icon: Icons.fact_check_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppCard(child: _selectors(t)),
          const SizedBox(height: 16),
          if (key == null) _pickPrompt() else _readyCard(t, key),
        ],
      ),
    );
  }

  /// The summary + View button. Nothing opens by itself — the sheet appears only
  /// when this is clicked, and Back always returns here with the choices kept.
  Widget _readyCard(AppTokens t, CmrSheetKey key) => AppCard(
    child: Row(
      children: [
        Icon(Icons.fact_check_rounded, color: t.royal),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$_className · ${cmrMonthLabel(key.month)} · ${key.subjectName}',
                style: TextStyle(fontWeight: FontWeight.w700, color: t.text),
              ),
              Text(
                _teacherName ?? '',
                style: TextStyle(fontSize: 12, color: t.gray),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        AppButton(
          label: 'View Report',
          icon: Icons.open_in_new_rounded,
          onPressed: _openSheet,
        ),
      ],
    ),
  );

  Widget _pickPrompt() {
    final missing = <String>[
      if ((_classId ?? '').isEmpty) 'class',
      if ((_teacherId ?? '').isEmpty) 'teacher',
      if ((_subjectName ?? '').isEmpty) 'subject',
    ];
    return EmptyState(
      icon: Icons.fact_check_outlined,
      title: 'Choose a class, teacher, subject and month',
      message: missing.isEmpty
          ? 'Pick the class, teacher, subject and month above to open that '
                'report sheet.'
          : 'Still to choose: ${missing.join(', ')}.',
    );
  }

  // ── Pickers ──────────────────────────────────────────────────────────────

  /// Class → Teacher → Subject → Month.
  ///
  /// Each step only offers what the previous one allows: the teachers assigned
  /// to the chosen class, then the subjects that teacher is awarded for it. A
  /// step whose prerequisite is not chosen yet is disabled rather than hidden,
  /// so the order of the form is always visible.
  Widget _selectors(AppTokens t) {
    // Under a teacher login every list below is narrowed to what that teacher
    // actually teaches, and the teacher field itself is locked to them. Admin
    // gets null here and keeps the full four-step selection.
    final mine = ref.watch(cmrTeacherScopeProvider).valueOrNull;
    _adoptTeacherScope(mine);

    final classesAsync = ref.watch(cmrClassOptionsProvider);
    final classes = mine?.classes ?? classesAsync.valueOrNull ?? const [];

    final classChosen = (_classId ?? '').isNotEmpty;
    final scope = (classId: _classId ?? '', className: _className);

    final teachersAsync = mine != null
        ? AsyncValue<List<CmrTeacher>>.data([
            CmrTeacher(id: mine.teacherId, name: mine.teacherName),
          ])
        : classChosen
        ? ref.watch(cmrClassTeachersProvider(scope))
        : const AsyncValue<List<CmrTeacher>>.data([]);
    final teachers = teachersAsync.valueOrNull ?? const <CmrTeacher>[];
    final teacherChosen = (_teacherId ?? '').isNotEmpty;

    final subjectsAsync = mine != null
        ? AsyncValue<List<String>>.data(
            classChosen ? mine.subjectsFor(scope.classId) : const [],
          )
        : classChosen && teacherChosen
        ? ref.watch(
            cmrTeacherSubjectsProvider((
              classId: scope.classId,
              className: scope.className,
              teacherId: _teacherId!,
            )),
          )
        : const AsyncValue<List<String>>.data([]);
    final subjects = subjectsAsync.valueOrNull ?? const <String>[];

    // A stored selection that is no longer on offer must not be handed to the
    // dropdown — DropdownButtonFormField asserts when its value is not one of
    // its items, which took the whole page down.
    final classIds = {for (final c in classes) '${c['id']}'};
    final classValue = classIds.contains(_classId) ? _classId : null;
    final teacherIds = {for (final x in teachers) x.id};
    final teacherValue = teacherIds.contains(_teacherId) ? _teacherId : null;
    final subjectValue = subjects.contains(_subjectName) ? _subjectName : null;

    String hint(AsyncValue<Object?> a, String ready, String waiting) =>
        a.isLoading ? waiting : ready;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (classesAsync.hasError)
          AlertBanner(
            title: 'Could not load classes',
            message: '${classesAsync.error}',
          ),
        // Big, evenly-sized fields laid out two-up on desktop and stacked on a
        // phone: these four pickers are the whole screen, so they get room.
        LayoutBuilder(
          builder: (context, constraints) {
            const gap = 16.0;
            final columns = constraints.maxWidth >= 900 ? 2 : 1;
            final width = columns == 1
                ? constraints.maxWidth
                : (constraints.maxWidth - gap) / 2;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                SizedBox(
                  width: width,
                  child: _picker<String>(
                    t,
                    step: 1,
                    label: 'Class',
                    icon: Icons.class_rounded,
                    value: classValue,
                    hint: hint(classesAsync, 'Select class', 'Loading classes…'),
                    items: [
                      for (final c in classes) ('${c['id']}', '${c['name']}'),
                    ],
                    onChanged: (v) => _reselect(() {
                      _classId = v;
                      _className = v == null
                          ? ''
                          : '${classes.firstWhere((c) => '${c['id']}' == v, orElse: () => const {'name': ''})['name']}';
                      // A new class invalidates the teacher and, through them,
                      // the subject: neither is guaranteed to exist for it.
                      _teacherId = null;
                      _teacherName = null;
                      _subjectName = null;
                    }),
                  ),
                ),
                SizedBox(
                  width: width,
                  // A teacher reports as themselves: no dropdown of the whole
                  // staff, and no way to file a report under someone else's
                  // name.
                  child: mine != null
                      ? _lockedTeacherField(t, mine.teacherName)
                      : _picker<String>(
                          t,
                          step: 2,
                          label: 'Teacher Name',
                          icon: Icons.person_rounded,
                          value: teacherValue,
                          enabled: classChosen,
                          hint: !classChosen
                              ? 'Choose a class first'
                              : hint(
                                  teachersAsync,
                                  'Select teacher',
                                  'Loading teachers…',
                                ),
                          items: [for (final x in teachers) (x.id, x.name)],
                          onChanged: (v) => _reselect(() {
                            _teacherId = v;
                            _teacherName = v == null
                                ? null
                                : teachers
                                      .firstWhere(
                                        (x) => x.id == v,
                                        orElse: () =>
                                            const CmrTeacher(id: '', name: ''),
                                      )
                                      .name;
                            // The subject list belongs to the teacher, so a
                            // change here clears it.
                            _subjectName = null;
                          }),
                        ),
                ),
                SizedBox(
                  width: width,
                  child: _picker<String>(
                    t,
                    step: 3,
                    label: 'Subject',
                    icon: Icons.menu_book_rounded,
                    value: subjectValue,
                    enabled: teacherChosen,
                    hint: !classChosen
                        ? 'Choose a class first'
                        : !teacherChosen
                        ? 'Choose a teacher first'
                        : hint(
                            subjectsAsync,
                            'Select subject',
                            'Loading subjects…',
                          ),
                    items: [for (final s in subjects) (s, s)],
                    onChanged: (v) => _reselect(() => _subjectName = v),
                  ),
                ),
                SizedBox(
                  width: width,
                  child: _picker<String>(
                    t,
                    step: 4,
                    label: 'Month',
                    icon: Icons.calendar_month_rounded,
                    value: _month,
                    hint: 'Select month',
                    items: [
                      for (final m in _monthOptions) (m, cmrMonthLabel(m)),
                    ],
                    onChanged: (v) => _reselect(
                      () => _month = v ?? cmrMonthKey(DateTime.now()),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
        if (mine != null)
          _note(
            t,
            classes.isEmpty
                ? 'No classes are assigned to you yet, so there is nothing to '
                      'report on. Ask the school office to record your '
                      'teaching assignments.'
                : 'Reporting as ${mine.teacherName}. Only the classes and '
                      'subjects you teach are listed.',
            warn: classes.isEmpty,
          )
        else if (classChosen)
          _scopeNote(t, scope, teachersAsync, subjectsAsync),
      ],
    );
  }

  /// Step 2 under a teacher login: their own name, shown in the same field
  /// shape as the pickers but with no items to open and a lock to say why.
  Widget _lockedTeacherField(AppTokens t, String name) => InputDecorator(
    decoration: InputDecoration(
      labelText: '2. Teacher Name',
      prefixIcon: Icon(Icons.person_rounded, size: 21, color: t.royal),
      prefixIconConstraints: const BoxConstraints(minWidth: 48),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 20),
      suffixIcon: Tooltip(
        message: 'You can only file reports under your own name',
        child: Icon(Icons.lock_outline_rounded, size: 18, color: t.grayLt),
      ),
    ),
    child: Text(
      name.isEmpty ? '—' : name,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(fontSize: 15.5, color: t.text),
    ),
  );

  /// One large numbered picker. Bigger type and hit area than a table filter —
  /// these four choices are the screen's entire job.
  Widget _picker<T>(
    AppTokens t, {
    required int step,
    required String label,
    required IconData icon,
    required T? value,
    required String hint,
    required List<(T, String)> items,
    required ValueChanged<T?> onChanged,
    bool enabled = true,
  }) {
    return DropdownButtonFormField<T?>(
      // `initialValue` is only read on the first build, so without a key tied
      // to it the control keeps showing a stale selection when the cascade
      // resets it from outside.
      key: ValueKey('$label:$value:${items.length}'),
      initialValue: value,
      isExpanded: true,
      style: TextStyle(fontSize: 15.5, color: t.text),
      icon: Icon(Icons.expand_more_rounded, size: 22, color: t.grayLt),
      decoration: InputDecoration(
        labelText: '$step. $label',
        prefixIcon: Icon(icon, size: 21, color: enabled ? t.royal : t.grayLt),
        prefixIconConstraints: const BoxConstraints(minWidth: 48),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 20,
        ),
      ),
      items: [
        DropdownMenuItem<T?>(
          value: null,
          child: Text(hint, style: TextStyle(color: t.grayLt)),
        ),
        for (final (v, text) in items)
          DropdownMenuItem<T?>(
            value: v,
            child: Text(text, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: enabled ? onChanged : null,
    );
  }

  /// Says plainly whether the teacher/subject lists are really scoped to the
  /// class, or are the full lists because nothing is assigned — an unfiltered
  /// dropdown must never be mistaken for a filtered one.
  Widget _scopeNote(
    AppTokens t,
    ({String classId, String className}) scope,
    AsyncValue<List<CmrTeacher>> teachersAsync,
    AsyncValue<List<String>> subjectsAsync,
  ) {
    final assigned =
        ref.watch(cmrClassHasAssignmentsProvider(scope)).valueOrNull ?? true;
    final failed = teachersAsync.hasError || subjectsAsync.hasError;
    final text = failed
        ? 'Some pickers could not load their options — showing everything '
              'available.'
        : assigned
        ? 'Teachers and subjects are filtered to what is assigned to '
              '$_className.'
        : 'No teaching assignments are recorded for $_className, so all staff '
              'and subjects are listed.';
    return _note(t, text, warn: failed || !assigned);
  }

  /// One line of explanation under the pickers.
  Widget _note(AppTokens t, String text, {bool warn = false}) => Padding(
    padding: const EdgeInsets.only(top: 14),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          warn ? Icons.info_outline_rounded : Icons.filter_alt_rounded,
          size: 15,
          color: warn ? t.amber : t.gray,
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(text, style: TextStyle(fontSize: 12, color: t.gray)),
        ),
      ],
    ),
  );
}
