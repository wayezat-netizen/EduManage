import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

/// The filter bar that sits above a list/table: a search box that grows to fill
/// the row plus any number of filter controls, wrapping instead of overflowing
/// when the viewport gets tight.
///
/// This is the single toolbar primitive — pages should not hand-roll a
/// `Row(TextField, DropdownButton…)`, which is what made every list screen
/// space its filters differently and clip them on narrow windows.
class AppToolbar extends StatelessWidget {
  const AppToolbar({
    super.key,
    this.search,
    this.filters = const [],
    this.trailing = const [],
  });

  /// Search field (usually an [AppSearchField]). Takes the remaining width on
  /// wide screens and a full row on narrow ones.
  final Widget? search;

  /// Filter controls (usually [AppFilterDropdown]s), shown after the search.
  final List<Widget> filters;

  /// Right-aligned extras, e.g. a result count or an export button.
  final List<Widget> trailing;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Below this, controls stack full-width — a 220px dropdown next to a
        // search box is unusable on a phone.
        final stacked = constraints.maxWidth < 620;

        if (stacked) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (search != null) ...[search!, const SizedBox(height: 10)],
              for (final f in filters) ...[f, const SizedBox(height: 10)],
              if (trailing.isNotEmpty)
                Wrap(spacing: 10, runSpacing: 10, children: trailing),
            ],
          );
        }

        return Row(
          children: [
            if (search != null)
              Expanded(child: search!)
            else
              const Spacer(),
            for (final f in filters) ...[
              const SizedBox(width: 12),
              SizedBox(width: 190, child: f),
            ],
            for (final w in trailing) ...[const SizedBox(width: 12), w],
          ],
        );
      },
    );
  }
}

/// Debounce-free live search input with a clear button. Styling comes from the
/// app-wide `inputDecorationTheme`, so it matches every other field.
class AppSearchField extends StatefulWidget {
  const AppSearchField({
    super.key,
    required this.onChanged,
    this.hintText = 'Search…',
    this.controller,
  });

  final ValueChanged<String> onChanged;
  final String hintText;

  /// Optional external controller; one is created (and disposed) if omitted.
  final TextEditingController? controller;

  @override
  State<AppSearchField> createState() => _AppSearchFieldState();
}

class _AppSearchFieldState extends State<AppSearchField> {
  late final TextEditingController _controller =
      widget.controller ?? TextEditingController();
  bool _hasText = false;

  @override
  void initState() {
    super.initState();
    _hasText = _controller.text.isNotEmpty;
  }

  @override
  void dispose() {
    // Only dispose what we own.
    if (widget.controller == null) _controller.dispose();
    super.dispose();
  }

  void _handle(String value) {
    final has = value.isNotEmpty;
    if (has != _hasText) setState(() => _hasText = has);
    widget.onChanged(value);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return TextField(
      controller: _controller,
      onChanged: _handle,
      style: TextStyle(fontSize: 14, color: t.text),
      decoration: InputDecoration(
        hintText: widget.hintText,
        prefixIcon: Icon(Icons.search_rounded, size: 19, color: t.grayLt),
        prefixIconConstraints: const BoxConstraints(minWidth: 42),
        suffixIcon: _hasText
            ? IconButton(
                icon: const Icon(Icons.close_rounded, size: 17),
                tooltip: 'Clear',
                onPressed: () {
                  _controller.clear();
                  _handle('');
                },
              )
            : null,
      ),
    );
  }
}

/// A labelled filter dropdown with a built-in "all" option, so pages stop
/// re-implementing the `null → show everything` sentinel each time.
class AppFilterDropdown<T> extends StatelessWidget {
  const AppFilterDropdown({
    super.key,
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
    this.allLabel = 'All',
    this.icon,
  });

  final String label;

  /// `null` means "no filter" and renders as [allLabel].
  final T? value;
  final List<(T, String)> items;
  final ValueChanged<T?> onChanged;
  final String allLabel;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return DropdownButtonFormField<T?>(
      // `initialValue` is only read on the first build, so without a key tied
      // to it the control would keep showing a stale selection when the page
      // resets the filter externally (e.g. Departments ↔ Posts).
      key: ValueKey(value),
      initialValue: value,
      isExpanded: true,
      style: TextStyle(fontSize: 14, color: t.text),
      icon: Icon(Icons.expand_more_rounded, size: 19, color: t.grayLt),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: icon == null
            ? null
            : Icon(icon, size: 18, color: t.grayLt),
        prefixIconConstraints: const BoxConstraints(minWidth: 40),
      ),
      items: [
        DropdownMenuItem<T?>(value: null, child: Text(allLabel)),
        for (final (v, text) in items)
          DropdownMenuItem<T?>(
            value: v,
            child: Text(text, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: onChanged,
    );
  }
}

/// Compact "N of M shown" caption for the end of a toolbar.
class AppResultCount extends StatelessWidget {
  const AppResultCount({
    super.key,
    required this.shown,
    required this.total,
    this.noun = 'result',
  });

  final int shown;
  final int total;
  final String noun;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final plural = total == 1 ? noun : '${noun}s';
    return Text(
      shown == total ? '$total $plural' : '$shown of $total $plural',
      style: TextStyle(fontSize: 12.5, color: t.gray),
    );
  }
}
