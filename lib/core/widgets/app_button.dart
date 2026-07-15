import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

enum AppButtonVariant { primary, ghost, text, destructive }

/// The single button shape for the whole app — pick a [variant] instead of
/// reaching for raw `ElevatedButton`/`OutlinedButton`/`TextButton`. Handles
/// its own loading spinner (keeps the button's width stable) so callers never
/// hand-roll a `_BtnSpinner` per screen.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.variant = AppButtonVariant.primary,
    this.loading = false,
    this.expand = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final AppButtonVariant variant;
  final bool loading;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final disabled = onPressed == null || loading;

    final (bg, fg, border) = switch (variant) {
      AppButtonVariant.primary => (t.navy, Colors.white, null),
      AppButtonVariant.destructive => (t.red, Colors.white, null),
      AppButtonVariant.ghost => (t.surface, t.text, t.border),
      AppButtonVariant.text => (Colors.transparent, t.royal, null),
    };

    final spinnerColor = variant == AppButtonVariant.ghost || variant == AppButtonVariant.text
        ? t.royal
        : Colors.white;

    final content = loading
        ? SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2, color: spinnerColor),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 16),
                const SizedBox(width: 7),
              ],
              Text(label),
            ],
          );

    final button = ElevatedButton(
      onPressed: disabled ? null : onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: bg,
        disabledBackgroundColor: bg.withValues(alpha: 0.55),
        foregroundColor: fg,
        disabledForegroundColor: fg.withValues(alpha: 0.8),
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(t.radiusSm),
          side: border != null ? BorderSide(color: border) : BorderSide.none,
        ),
      ),
      child: content,
    );

    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}
