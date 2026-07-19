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
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    final lifted = interactive && _hovered && !reduceMotion;

    final decorated = AnimatedContainer(
      duration: const Duration(milliseconds: 140),
      curve: Curves.easeOut,
      padding: widget.padding,
      transform: Matrix4.translationValues(0, lifted ? -2 : 0, 0),
      decoration: BoxDecoration(
        color: t.surface,
        // radiusLg (16) — one card radius everywhere in the app.
        borderRadius: BorderRadius.circular(t.radiusLg),
        border: Border.all(color: lifted ? t.royal : t.border),
        boxShadow: t.shadowMd,
      ),
      child: widget.child,
    );

    if (!interactive) return decorated;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(onTap: widget.onTap, child: decorated),
    );
  }
}
