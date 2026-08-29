import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

/// Surface container matching the prototype's `.card`. Reads radius/border/
/// shadow from [AppTokens] so it looks right in every theme.
///
/// When [onTap] is set the card becomes interactive and gains a subtle
/// hover lift + border highlight (skipped under "reduce motion").
class AppCard extends StatefulWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  @override
  State<AppCard> createState() => _AppCardState();
}

class _AppCardState extends State<AppCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final interactive = widget.onTap != null;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final lifted = interactive && _hovered && !reduceMotion;

    final decorated = AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      padding: widget.padding,
      transform: Matrix4.translationValues(0, lifted ? -2 : 0, 0),
      decoration: BoxDecoration(
        color: t.surface,
        // radiusLg (16) — one card radius everywhere in the app.
        borderRadius: BorderRadius.circular(t.radiusLg),
        border: Border.all(
          color: lifted ? t.royal : t.border.withValues(alpha: 0.92),
        ),
        // On hover the card lifts 2px and the shadow deepens to match — a
        // believable slate-tinted lift (same ramp as the theme's shadows).
        boxShadow: lifted
            ? const [
                BoxShadow(
                  color: Color(0x1A0F172A),
                  blurRadius: 24,
                  offset: Offset(0, 10),
                  spreadRadius: -10,
                ),
                BoxShadow(
                  color: Color(0x0F0F172A),
                  blurRadius: 4,
                  offset: Offset(0, 2),
                  spreadRadius: -2,
                ),
              ]
            : t.shadowMd,
      ),
      child: widget.child,
    );

    if (!interactive) return decorated;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      // Isolate the hover animation. It animates a blurred `boxShadow`, which
      // Skia re-rasterises on every one of the 140ms of frames; without a
      // boundary that repaint is charged to the nearest enclosing layer, so
      // hovering one card in a grid repainted its siblings too. Only
      // interactive cards get the extra layer — a static card never animates,
      // and a boundary it doesn't need is pure cost. Same reasoning as the
      // per-tile boundary in StatCardGrid.
      child: RepaintBoundary(
        child: GestureDetector(onTap: widget.onTap, child: decorated),
      ),
    );
  }
}
