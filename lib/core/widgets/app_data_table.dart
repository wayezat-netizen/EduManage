import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import 'app_card.dart';
import 'empty_state.dart';

/// One column of an [AppDataTable]. [cell] builds the content for a given row;
/// if [sortBy] is non-null the column header becomes clickable and sorts on the
/// returned key. Set [numeric] to right-align amounts/counts.
class AppColumn<T> {
  const AppColumn({
    required this.label,
    required this.cell,
    this.sortBy,
    this.numeric = false,
    this.fill = false,
  });

  final String label;
  final Widget Function(T row) cell;

  /// If non-null, the column is sortable; returns the comparable sort key.
  final Comparable<Object?> Function(T row)? sortBy;
  final bool numeric;

  /// Takes the table's spare width instead of sharing it with every other
  /// column. See [AppDataTable] for why one column has to.
  final bool fill;
}

/// Shared sortable + paginated data table — the single table primitive for the
/// whole app (CLAUDE.md: "exactly one AppDataTable, never a bespoke table per
/// screen"). Wraps a Material [DataTable] in an [AppCard] with horizontal
/// scroll and [AppTokens] styling, and adds client-side sort + pagination.
///
/// Row actions are just a column whose [AppColumn.cell] builds a button — no
/// separate actions concept is needed.
class AppDataTable<T> extends StatefulWidget {
  const AppDataTable({
    super.key,
    required this.rows,
    required this.columns,
    this.rowsPerPage = 10,
    this.rowsPerPageOptions = const [10, 25, 50],
    this.initialSortColumn,
    this.initialSortAscending = true,
    this.header,
    this.emptyTitle = 'Nothing here yet',
    this.emptyMessage,
    this.emptyIcon = Icons.inbox_outlined,
    this.emptyAction,
    this.itemLabel,
    this.compactBelow = 720,
  });

  final List<T> rows;
  final List<AppColumn<T>> columns;
  final int rowsPerPage;

  /// Choices offered by the "Rows per page" dropdown in the footer. Must
  /// include [rowsPerPage] itself so the initial value has somewhere to land.
  final List<int> rowsPerPageOptions;

  /// Index into [columns] to sort by on first build (must have a [AppColumn.sortBy]).
  final int? initialSortColumn;
  final bool initialSortAscending;

  /// Optional toolbar (search/filters) rendered inside the card, above the
  /// column headings — so filters read as part of the table, not as a
  /// detached box floating above it.
  final Widget? header;

  /// Shown in place of the column headings when [rows] is empty. Without this
  /// an empty table renders as a bare heading band over dead space.
  final String emptyTitle;
  final String? emptyMessage;
  final IconData emptyIcon;
  final Widget? emptyAction;

  /// Plural noun for the footer count, e.g. "classes" → "Showing 1–12 of 21
  /// classes". Omit for a bare "Showing 1–12 of 21".
  final String? itemLabel;

  /// Below this width the grid is replaced by one stacked card per row: the
  /// first column becomes the card's title, the rest become label/value lines
  /// and the actions column moves to the bottom. An eight-column table on a
  /// phone is otherwise a single visible column plus a sideways drag.
  /// Pass `0` to always keep the grid.
  final double compactBelow;

  @override
  State<AppDataTable<T>> createState() => _AppDataTableState<T>();
}

class _AppDataTableState<T> extends State<AppDataTable<T>> {
  int? _sortColumn;
  late bool _ascending;
  int _page = 0;
  late int _rowsPerPage;

  /// Cached sort result. Recomputed only when the rows or the sort change —
  /// this used to copy and re-sort the entire row list on EVERY build, so any
  /// unrelated rebuild (hover, a parent setState, a provider tick) paid for a
  /// full sort of the table's data.
  List<T>? _sorted;

  /// Owned by the table so the [Scrollbar] and the body it scrolls share one
  /// controller (a Scrollbar without one can't attach to the inner view).
  final ScrollController _hScroll = ScrollController();

