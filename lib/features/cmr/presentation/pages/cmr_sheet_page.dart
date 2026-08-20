/// The Class Management Report sheet itself — the grid a teacher fills in for
/// one class, teacher, subject and month.
///
/// Pushed on the **root** navigator from [CmrPage], so it covers the app shell
/// and the grid gets the entire window. Back returns to the selection screen
/// with every choice still made.
///
/// ## Frame budget
///
/// A class sheet is ~25–40 rows × 15 editable cells. What keeps it at 60fps:
///
///  * **one live `TextField`**. Every cell used to be a real text field, so a
///    viewport held ~300 of them — each with a focus node, an editing
///    controller and its own text layout. That is what made scrolling and
///    typing stutter. Cells now paint as plain [Text]; the one being edited is
///    swapped for a field. Tab / Shift-Tab / Enter move that field around the
///    grid, so entry stays keyboard-only.
///  * **one scroll per axis, nothing nested** — a single vertical
///    `ListView.builder` of whole rows inside a single horizontal viewport.
///  * rows are **lazy** and fixed-height (`itemExtent`), so only a viewport's
///    worth is ever built or laid out;
///  * each row owns its toggle state, so a Copy / H.W / Responsive tap rebuilds
///    **one row** instead of the sheet;
///  * every row is a `RepaintBoundary`.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/cmr_record.dart';
import '../controllers/cmr_providers.dart';

// Column widths. Every column but Remarks is fixed; Remarks absorbs whatever
// width is left so the sheet fills the window exactly.
const _wSerial = 42.0;
const _wName = 176.0;
const _wScore = 48.0;
const _wFlag = 92.0;
const _wRemarksMin = 150.0;
const _wRemarksMax = 460.0;
const _headerHeight = 46.0;
const _rowHeight = 50.0;

/// A hairline of breathing room down each side of the sheet.
const _sideGap = 10.0;

/// How many editable cells a row has: fourteen score cells (four tests plus
/// attendance, presentation and assignment, each a total/obtained pair) and
/// remarks last.
const _scoreCells = 14;
const _remarksCol = _scoreCells;
const _cellCount = _scoreCells + 1;

/// Everything except Remarks: serial + name, the score cells and the three
/// flag columns.
const _fixedWidth = _wSerial + _wName + _wScore * _scoreCells + _wFlag * 3;

/// Which cell is being edited.
typedef _CellRef = ({int row, int col});

class CmrSheetPage extends ConsumerStatefulWidget {
  const CmrSheetPage({
    super.key,
    required this.sheetKey,
    required this.className,
    required this.teacherName,
  });

  final CmrSheetKey sheetKey;
  final String className;
  final String teacherName;

  @override
  ConsumerState<CmrSheetPage> createState() => _CmrSheetPageState();
}

class _CmrSheetPageState extends ConsumerState<CmrSheetPage> {
  bool _saving = false;

  /// Edit buffer for the sheet, keyed by student id.
  Map<String, _RowDraft>? _draft;

  /// Bumped on every save so the buffer is rebuilt from what the store actually
  /// returned, not the copy that was on screen when the save was issued.
  int _reloadToken = 0;
  int _draftToken = -1;

  /// Drafts waiting to be disposed after the current frame.
  ///
  /// Controllers must NOT be disposed while their `TextField`s are still
  /// mounted: the field's own `dispose`/`didUpdateWidget` then touches a
  /// disposed controller and throws "A TextEditingController was used after
  /// being disposed".
  final List<_RowDraft> _retired = [];
  bool _drainScheduled = false;

  /// One controller per axis — see the note at the top of the file.
  final ScrollController _hScroll = ScrollController();
  final ScrollController _vScroll = ScrollController();

  /// The single cell currently holding a real text field.
  _CellRef? _editing;

  /// Row count and remarks width of the last build, so keyboard movement can
  /// clamp and scroll without re-deriving them.
  int _rowCount = 0;
  double _remarksWidth = _wRemarksMin;

  CmrSheetKey get _key => widget.sheetKey;

