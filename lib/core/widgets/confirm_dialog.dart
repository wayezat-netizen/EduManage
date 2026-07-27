import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import 'app_button.dart';
import 'app_dialog.dart';

/// The single confirmation gate for state-changing actions (approve, reject,
/// transfer, mark-left, delete…). Every destructive/irreversible action routes
/// through this before the repository mutation runs (plan §1: no bare
/// state-changing action without an explicit confirmation step).
///
/// Returns `true` only if the user explicitly confirms.
class ConfirmDialog extends StatelessWidget {
  const ConfirmDialog({
    super.key,
    required this.title,
    required this.message,
    this.confirmLabel = 'Confirm',
    this.cancelLabel = 'Cancel',
    this.destructive = false,
  });

  final String title;
  final String message;
  final String confirmLabel;
  final String cancelLabel;
  final bool destructive;

  /// Shows the dialog and resolves to whether the user confirmed.
  static Future<bool> show(
    BuildContext context, {
    required String title,
    required String message,
    String confirmLabel = 'Confirm',
    String cancelLabel = 'Cancel',
    bool destructive = false,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (_) => ConfirmDialog(
        title: title,
        message: message,
        confirmLabel: confirmLabel,
        cancelLabel: cancelLabel,
        destructive: destructive,
      ),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return AppDialog(
      title: title,
      // A severity glyph makes the gate scannable: red warning for destructive
      // actions, a calm blue query for ordinary confirmations.
      icon: destructive
          ? Icons.warning_amber_rounded
          : Icons.help_outline_rounded,
      iconColor: destructive ? t.red : t.royal,
      content: Text(message, style: TextStyle(color: t.gray, height: 1.5)),
      actions: [
        AppButton(
          label: cancelLabel,
          variant: AppButtonVariant.text,
          onPressed: () => Navigator.of(context).pop(false),
        ),
        AppButton(
          label: confirmLabel,
          variant: destructive
              ? AppButtonVariant.destructive
              : AppButtonVariant.primary,
          onPressed: () => Navigator.of(context).pop(true),
        ),
      ],
    );
  }
}
