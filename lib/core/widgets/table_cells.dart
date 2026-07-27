/// The shared table-cell vocabulary used by every management table in the app.
/// Defined once so School Setup, Staff and every later module render a name, a
/// secondary value and a row's actions identically — instead of each page
/// hand-rolling its own `Text` styling and action buttons.
library;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../theme/app_tokens.dart';

/// The leading identity cell: a bold name with an optional muted second line
/// (description, code, owning section…).
class NameCell extends StatelessWidget {
  const NameCell(this.name, {super.key, this.subtitle, this.icon, this.tint});

  final String name;
  final String? subtitle;

  /// Optional square glyph before the name — used where a row benefits from a
  /// visual anchor (sections, departments).
  final IconData? icon;
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final accent = tint ?? t.royal;

    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 13.5,
            color: t.text,
          ),
        ),
        if (subtitle case final s? when s.trim().isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(
            s,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11.5, color: t.gray),
          ),
        ],
      ],
    );

    if (icon == null) {
      // Cap the width so a long description can't push the table into a
      // horizontal scroll on its own.
      return ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 280),
        child: text,
      );
    }

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 300),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, size: 16, color: accent),
          ),
          const SizedBox(width: 10),
          Flexible(child: text),
        ],
      ),
    );
  }
}

/// A secondary value, rendering an em dash when there's nothing to show — so
/// blank cells read as "no value" rather than a rendering bug.
class ValueCell extends StatelessWidget {
  const ValueCell(this.value, {super.key, this.muted = false, this.maxWidth});

  final String? value;
  final bool muted;
  final double? maxWidth;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final text = value?.trim();
    final empty = text == null || text.isEmpty;
    final child = Text(
      empty ? '—' : text,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: 13,
        color: empty || muted ? t.gray : t.text,
      ),
    );
    return maxWidth == null
        ? child
        : ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth!),
            child: child,
          );
  }
}

/// A count, rendered in the tabular weight used for every numeric column.
class CountCell extends StatelessWidget {
  const CountCell(this.value, {super.key});

  final int value;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Text(
      '$value',
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        fontFeatures: const [FontFeature.tabularFigures()],
        color: value == 0 ? t.grayLt : t.text,
      ),
    );
  }
}

/// One date, formatted the same way in every setup table.
class DateCell extends StatelessWidget {
  const DateCell(this.date, {super.key, this.withTime = false});

  final DateTime? date;
  final bool withTime;

  static final _date = DateFormat('dd MMM yyyy');
  static final _dateTime = DateFormat('dd MMM yyyy, h:mm a');

  @override
  Widget build(BuildContext context) {
    final d = date;
    return ValueCell(d == null ? null : (withTime ? _dateTime : _date).format(d));
  }
}

/// One row action — an icon button with a tooltip. [danger] tints it red for
/// destructive operations.
class RowAction {
  const RowAction({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.danger = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final bool danger;
}

/// The trailing actions cell. Fixed spacing and hit targets so the last column
/// is the same width on every setup screen.
class RowActions extends StatelessWidget {
  const RowActions(this.actions, {super.key});

  final List<RowAction> actions;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final a in actions)
          IconButton(
            onPressed: a.onPressed,
            icon: Icon(a.icon, size: 17),
            tooltip: a.tooltip,
            visualDensity: VisualDensity.compact,
            padding: const EdgeInsets.all(6),
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            style: IconButton.styleFrom(
              foregroundColor: a.danger ? t.red : t.gray,
              hoverColor: (a.danger ? t.red : t.royal).withValues(alpha: 0.10),
              // Rounded-square hover (not the default circle) — the modern
              // table-action idiom, and it matches the app's radiusSm corners.
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(t.radiusSm),
              ),
            ),
          ),
      ],
    );
  }
}
