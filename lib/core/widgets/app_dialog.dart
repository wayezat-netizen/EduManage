import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import 'page_scaffold.dart' show responsiveDialogWidth;

/// The single dialog chrome for the whole app — a themed [AlertDialog] with
/// consistent title/border/width. Compose it directly for stateful dialogs
/// (e.g. a form dialog owning its own submitting state), or use [show] for a
/// simple static-content dialog (a confirmation, a read-only detail view).
class AppDialog extends StatelessWidget {
  const AppDialog({
    super.key,
    required this.title,
    required this.content,
    this.actions,
    this.width,
    this.icon,
    this.iconColor,
  });

  final String title;
  final Widget content;
  final List<Widget>? actions;
  final double? width;

  /// Optional glyph shown in a tinted disc beside the title — a severity/type
  /// cue for confirmations and detail dialogs. Null keeps the plain title.
  final IconData? icon;
  final Color? iconColor;

  static Future<T?> show<T>(
    BuildContext context, {
    required String title,
    required Widget content,
    List<Widget>? actions,
    double? width,
    IconData? icon,
    Color? iconColor,
  }) {
    return showDialog<T>(
      context: context,
      builder: (_) => AppDialog(
        title: title,
        content: content,
        actions: actions,
        width: width,
        icon: icon,
        iconColor: iconColor,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final accent = iconColor ?? t.royal;
    final titleStyle = TextStyle(fontWeight: FontWeight.w700, color: t.text);
    return AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(t.radiusLg),
      ),
      title: icon == null
          ? Text(title, style: titleStyle)
          : Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: accent, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(title, style: titleStyle)),
              ],
            ),
      content: SizedBox(
        width: width ?? responsiveDialogWidth(context),
        child: content,
      ),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      actions: actions,
    );
  }
}
