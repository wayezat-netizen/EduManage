import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

/// Consistent empty/placeholder state for lists and unbuilt screens.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.title,
    this.message,
    this.icon = Icons.inbox_outlined,
    this.action,
  });

  final String title;
  final String? message;
  final IconData icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // The glyph sits in a soft tinted disc so an empty list reads as a
            // finished, intentional state rather than a lone floating icon.
            Container(
              width: 80,
              height: 80,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [t.blueLt, t.violetLt],
                ),
                shape: BoxShape.circle,
                border: Border.all(color: t.royal.withValues(alpha: 0.12)),
                boxShadow: [
                  BoxShadow(
                    color: t.royal.withValues(alpha: 0.12),
                    blurRadius: 22,
                    offset: const Offset(0, 9),
                    spreadRadius: -10,
                  ),
                ],
              ),
              child: Icon(icon, size: 36, color: t.royal),
            ),
            const SizedBox(height: 20),
            Text(
              title,
              style: TextStyle(
                color: t.text,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (message != null) ...[
              const SizedBox(height: 8),
              Text(
                message!,
                textAlign: TextAlign.center,
                style: TextStyle(color: t.gray),
              ),
            ],
            if (action != null) ...[const SizedBox(height: 20), action!],
          ],
        ),
      ),
    );
  }
}
