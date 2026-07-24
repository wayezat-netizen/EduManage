import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import 'app_card.dart';

/// One row in an [ActivityFeedCard] — a tinted icon chip, a two-part sentence
/// ([boldPrefix] rendered bold, [text] the remainder), and a relative
/// timestamp.
class ActivityItem {
  const ActivityItem({
    required this.icon,
    required this.tint,
    required this.boldPrefix,
    required this.text,
    required this.timestamp,
  });

  final IconData icon;
  final Color tint;
  final String boldPrefix;
  final String text;
  final DateTime timestamp;
}

/// A mixed-event activity log card — generalizes what used to be a
/// page-private "Recent Notices" row into a shared primitive that can carry
/// any event type (payments, admissions, exam publishing, attendance, …).
class ActivityFeedCard extends StatelessWidget {
  const ActivityFeedCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.items,
    this.onViewAll,
  });

  final String title;
  final String subtitle;
  final List<ActivityItem> items;
  final VoidCallback? onViewAll;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 12, 16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          color: t.text,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: TextStyle(color: t.gray, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                if (onViewAll != null)
                  TextButton(
                    onPressed: onViewAll,
                    child: Text('View all', style: TextStyle(color: t.royal)),
                  ),
              ],
            ),
          ),
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 20),
              child: Text('Nothing recent.', style: TextStyle(color: t.gray)),
            )
          else
            for (final item in items)
              Container(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: t.border)),
                ),
                child: _ActivityRow(item: item),
              ),
        ],
      ),
    );
  }
}

class _ActivityRow extends StatelessWidget {
  const _ActivityRow({required this.item});

  final ActivityItem item;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: item.tint.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          alignment: Alignment.center,
          child: Icon(item.icon, size: 16, color: item.tint),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text.rich(
                TextSpan(
                  style: TextStyle(color: t.text, fontSize: 13, height: 1.4),
                  children: [
                    TextSpan(
                      text: item.boldPrefix,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    TextSpan(text: item.text),
                  ],
                ),
              ),
              const SizedBox(height: 3),
              Text(
                _relativeTime(item.timestamp),
                style: TextStyle(color: t.grayLt, fontSize: 11.5),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

String _relativeTime(DateTime d) {
  final diff = DateTime.now().difference(d);
  if (diff.inMinutes < 1) return 'Just now';
  if (diff.inMinutes < 60) {
    return '${diff.inMinutes} minute${diff.inMinutes == 1 ? '' : 's'} ago';
  }
  if (diff.inHours < 24) {
    return '${diff.inHours} hour${diff.inHours == 1 ? '' : 's'} ago';
  }
  final days = diff.inDays;
  if (days == 1) return 'Yesterday';
  return '$days days ago';
}