  @override
  void dispose() {
    for (final row in _draft?.values ?? const <_RowDraft>[]) {
      row.dispose();
    }
    for (final row in _retired) {
      row.dispose();
    }
    _retired.clear();
    _hScroll.dispose();
    _vScroll.dispose();
    _draft = null;
    super.dispose();
  }

  void _retireDraft() {
    final old = _draft;
    _draft = null;
    _editing = null;
    if (old == null || old.isEmpty) return;
    _retired.addAll(old.values);
    if (_drainScheduled) return;
    _drainScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _drainScheduled = false;
      for (final row in _retired) {
        row.dispose();
      }
      _retired.clear();
    });
  }

  // ── Keyboard navigation ─────────────────────────────────────────────────

  void _edit(_CellRef? cell) {
    if (cell != null && (cell.row < 0 || cell.row >= _rowCount)) return;
    setState(() => _editing = cell);
    if (cell != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _reveal(cell);
      });
    }
  }

  /// Moves the field [dCol] cells along, wrapping onto the next/previous row,
  /// or [dRow] rows straight down. Running off the end simply stops editing.
  void _move({int dRow = 0, int dCol = 0}) {
    final at = _editing;
    if (at == null) return;
    var row = at.row + dRow;
    var col = at.col + dCol;
    while (col >= _cellCount) {
      col -= _cellCount;
      row++;
    }
    while (col < 0) {
      col += _cellCount;
      row--;
    }
    if (row < 0 || row >= _rowCount) {
      _edit(null);
      return;
    }
    _edit((row: row, col: col));
  }

  /// Keeps the edited cell on screen when the keyboard walks off the viewport.
  void _reveal(_CellRef cell) {
    if (_vScroll.hasClients) {
      final top = cell.row * _rowHeight;
      final view = _vScroll.position.viewportDimension;
      final offset = _vScroll.offset;
      final max = _vScroll.position.maxScrollExtent;
      if (top < offset) {
        _vScroll.jumpTo(top.clamp(0.0, max));
      } else if (top + _rowHeight > offset + view) {
        _vScroll.jumpTo((top + _rowHeight - view).clamp(0.0, max));
      }
    }
    if (_hScroll.hasClients && _hScroll.position.maxScrollExtent > 0) {
      final left = cell.col == _remarksCol
          ? _fixedWidth
          : _wSerial + _wName + cell.col * _wScore;
      final width = cell.col == _remarksCol ? _remarksWidth : _wScore;
      final view = _hScroll.position.viewportDimension;
      final offset = _hScroll.offset;
      final max = _hScroll.position.maxScrollExtent;
      if (left < offset) {
        _hScroll.jumpTo(left.clamp(0.0, max));
      } else if (left + width > offset + view) {
        _hScroll.jumpTo((left + width - view).clamp(0.0, max));
      }
    }
  }

  /// Builds the edit buffer from the roster + whatever is saved.
  ///
  /// When the buffer already belongs to this revision it is kept (typing must
  /// never be reset by a rebuild) but is still *topped up*: a student admitted
  /// into the class while the sheet is open gets their row, rather than being
  /// missing from the report until it is reopened.
  void _syncDraft(List<CmrStudent> students, List<CmrRecord> saved) {
    final savedById = {for (final r in saved) r.studentId: r};

    if (_draftToken == _reloadToken && _draft != null) {
      final existing = _draft!;
      for (final s in students) {
        existing.putIfAbsent(s.id, () => _RowDraft.from(savedById[s.id]));
      }
      for (final r in saved) {
        existing.putIfAbsent(r.studentId, () => _RowDraft.from(r));
      }
      return;
    }

    _retireDraft();
    final draft = <String, _RowDraft>{};
    for (final s in students) {
      draft[s.id] = _RowDraft.from(savedById[s.id]);
    }
    // A saved row whose student has since left the class must still be visible,
    // otherwise saving would silently delete their record.
    for (final r in saved) {
      draft.putIfAbsent(r.studentId, () => _RowDraft.from(r));
    }
    _draft = draft;
    _draftToken = _reloadToken;
  }

  /// The rows on screen, roster order first then any saved-only students.
  List<({String id, String name, String roll})> _rows(
    List<CmrStudent> students,
    List<CmrRecord> saved,
  ) {
    final seen = <String>{};
    final out = <({String id, String name, String roll})>[];
    for (final s in students) {
      if (seen.add(s.id)) out.add((id: s.id, name: s.name, roll: s.rollNo));
    }
    for (final r in saved) {
      if (seen.add(r.studentId)) {
        out.add((id: r.studentId, name: r.studentName, roll: r.rollNo));
      }
    }
    return out;
  }

  List<CmrRecord> _collect(List<CmrStudent> students, List<CmrRecord> saved) {
    final draft = _draft ?? const <String, _RowDraft>{};
    final savedById = {for (final r in saved) r.studentId: r};
    final rows = _rows(students, saved);
    final out = <CmrRecord>[];
    for (var i = 0; i < rows.length; i++) {
      final row = rows[i];
      final d = draft[row.id];
      if (d == null) continue;
      out.add(
        d.toRecord(
          id:
              savedById[row.id]?.id ??
              'cmr-${_key.classId}-${_key.month}-${row.id}',
          schoolId: savedById[row.id]?.schoolId ?? '',
          key: _key,
          className: widget.className,
          teacherName: widget.teacherName,
          studentId: row.id,
          studentName: row.name,
          rollNo: row.roll,
          serialNo: i + 1,
        ),
      );
    }
    return out;
  }

  /// Every cell whose obtained mark cannot be right, as readable messages.
  /// Reported before the write, so a typo is caught rather than stored.
  List<String> _problems(List<CmrRecord> records) {
    final out = <String>[];
    void check(String who, String what, CmrScore s) {
      final t = s.total;
      final o = s.obtained;
      if (t != null && t < 0) out.add('$who — $what total cannot be negative.');
      if (o != null && o < 0) {
        out.add('$who — $what obtained cannot be negative.');
      }
      if (t != null && o != null && o > t) {
        out.add('$who — $what obtained ($o) is more than the total ($t).');
      }
      if (t == null && o != null) {
        out.add('$who — $what has an obtained mark but no total.');
      }
    }

    for (final r in records) {
      if (r.isBlank) continue;
      for (var i = 0; i < cmrTestCount; i++) {
        check(r.studentName, 'Test ${i + 1}', r.tests[i]);
      }
      check(r.studentName, 'Attendance', r.attendance);
      check(r.studentName, 'Presentation', r.presentation);
      check(r.studentName, 'Assignment', r.assignment);
    }
    return out;
  }

  Future<void> _save(List<CmrStudent> students, List<CmrRecord> saved) async {
    final records = _collect(students, saved);
    if (records.every((r) => r.isBlank)) {
      AppSnackbar.warning(
        context,
        'Enter at least one value before saving the report.',
      );
      return;
    }
    final problems = _problems(records);
    if (problems.isNotEmpty) {
      AppSnackbar.error(
        context,
        problems.length == 1
            ? problems.first
            : '${problems.length} entries need fixing — ${problems.first}',
      );
      return;
    }

    setState(() => _saving = true);
    try {
      await ref.read(cmrRepositoryProvider).saveSheet(_key, records);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      AppSnackbar.error(context, 'Could not save the report: $e');
      return;
    }
    if (!mounted) return;
    setState(() {
      _saving = false;
      // Rebuild from what was actually stored — a value the store dropped must
      // show up here, not next month.
      _retireDraft();
      _reloadToken++;
    });
    // The whole family, not just this key: any other cached sheet (another
    // month or subject already visited) must re-read rather than keep showing
    // a copy that predates this write.
    ref.invalidate(cmrSheetProvider);
    AppSnackbar.success(
      context,
      'CMR saved for ${widget.className} — ${cmrMonthLabel(_key.month)} '
      '(${_key.subjectName}).',
    );
  }

  void _saveFromState() {
    final rosterAsync = ref.read(cmrClassRosterProvider(_key.classId));
    final sheetAsync = ref.read(cmrSheetProvider(_key));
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
    _save(students, saved);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Scaffold(
      backgroundColor: t.bg,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _topBar(t),
            // A fixed frame with the grid scrolling inside it: the page itself
            // never scrolls, so the top bar and the header row stay put and
            // only the rows move.
            Expanded(child: _body(t)),
          ],
        ),
      ),
    );
  }

  /// Back on the left, the sheet's identity in the middle, Save on the right —
  /// the three things this screen is for, and nothing else.
  Widget _topBar(AppTokens t) {
    final narrow = MediaQuery.sizeOf(context).width < 760;
    return RepaintBoundary(
      child: Container(
        padding: EdgeInsets.fromLTRB(narrow ? 8 : 16, 10, narrow ? 12 : 20, 10),
        decoration: BoxDecoration(
          color: t.surface,
          border: Border(bottom: BorderSide(color: t.border)),
        ),
        child: Row(
          children: [
            IconButton(
              tooltip: 'Back to selection',
              icon: const Icon(Icons.arrow_back_rounded),
              onPressed: () => Navigator.of(context).maybePop(),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${widget.className} · ${cmrMonthLabel(_key.month)} · '
                    '${_key.subjectName}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: narrow ? 15 : 17,
                      fontWeight: FontWeight.w800,
                      color: t.text,
                    ),
                  ),
                  Text(
                    '${widget.teacherName} · Class Management Report',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: t.gray),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            AppButton(
              label: narrow ? 'Save' : 'Save Report',
              icon: Icons.save_rounded,
              loading: _saving,
              onPressed: _saving ? null : _saveFromState,
            ),
          ],
        ),
      ),
    );
  }

  Widget _body(AppTokens t) {
    final rosterAsync = ref.watch(cmrClassRosterProvider(_key.classId));
    final sheetAsync = ref.watch(cmrSheetProvider(_key));

    if (rosterAsync.hasError) {
      return _pad(
        EmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Could not load the class roster',
          message: '${rosterAsync.error}',
        ),
      );
    }
    if (sheetAsync.hasError) {
      return _pad(
        EmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Could not load the saved report',
          message: '${sheetAsync.error}',
        ),
      );
    }
    final students = rosterAsync.valueOrNull;
    final saved = sheetAsync.valueOrNull;
    // `isLoading` and not just a null value: after a save the provider is
    // refreshing and still holds the *previous* rows.
    if (students == null ||
        saved == null ||
        rosterAsync.isLoading ||
        sheetAsync.isLoading) {
      return _pad(const TableSkeleton(rows: 10));
    }
    if (students.isEmpty && saved.isEmpty) {
      return _pad(
        const EmptyState(
          icon: Icons.groups_outlined,
          title: 'No students in this class',
          message:
              'Admit students into this class first — the report lists the '
              'class roster.',
        ),
      );
    }

    // Built during build on purpose: the roster and the saved sheet are the
    // inputs and both arrive asynchronously. It is a no-op once the buffer for
    // this revision exists, so typing never resets.
    _syncDraft(students, saved);

    final rows = _rows(students, saved);
    _rowCount = rows.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RepaintBoundary(
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            decoration: BoxDecoration(
              color: t.surface,
              border: Border(bottom: BorderSide(color: t.border)),
            ),
            child: _sheetStatus(t, saved.isNotEmpty, rows.length),
          ),
        ),
        Expanded(child: _grid(t, rows)),
      ],
    );
  }

  Widget _pad(Widget child) =>
      SingleChildScrollView(padding: const EdgeInsets.all(24), child: child);

  Widget _sheetStatus(AppTokens t, bool hasSaved, int count) => Row(
    children: [
      Expanded(
        child: Text(
          '$count student${count == 1 ? '' : 's'} · '
          'blank rows are not saved · $_storageNote',
          style: TextStyle(fontSize: 12, color: t.gray),
        ),
      ),
      StatusBadge(
        hasSaved ? 'Saved report — editing' : 'New report',
        tone: hasSaved ? BadgeTone.success : BadgeTone.info,
      ),
    ],
  );

  /// Where the sheet is actually being kept. The school database is preferred,
  /// but the CMR table may not be provisioned on a given project — the fallback
  /// keeps the teacher working, and this makes sure it is never silent.
  String get _storageNote {
    final remote = ref.watch(cmrIsRemoteProvider).valueOrNull;
    if (remote == null) return 'checking storage…';
    return remote ? 'saved to the school database' : 'saved on this device';
  }

  /// One scroll per axis, and nothing nested. Remarks takes whatever width is
  /// left over, so the sheet fills the window instead of ending in dead space.
  Widget _grid(AppTokens t, List<({String id, String name, String roll})> rows) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: _sideGap),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final available = constraints.maxWidth;
          final remarks = (available - _fixedWidth).clamp(
            _wRemarksMin,
            _wRemarksMax,
          );
          _remarksWidth = remarks;
          final total = _fixedWidth + remarks;
          final scrolls = total > available + 0.5;

          return Scrollbar(
            controller: _hScroll,
            thumbVisibility: scrolls,
            child: SingleChildScrollView(
              controller: _hScroll,
              scrollDirection: Axis.horizontal,
              physics: scrolls
                  ? const ClampingScrollPhysics()
                  : const NeverScrollableScrollPhysics(),
              child: SizedBox(
                // Never narrower than the viewport, so the header rule and the
                // row stripes run the full width of the screen.
                width: scrolls ? total : available,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    RepaintBoundary(
                      child: Container(
                        color: t.bg2,
                        child: _headerRow(t, remarks),
                      ),
                    ),
                    Expanded(
                      child: Scrollbar(
                        controller: _vScroll,
                        thumbVisibility: true,
                        child: ListView.builder(
                          controller: _vScroll,
                          primary: false,
                          itemExtent: _rowHeight,
                          itemCount: rows.length,
                          itemBuilder: (context, i) {
                            final draft = _draft?[rows[i].id];
                            if (draft == null) {
                              return const SizedBox(height: _rowHeight);
                            }
                            final at = _editing;
                            return _SheetRow(
                              // Keyed by student so a roster change reuses the
                              // right element instead of re-seeding a row with
                              // its neighbour's controllers.
                              key: ValueKey(rows[i].id),
                              tokens: t,
                              index: i,
                              row: rows[i],
                              draft: draft,
                              remarksWidth: remarks,
                              editingCol: at != null && at.row == i
                                  ? at.col
                                  : null,
                              onEdit: (col) => _edit((row: i, col: col)),
                              onMove: _move,
                              onDone: () => _edit(null),
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _headerRow(AppTokens t, double remarksWidth) => Row(
    children: [
      _headerCell(t, 'S.No', _wSerial),
      _headerCell(t, 'Name Of Student', _wName, leading: true),
      for (var i = 1; i <= cmrTestCount; i++) ...[
        _headerCell(t, 'Test $i\nT:', _wScore),
        _headerCell(t, 'Test $i\nOb:', _wScore),
      ],
      _headerCell(t, 'Att:\nT:', _wScore),
      _headerCell(t, 'Att:\nOb:', _wScore),
      _headerCell(t, 'Present.\nT:', _wScore),
      _headerCell(t, 'Present.\nOb:', _wScore),
      _headerCell(t, 'Ass/Proj\nT:', _wScore),
      _headerCell(t, 'Ass/Proj\nOb:', _wScore),
      _headerCell(t, 'Copy', _wFlag),
      _headerCell(t, 'H.W', _wFlag),
      _headerCell(t, 'Responsive', _wFlag),
      _headerCell(t, 'Remarks', remarksWidth, leading: true),
    ],
  );
}

Widget _headerCell(
  AppTokens t,
  String text,
  double width, {
  bool leading = false,
}) => Container(
  width: width,
  height: _headerHeight,
  alignment: leading ? Alignment.centerLeft : Alignment.center,
  padding: EdgeInsets.symmetric(horizontal: leading ? 12 : 4),
  decoration: BoxDecoration(
    border: Border(right: BorderSide(color: t.border)),
  ),
  child: Text(
    text,
    textAlign: leading ? TextAlign.left : TextAlign.center,
    maxLines: 2,
    overflow: TextOverflow.ellipsis,
    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: t.text),
  ),
);

BoxDecoration _cellBorder(AppTokens t) => BoxDecoration(
  border: Border(
    right: BorderSide(color: t.border),
    top: BorderSide(color: t.border),
  ),
);

/// The controller behind cell [col] of a row. Columns 0–13 are the score cells
/// in header order; 14 is remarks.
TextEditingController _controllerFor(_RowDraft d, int col) {
  if (col < cmrTestCount * 2) {
    final test = col ~/ 2;
    return col.isEven ? d.testTotal[test] : d.testObtained[test];
  }
  return switch (col) {
    8 => d.attendanceTotal,
    9 => d.attendanceObtained,
    10 => d.presentationTotal,
    11 => d.presentationObtained,
    12 => d.assignmentTotal,
    13 => d.assignmentObtained,
    _ => d.remarks,
  };
}

/// The matching total for an "obtained" cell, so it can be flagged when it
/// exceeds it. Null for totals and for remarks.
TextEditingController? _limitFor(_RowDraft d, int col) {
  if (col < cmrTestCount * 2) {
    return col.isOdd ? d.testTotal[col ~/ 2] : null;
  }
  return switch (col) {
    9 => d.attendanceTotal,
    11 => d.presentationTotal,
    13 => d.assignmentTotal,
    _ => null,
  };
}

/// One student's complete line: serial, name and every entry cell.
///
/// Stateful so the three yes/no toggles rebuild this row alone — they used to
/// go through the page's `setState`, which rebuilt every row in the sheet.
class _SheetRow extends StatefulWidget {
  const _SheetRow({
    super.key,
    required this.tokens,
    required this.index,
    required this.row,
    required this.draft,
    required this.remarksWidth,
    required this.editingCol,
    required this.onEdit,
    required this.onMove,
    required this.onDone,
  });

  final AppTokens tokens;
  final int index;
  final ({String id, String name, String roll}) row;
  final _RowDraft draft;
  final double remarksWidth;

  /// The cell in *this* row holding the live field, or null.
  final int? editingCol;
  final ValueChanged<int> onEdit;
  final void Function({int dRow, int dCol}) onMove;
  final VoidCallback onDone;

  @override
  State<_SheetRow> createState() => _SheetRowState();
}

class _SheetRowState extends State<_SheetRow> {
  @override
  Widget build(BuildContext context) {
    final t = widget.tokens;
    final draft = widget.draft;
    final row = widget.row;

    Widget box(Widget child, double width, {bool leading = false}) => Container(
      width: width,
      height: _rowHeight,
      alignment: leading ? Alignment.centerLeft : Alignment.center,
      padding: EdgeInsets.symmetric(horizontal: leading ? 8 : 4),
      decoration: _cellBorder(t),
      child: child,
    );

    Widget cell(int col, double width) => box(
      _Cell(
        // Row + column address. Stable within a sheet, and what the widget
        // tests use to drive a specific cell.
        key: ValueKey('cmr-cell-${widget.index}-$col'),
        tokens: t,
        controller: _controllerFor(draft, col),
        limit: _limitFor(draft, col),
        numeric: col != _remarksCol,
        editing: widget.editingCol == col,
        onTap: () => widget.onEdit(col),
        onMove: widget.onMove,
        onDone: widget.onDone,
      ),
      width,
      leading: col == _remarksCol,
    );

    return RepaintBoundary(
      child: Container(
        color: widget.index.isEven ? Colors.transparent : t.bg,
        child: Row(
          children: [
            box(
              Text(
                '${widget.index + 1}',
                style: TextStyle(fontSize: 12, color: t.gray),
              ),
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
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 10.5, color: t.grayLt),
                    ),
                ],
              ),
              _wName,
              leading: true,
            ),
            for (var col = 0; col < _scoreCells; col++) cell(col, _wScore),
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
            cell(_remarksCol, widget.remarksWidth),
          ],
        ),
      ),
    );
  }
}

/// One grid cell.
///
/// Idle it is a [Text] in a bordered box — cheap enough to have hundreds on
/// screen. Tapped (or reached with Tab) it becomes a real [TextField] for as
/// long as it holds the caret, so the sheet only ever carries one.
class _Cell extends StatelessWidget {
  const _Cell({
    super.key,
    required this.tokens,
    required this.controller,
    required this.limit,
    required this.numeric,
    required this.editing,
    required this.onTap,
    required this.onMove,
    required this.onDone,
  });

  final AppTokens tokens;
  final TextEditingController controller;
  final TextEditingController? limit;
  final bool numeric;
  final bool editing;
  final VoidCallback onTap;
  final void Function({int dRow, int dCol}) onMove;
  final VoidCallback onDone;

  /// An obtained mark above its total, negative, or entered with no total at
  /// all. Flagged in the cell so the mistake is caught before Save.
  bool get _invalid {
    if (!numeric) return false;
    final value = double.tryParse(controller.text.trim());
    if (value == null) return false;
    if (value < 0) return true;
    final cap = limit;
    if (cap == null) return false;
    final text = cap.text.trim();
    if (text.isEmpty) return true;
    final max = double.tryParse(text);
    return max != null && value > max;
  }

  @override
  Widget build(BuildContext context) {
    final t = tokens;
    final invalid = _invalid;
    final decoration = BoxDecoration(
      color: invalid ? t.redLt : t.bg,
      border: Border.all(
        color: invalid
            ? t.red
            : editing
            ? t.royal
            : t.border,
        width: editing ? 1.6 : 1,
      ),
      borderRadius: BorderRadius.circular(t.radiusSm),
    );

    if (!editing) {
      final text = controller.text.trim();
      return InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(t.radiusSm),
        child: Container(
          height: 34,
          width: double.infinity,
          alignment: numeric ? Alignment.center : Alignment.centerLeft,
          padding: EdgeInsets.symmetric(horizontal: numeric ? 2 : 8),
          decoration: decoration,
          child: Text(
            text.isEmpty ? (numeric ? '—' : 'Remarks') : text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: numeric ? FontWeight.w600 : FontWeight.w400,
              color: text.isEmpty
                  ? t.grayLt
                  : invalid
                  ? t.red
                  : t.text,
            ),
          ),
        ),
      );
    }

    // Tab / Shift-Tab / Enter walk the caret around the grid; Escape drops it.
    // Bound above the field so they win over the default focus traversal,
    // which would otherwise jump to the row's toggle chips.
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.tab): () => onMove(dCol: 1),
        const SingleActivator(LogicalKeyboardKey.tab, shift: true): () =>
            onMove(dCol: -1),
        const SingleActivator(LogicalKeyboardKey.enter): () => onMove(dRow: 1),
        const SingleActivator(LogicalKeyboardKey.escape): onDone,
      },
      child: Container(
        height: 34,
        width: double.infinity,
        decoration: decoration,
        alignment: Alignment.center,
        padding: EdgeInsets.symmetric(horizontal: numeric ? 2 : 6),
        child: TextField(
          controller: controller,
          autofocus: true,
          textAlign: numeric ? TextAlign.center : TextAlign.start,
          keyboardType: numeric
              ? const TextInputType.numberWithOptions(decimal: true)
              : TextInputType.text,
          // Only a number can be typed, so a stray letter can never become a
          // silently-dropped value at save time.
          inputFormatters: numeric
              ? [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))]
              : null,
          style: TextStyle(
            fontSize: 12,
            fontWeight: numeric ? FontWeight.w600 : FontWeight.w400,
            color: t.text,
          ),
          decoration: const InputDecoration(
            isDense: true,
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            contentPadding: EdgeInsets.zero,
          ),
          onTapOutside: (_) => onDone(),
          onSubmitted: (_) => onMove(dRow: 1),
        ),
      ),
    );
  }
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

  bool _disposed = false;

  /// Whole numbers print without a trailing `.0`, so a reopened sheet looks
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
    subjectName: key.subjectName,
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

  /// Idempotent: the page disposes retired drafts after the frame, and again on
  /// its own dispose if that callback never ran.
  void dispose() {
    if (_disposed) return;
    _disposed = true;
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
/// chip clears it, so a teacher can undo a mis-tap instead of being forced into
/// one of the two answers.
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
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: selected ? tone.withValues(alpha: .14) : Colors.transparent,
              border: Border.all(color: selected ? tone : t.border),
              borderRadius: BorderRadius.circular(t.radiusSm),
            ),
            child: SizedBox(
              height: 28,
              child: Center(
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
          ),
        ),
      );
    }

    return Row(
      children: [
        chip(yesLabel, true),
        const SizedBox(width: 4),
        chip(noLabel, false),
      ],
    );
  }
}
