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

    // (resting bg, hover/pressed bg, fg, border) per variant. Primary now leads
    // with the blue accent — enterprise primary action.
    final (bg, bgActive, fg, border) = switch (variant) {
      AppButtonVariant.primary => (t.royal, t.royalHover, Colors.white, null),
      AppButtonVariant.destructive => (
        t.red,
        _darken(t.red),
        Colors.white,
        null,
      ),
      AppButtonVariant.ghost => (t.surface, t.bg2, t.text, t.border2),
      AppButtonVariant.text => (Colors.transparent, t.blueLt, t.royal, null),
    };

    final spinnerColor =
        variant == AppButtonVariant.ghost || variant == AppButtonVariant.text
        ? t.royal
        : Colors.white;

    final content = loading
        ? SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: spinnerColor,
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 16),
                const SizedBox(width: 7),
              ],
              // Flexible + ellipsis: a long label in a narrow slot — a phone's
              // page-action strip, a dialog footer — used to paint the debug
              // stripe over the button and clip the end of its own text. The
              // icon keeps its size; only the label gives way, and only when
              // there genuinely is not room for it.
              Flexible(
                child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            ],
          );

    Color? resolveBg(Set<WidgetState> states) {
      if (states.contains(WidgetState.disabled)) {
        return bg.withValues(alpha: 0.5);
      }
      if (states.contains(WidgetState.pressed) ||
          states.contains(WidgetState.hovered) ||
          states.contains(WidgetState.focused)) {
        return bgActive;
      }
      return bg;
    }

    final button = ElevatedButton(
      onPressed: disabled ? null : onPressed,
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith(resolveBg),
        foregroundColor: WidgetStateProperty.resolveWith(
          (s) =>
              s.contains(WidgetState.disabled) ? fg.withValues(alpha: 0.7) : fg,
        ),
        overlayColor: const WidgetStatePropertyAll(Colors.transparent),
        elevation: const WidgetStatePropertyAll(0),
        shadowColor: const WidgetStatePropertyAll(Colors.transparent),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: 18, vertical: 13),
        ),
        textStyle: const WidgetStatePropertyAll(
          TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
        ),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(t.radiusSm),
            side: border != null ? BorderSide(color: border) : BorderSide.none,
          ),
        ),
      ),
      child: content,
    );

    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }

  static Color _darken(Color c, [double amt = 0.1]) =>
      Color.lerp(c, const Color(0xFF000000), amt)!;
}
