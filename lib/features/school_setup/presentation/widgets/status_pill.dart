import 'package:flutter/material.dart';

import '../../../../core/theme/app_tokens.dart'; // apna sahi path check kar lein

enum StatusPillKind { good, warn, bad }

class StatusPill extends StatelessWidget {
  const StatusPill({super.key, required this.label, required this.kind});

  final String label;
  final StatusPillKind kind;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final Color bg;
    final Color fg;
    switch (kind) {
      case StatusPillKind.good:
        bg = t.greenLt;
        fg = t.green;
        break;
      case StatusPillKind.warn:
        bg = t.amberLt;
        fg = t.amber;
        break;
      case StatusPillKind.bad:
        bg = t.redLt;
        fg = t.red;
        break;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(color: fg, fontWeight: FontWeight.w800, fontSize: 12),
      ),
    );
  }
}
