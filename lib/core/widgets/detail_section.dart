import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import 'app_card.dart';

/// A titled card of read-only `label / value` pairs — the shared shape for every
/// "detail" screen (Staff Detail, Student Detail, …).
///
/// The pairs reflow from three columns on a wide desktop to one on a phone, so a
/// fourteen-row block never reads as a single tall ribbon of text on a monitor
/// nor overflows on a handset.
class DetailSection extends StatelessWidget {
  const DetailSection(this.title, this.icon, this.pairs, {super.key});

  final String title;
  final IconData icon;
  final List<DetailField> pairs;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: t.royal),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: t.text,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              // Up to three columns on a wide desktop, two on a tablet, one on
              // a phone — a 14-row block reads badly as a single tall column.
              final columns = constraints.maxWidth >= 900
                  ? 3
                  : constraints.maxWidth >= 560
                  ? 2
                  : 1;
              const gap = 24.0;
              final width =
                  (constraints.maxWidth - gap * (columns - 1)) / columns;
              return Wrap(
                spacing: gap,
                runSpacing: 14,
                children: [
                  for (final p in pairs) SizedBox(width: width, child: p),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

/// One "Label / value" pair. Renders an em dash for empty values.
class DetailField extends StatelessWidget {
  const DetailField(this.label, this.value, {super.key});

  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final empty = value == null || value!.trim().isEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: TextStyle(fontSize: 12, color: t.gray)),
        const SizedBox(height: 3),
        Text(
          empty ? '—' : value!.trim(),
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w500,
            color: empty ? t.grayLt : t.text,
          ),
        ),
      ],
    );
  }
}