  /// The column that absorbs the table's spare width: whichever one asks for
  /// it, otherwise the first titled text column (the name/description column
  /// every table has, and the one that most wants the room). -1 when there is
  /// none, which leaves Material's even split — right for an all-numeric
  /// table, where no single column deserves the slack.
  int get _fillColumn {
    final asked = widget.columns.indexWhere((c) => c.fill);
    if (asked != -1) return asked;
    return widget.columns.indexWhere((c) => !c.numeric && c.label.isNotEmpty);
  }

  @override
  void initState() {
    super.initState();
    _sortColumn = widget.initialSortColumn;
    _ascending = widget.initialSortAscending;
    _rowsPerPage = widget.rowsPerPage;
  }

  @override
  void dispose() {
    _hScroll.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant AppDataTable<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Keep the current page valid if the row count shrank (e.g. after a filter).
    final maxPage = _maxPage;
    if (_page > maxPage) _page = maxPage;
    // Identity alone is not enough: a caller that mutates its list in place
    // hands back the SAME instance, so the cached sort would stay on screen
    // after rows were added or removed. Comparing the length as well catches
    // that. (An in-place edit that keeps the length is undetectable from here —
    // callers should hand over a new list, which every caller currently does.)
    if (!identical(oldWidget.rows, widget.rows) ||
        oldWidget.rows.length != widget.rows.length ||
        oldWidget.columns != widget.columns) {
      _sorted = null;
    }
  }

  int get _maxPage =>
      widget.rows.isEmpty ? 0 : (widget.rows.length - 1) ~/ _rowsPerPage;

  /// Invalidate the cache whenever the sort itself changes.
  void _resort(int column, bool ascending) {
    setState(() {
      _sortColumn = column;
      _ascending = ascending;
      _sorted = null;
    });
  }

  List<T> get _sortedRows {
    final cached = _sorted;
    if (cached != null) return cached;
    final rows = [...widget.rows];
    final col = _sortColumn;
    if (col != null && widget.columns[col].sortBy != null) {
      final key = widget.columns[col].sortBy!;
      rows.sort((a, b) {
        final result = key(a).compareTo(key(b));
        return _ascending ? result : -result;
      });
    }
    return _sorted = rows;
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final sorted = _sortedRows;
    final start = _page * _rowsPerPage;
    final pageRows = sorted.skip(start).take(_rowsPerPage).toList();

    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.header != null)
            Container(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: t.border)),
              ),
              child: widget.header,
            ),
          if (widget.rows.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: EmptyState(
                icon: widget.emptyIcon,
                title: widget.emptyTitle,
                message: widget.emptyMessage,
                action: widget.emptyAction,
              ),
            )
          else
            // The table is stretched to at least the container width so the
            // heading band (and every row's hover/divider) fills the whole card
            // instead of stopping at the intrinsic text width and leaving a dead
            // white gap on the right. It still scrolls horizontally when the
            // columns genuinely need more room than the viewport.
            LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth < widget.compactBelow) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final row in pageRows)
                        _CompactRow<T>(row: row, columns: widget.columns),
                    ],
                  );
                }
                return Scrollbar(
                  controller: _hScroll,
                  // Always visible when the columns overflow: without a thumb the
                  // fact that more columns exist off-screen was undiscoverable.
                  thumbVisibility: true,
                  child: SingleChildScrollView(
                    controller: _hScroll,
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.only(bottom: 10),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minWidth: constraints.maxWidth,
                      ),
                      child: DataTable(
                        sortColumnIndex: _sortColumn,
                        sortAscending: _ascending,
                        // Styling (heading band, row heights, spacing, text styles) is
                        // inherited from the app-wide `dataTableTheme`.
                        showBottomBorder: false,
                        dividerThickness: 1,
                        columns: [
                          for (var i = 0; i < widget.columns.length; i++)
                            DataColumn(
                              label: Text(
                                widget.columns[i].label.toUpperCase(),
                              ),
                              numeric: widget.columns[i].numeric,
                              // Spare width goes to ONE column rather than
                              // being split evenly across all of them, which
                              // is Material's default and is what spread four
                              // short columns across a wide card with dead
                              // gaps between them. With a filler the rest sit
                              // at their content width, like a sheet.
                              columnWidth: i == _fillColumn
                                  ? const IntrinsicColumnWidth(flex: 1)
                                  : null,
                              onSort: widget.columns[i].sortBy == null
                                  ? null
                                  : _resort,
                            ),
                        ],
                        rows: [
                          for (final row in pageRows)
                            DataRow(
                              // Subtle row hover — the enterprise "this row is live" cue.
                              color: WidgetStateProperty.resolveWith(
                                (states) => states.contains(WidgetState.hovered)
                                    ? t.bg2
                                    : null,
                              ),
                              cells: [
                                for (final col in widget.columns)
                                  DataCell(col.cell(row)),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          if (widget.rows.isNotEmpty)
            _Pager(
              page: _page,
              maxPage: _maxPage,
              total: widget.rows.length,
              rowsPerPage: _rowsPerPage,
              rowsPerPageOptions: widget.rowsPerPageOptions,
              itemLabel: widget.itemLabel,
              onPageSelected: (page) => setState(() => _page = page),
              onPrev: _page == 0 ? null : () => setState(() => _page--),
              onNext: _page >= _maxPage ? null : () => setState(() => _page++),
              onRowsPerPageChanged: (value) => setState(() {
                _rowsPerPage = value;
                _page = 0;
              }),
            ),
        ],
      ),
    );
  }
}

