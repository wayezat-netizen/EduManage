import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

/// The single toast/snackbar surface for the whole app — pick a tone instead
/// of hand-rolling `ScaffoldMessenger.of(context).showSnackBar(SnackBar(...))`
/// with ad hoc colors per screen.
class AppSnackbar {
  AppSnackbar._();

  static void success(BuildContext context, String message) => _show(
        context,
        message,
        icon: Icons.check_circle_rounded,
        colorOf: (t) => t.green,
      );

  static void error(BuildContext context, String message) => _show(
        context,
        message,
        icon: Icons.error_rounded,
        colorOf: (t) => t.red,
      );

  static void warning(BuildContext context, String message) => _show(
        context,
        message,
        icon: Icons.warning_rounded,
        colorOf: (t) => t.amber,
      );

  static void info(BuildContext context, String message) => _show(
        context,
        message,
        icon: Icons.info_rounded,
        colorOf: (t) => t.royal,
      );

  static void _show(
    BuildContext context,
    String message, {
    required IconData icon,
    required Color Function(AppTokens) colorOf,
  }) {
    final t = Theme.of(context).extension<AppTokens>()!;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          backgroundColor: colorOf(t),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(t.radiusSm)),
          content: Row(
            children: [
              Icon(icon, color: Colors.white, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      );
  }
}
