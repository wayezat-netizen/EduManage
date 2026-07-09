import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import 'app_card.dart';

/// Dashboard KPI tile — icon, value, label, optional delta. Used across all
/// role dashboards (attendance %, revenue, student count, …).
class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.tint,
    this.delta,
    this.deltaPositive = true,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color? tint;
  final String? delta;
  final bool deltaPositive;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final accent = tint ?? t.royal;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(t.radiusSm),
                ),
                child: Icon(icon, color: accent, size: 20),
              ),
              if (delta != null)
                Text(
                  delta!,
                  style: TextStyle(
                    color: deltaPositive ? t.green : t.red,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            value,
            style: TextStyle(
              color: t.text,
              fontSize: 26,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(label, style: TextStyle(color: t.gray, fontSize: 13)),
        ],
      ),
    );
  }
}