/// One table row rendered as a stacked card for narrow viewports.
///
/// The first column is the card's identity (it is always the name/title column
/// by convention), a column labelled `Actions` — or one with no label, which is
/// how action columns are declared — is pinned to the bottom right, and
/// everything else becomes a `LABEL   value` line.
class _CompactRow<T> extends StatelessWidget {
  const _CompactRow({required this.row, required this.columns});

  final T row;
  final List<AppColumn<T>> columns;

  bool _isActions(AppColumn<T> c) =>
      c.label.trim().isEmpty || c.label.toLowerCase() == 'actions';

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final title = columns.isEmpty ? null : columns.first;
    final actions = columns.where(_isActions).toList();
    final details = [
      for (var i = 1; i < columns.length; i++)
        if (!_isActions(columns[i])) columns[i],
    ];

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: t.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null && !_isActions(title)) ...[
            Align(alignment: Alignment.centerLeft, child: title.cell(row)),
            const SizedBox(height: 10),
          ],
          for (final col in details)
            Padding(
              padding: const EdgeInsets.only(bottom: 7),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 104,
                    child: Text(
                      col.label.toUpperCase(),
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                        color: t.grayLt,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: col.cell(row),
                    ),
                  ),
                ],
              ),
            ),
          if (actions.isNotEmpty)
            Align(
              alignment: Alignment.centerRight,
              child: Wrap(
                spacing: 4,
                children: [for (final col in actions) col.cell(row)],
              ),
            ),
        ],
      ),
    );
  }
}

class _Pager extends StatelessWidget {
  const _Pager({
    required this.page,
    required this.maxPage,
    required this.total,
    required this.rowsPerPage,
    required this.rowsPerPageOptions,
    required this.itemLabel,
    required this.onPageSelected,
    required this.onPrev,
    required this.onNext,
    required this.onRowsPerPageChanged,
  });

  final int page;
  final int maxPage;
  final int total;
  final int rowsPerPage;
  final List<int> rowsPerPageOptions;
  final String? itemLabel;
  final ValueChanged<int> onPageSelected;
  final VoidCallback? onPrev;
  final VoidCallback? onNext;
  final ValueChanged<int> onRowsPerPageChanged;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final from = total == 0 ? 0 : page * rowsPerPage + 1;
    final to = ((page + 1) * rowsPerPage).clamp(0, total);
    final countText = itemLabel == null
        ? 'Showing $from–$to of $total'
        : 'Showing $from–$to of $total $itemLabel';

    // Guarantees the current value is always a valid dropdown item even if a
    // caller passes a rowsPerPage that isn't in rowsPerPageOptions.
    final options = {rowsPerPage, ...rowsPerPageOptions}.toList()..sort();

