import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

enum BadgeTone { success, danger, warning, neutral, info }

/// Pill badge for statuses (present/absent, paid/overdue, approved/pending…).
/// Pass a raw status string via [StatusBadge.forStatus] to auto-pick a tone.
class StatusBadge extends StatelessWidget {
  const StatusBadge(this.label, {super.key, this.tone = BadgeTone.neutral});

  final String label;
  final BadgeTone tone;

  /// Maps common status strings to a tone so callers don't repeat the mapping.
  factory StatusBadge.forStatus(String status) {
    final s = status.toLowerCase();
    final tone = switch (s) {
      'present' || 'paid' || 'approved' || 'active' => BadgeTone.success,
      'absent' || 'overdue' || 'rejected' || 'expelled' || 'r' => BadgeTone.danger,
      'leave' || 'late' || 'pending' => BadgeTone.warning,
      _ => BadgeTone.neutral,
    };
    return StatusBadge(status, tone: tone);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final (fg, bg) = switch (tone) {
      BadgeTone.success => (t.green, t.greenLt),
      BadgeTone.danger => (t.red, t.redLt),
      BadgeTone.warning => (t.amber, t.amberLt),
      BadgeTone.info => (t.royal, t.blueLt),
      BadgeTone.neutral => (t.gray, t.bg2),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        // A hairline of the foreground colour crisps the pill so it reads as an
        // intentional chip (Stripe/Linear register) rather than a flat fill.
        border: Border.all(color: fg.withValues(alpha: 0.22)),
      ),
      child: Text(
        _titleCase(label),
        style: TextStyle(
          color: fg,
          fontSize: 12,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.1,
        ),
      ),
    );
  }

  /// Normalizes chip casing so statuses read consistently across every screen
  /// ("active" → "Active", "under review" → "Under Review"), instead of some
  /// tables showing lower-case and others title-case for the same concept.
  static String _titleCase(String s) => s
      .split(' ')
      .map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}')
      .join(' ');
}
