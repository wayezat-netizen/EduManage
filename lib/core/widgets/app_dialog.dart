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
  });

  final String title;
  final Widget content;
  final List<Widget>? actions;
  final double? width;

  static Future<T?> show<T>(
    BuildContext context, {
    required String title,
    required Widget content,
    List<Widget>? actions,
    double? width,
  }) {
    return showDialog<T>(
      context: context,
      builder: (_) => AppDialog(
        title: title,
        content: content,
        actions: actions,
        width: width,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(t.radiusLg),
      ),
      title: Text(
        title,
        style: TextStyle(fontWeight: FontWeight.w700, color: t.text),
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