    final countLabel = Text(
      countText,
      style: TextStyle(
        color: t.gray,
        fontSize: 12.5,
        fontWeight: FontWeight.w500,
      ),
    );

    final controls = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Rows per page',
          style: TextStyle(
            color: t.gray,
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(width: 8),
        _RowsPerPageDropdown(
          value: rowsPerPage,
          options: options,
          onChanged: onRowsPerPageChanged,
        ),
        const SizedBox(width: 12),
        _PagerButton(
          icon: Icons.chevron_left_rounded,
          onPressed: onPrev,
          tooltip: 'Previous',
        ),
        const SizedBox(width: 6),
        for (final index in _visiblePages)
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: _PageNumberButton(
              number: index + 1,
              selected: index == page,
              onPressed: index == page ? null : () => onPageSelected(index),
            ),
          ),
        _PagerButton(
          icon: Icons.chevron_right_rounded,
          onPressed: onNext,
          tooltip: 'Next',
        ),
      ],
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: t.border)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // The controls are a fixed-width cluster: caption + page-size
          // dropdown + up to five page buttons. On a phone that cluster is
          // wider than the card, and a Wrap can't help because the overflow is
          // *inside* one of its children. So below this width the count moves
          // to its own line and the cluster scrolls sideways — the same escape
          // hatch the table body itself uses — instead of overflowing.
          if (constraints.maxWidth < 620) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                countLabel,
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: controls,
                ),
              ],
            );
          }
          return Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 16,
            runSpacing: 10,
            children: [countLabel, controls],
          );
        },
      ),
    );
  }

  /// Keep the footer compact while preserving a direct route to the first,
  /// current and final pages on long lists.
  List<int> get _visiblePages {
    if (maxPage <= 4) return List.generate(maxPage + 1, (index) => index);
    final pages = <int>{0, maxPage, page - 1, page, page + 1}
      ..removeWhere((index) => index < 0 || index > maxPage);
    return pages.toList()..sort();
  }
}

/// Bordered rounded-square dropdown for the page-size choice, matching the
/// reference footer's "Rows per page  [10 ▾]" control.
class _RowsPerPageDropdown extends StatelessWidget {
  const _RowsPerPageDropdown({
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final int value;
  final List<int> options;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Container(
      height: 32,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: t.border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          value: value,
          isDense: true,
          icon: Icon(
            Icons.keyboard_arrow_down_rounded,
            size: 18,
            color: t.gray,
          ),
          style: TextStyle(
            color: t.text,
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
          ),
          borderRadius: BorderRadius.circular(10),
          items: [
            for (final n in options)
              DropdownMenuItem(value: n, child: Text('$n')),
          ],
          onChanged: (v) {
            if (v != null) onChanged(v);
          },
        ),
      ),
    );
  }
}

/// Bordered rounded-square prev/next chevron button — matches the page-number
/// buttons' shape so the whole pager reads as one connected control group.
class _PagerButton extends StatelessWidget {
  const _PagerButton({
    required this.icon,
    required this.onPressed,
    required this.tooltip,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final enabled = onPressed != null;
    return Tooltip(
      message: tooltip,
      child: SizedBox(
        width: 32,
        height: 32,
        child: Material(
          color: t.surface,
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(8),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: t.border),
              ),
              alignment: Alignment.center,
              child: Icon(icon, size: 18, color: enabled ? t.text : t.grayLt),
            ),
          ),
        ),
      ),
    );
  }
}

/// Rounded-square page-number button — filled brand blue when selected,
/// bordered/neutral otherwise, matching the reference footer exactly.
class _PageNumberButton extends StatelessWidget {
  const _PageNumberButton({
    required this.number,
    required this.selected,
    required this.onPressed,
  });

  final int number;
  final bool selected;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return SizedBox(
      width: 32,
      height: 32,
      child: Material(
        color: selected ? t.royal : t.surface,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: selected ? null : Border.all(color: t.border),
            ),
            alignment: Alignment.center,
            child: Text(
              '$number',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : t.gray,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
