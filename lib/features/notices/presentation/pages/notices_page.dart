// lib/features/notices/presentation/pages/notice_board_page.dart
import 'package:flutter/material.dart';
import '../../../../core/theme/app_tokens.dart';

class NoticeBoardPage extends StatelessWidget {
  const NoticeBoardPage({super.key});

  static final _notices = [
    _Notice(
      'Holiday Notice',
      'School will remain closed on 14th August. Classes resume on 15th August.',
      'Admin Office · 2 days ago',
      Icons.notifications_none_rounded,
      const Color(0xFFFBF1DD),
      const Color(0xFFD4A537),
    ),
    _Notice(
      'Exam Schedule Released',
      'Mid-term examination schedule for Classes 6-10 has been published.',
      'Academic Department · 5 days ago',
      Icons.notifications_none_rounded,
      const Color(0xFFE8F1FB),
      const Color(0xFF1A4F8B),
    ),
    _Notice(
      'Fee Due Date Reminder',
      'Term 2 fee is due by 30th June 2026.',
      'Finance Office · 1 week ago',
      Icons.notifications_none_rounded,
      const Color(0xFFFCEAEC),
      const Color(0xFFD64550),
    ),
  ];

  static final _events = [
    _Event('24-29 Jul', 'Mid-term Examinations', 'All classes, Hall A & B'),
    _Event('27 Jul', 'Parent-Teacher Meeting', 'Junior section, 9 AM - 1 PM'),
    _Event('1 Aug', 'Sports Day', 'Main ground, formal dress'),
    _Event('10 Aug', 'Annual Prize Distribution', 'Auditorium, 5 PM'),
  ];

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '3 new notices',
                style: TextStyle(fontSize: 16, color: t.gray),
              ),
              ElevatedButton.icon(
                onPressed: () {
                  // TODO: open Add Notice form
                },
                icon: const Icon(Icons.add, size: 16),
                label: const Text('Post Notice'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: t.royal,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth > 800;
              final pinned = _pinnedCard(t);
              final events = _eventsCard(t);
              if (isWide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: pinned),
                    const SizedBox(width: 18),
                    Expanded(child: events),
                  ],
                );
              }
              return Column(
                children: [pinned, const SizedBox(height: 18), events],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _pinnedCard(AppTokens t) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: t.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Pinned Notices',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: t.text,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Important - visible to all',
            style: TextStyle(fontSize: 12.5, color: t.gray),
          ),
          const SizedBox(height: 8),
          for (final n in _notices)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 16),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: t.border)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: n.bg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(n.icon, size: 18, color: n.iconColor),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          n.title,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: t.text,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          n.body,
                          style: TextStyle(
                            fontSize: 13,
                            color: t.text,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          n.meta,
                          style: TextStyle(fontSize: 12, color: t.gray),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _eventsCard(AppTokens t) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: t.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Upcoming Events',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: t.text,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'School calendar highlights',
            style: TextStyle(fontSize: 12.5, color: t.gray),
          ),
          const SizedBox(height: 8),
          for (final e in _events)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 16),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: t.border)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 90,
                    child: Text(
                      e.date,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: t.royal,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          e.title,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: t.text,
                            fontSize: 13.5,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          e.subtitle,
                          style: TextStyle(color: t.gray, fontSize: 12.5),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Notice {
  final String title, body, meta;
  final IconData icon;
  final Color bg, iconColor;
  _Notice(this.title, this.body, this.meta, this.icon, this.bg, this.iconColor);
}

class _Event {
  final String date, title, subtitle;
  _Event(this.date, this.title, this.subtitle);
}
