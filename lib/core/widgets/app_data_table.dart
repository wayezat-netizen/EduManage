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
  });

  final String label;
  final Widget Function(T row) cell;

  /// If non-null, the column is sortable; returns the comparable sort key.
  final Comparable<Object?> Function(T row)? sortBy;
  final bool numeric;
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
    this.initialSortColumn,
    this.initialSortAscending = true,
    this.header,
    this.emptyTitle = 'Nothing here yet',
    this.emptyMessage,
    this.emptyIcon = Icons.inbox_outlined,
    this.emptyAction,
  });

  final List<T> rows;
  final List<AppColumn<T>> columns;
  final int rowsPerPage;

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

  @override
  State<AppDataTable<T>> createState() => _AppDataTableState<T>();
}

class _AppDataTableState<T> extends State<AppDataTable<T>> {
  int? _sortColumn;
  late bool _ascending;
  int _page = 0;

  /// Cached sort result. Recomputed only when the rows or the sort change —
  /// this used to copy and re-sort the entire row list on EVERY build, so any
  /// unrelated rebuild (hover, a parent setState, a provider tick) paid for a
  /// full sort of the table's data.
  List<T>? _sorted;

  @override
  void initState() {
    super.initState();
    _sortColumn = widget.initialSortColumn;
    _ascending = widget.initialSortAscending;
  }

  @override
  void didUpdateWidget(covariant AppDataTable<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Keep the current page valid if the row count shrank (e.g. after a filter).
    final maxPage = _maxPage;
    if (_page > maxPage) _page = maxPage;
    if (!identical(oldWidget.rows, widget.rows) ||
        oldWidget.columns != widget.columns) {
      _sorted = null;
    }
  }

  int get _maxPage =>
      widget.rows.isEmpty ? 0 : (widget.rows.length - 1) ~/ widget.rowsPerPage;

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
    final start = _page * widget.rowsPerPage;
    final pageRows = sorted.skip(start).take(widget.rowsPerPage).toList();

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
            builder: (context, constraints) => SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: ConstrainedBox(
                constraints: BoxConstraints(minWidth: constraints.maxWidth),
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
                        label: Text(widget.columns[i].label.toUpperCase()),
                        numeric: widget.columns[i].numeric,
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
          ),
          if (widget.rows.length > widget.rowsPerPage)
            _Pager(
              page: _page,
              maxPage: _maxPage,
              total: widget.rows.length,
              rowsPerPage: widget.rowsPerPage,
              onPrev: _page == 0 ? null : () => setState(() => _page--),
              onNext: _page >= _maxPage ? null : () => setState(() => _page++),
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
    required this.onPrev,
    required this.onNext,
  });

  final int page;
  final int maxPage;
  final int total;
  final int rowsPerPage;
  final VoidCallback? onPrev;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final from = page * rowsPerPage + 1;
    final to = ((page + 1) * rowsPerPage).clamp(0, total);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: t.border)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Text(
            '$from–$to of $total',
            style: TextStyle(color: t.gray, fontSize: 12),
          ),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 12),
            width: 1,
            height: 16,
            color: t.border,
          ),
          Text(
            'Page ${page + 1} of ${maxPage + 1}',
            style: TextStyle(
              color: t.gray,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 4),
          IconButton(
            onPressed: onPrev,
            icon: const Icon(Icons.chevron_left_rounded),
            tooltip: 'Previous',
          ),
          IconButton(
            onPressed: onNext,
            icon: const Icon(Icons.chevron_right_rounded),
            tooltip: 'Next',
          ),
        ],
      ),
    );
  }
}
