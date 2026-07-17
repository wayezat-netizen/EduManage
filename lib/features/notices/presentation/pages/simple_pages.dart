/// Small shared leaf pages that round out the Teacher/Student menus (audit
/// §B.6/§B.7): Homework (a lightweight assignment list — the reference site has
/// no standalone assignments feature, so this is a clean-slate minimal list) and
/// Contact Teacher (one-way — the audit confirms there is NO two-way messaging).
library;

import 'package:flutter/material.dart';

import '../../../../core/widgets/widgets.dart';

class HomeworkPage extends StatelessWidget {
  const HomeworkPage({super.key});

  static const _items = [
    ('Mathematics', 'Exercise 4.2 — Q1 to Q10', 'Due tomorrow'),
    ('English', 'Read Chapter 3 and summarise', 'Due in 2 days'),
    ('Science', 'Diagram of the water cycle', 'Due Friday'),
  ];

  @override
  Widget build(BuildContext context) {
    return PageScaffold(
      title: 'Homework',
      subtitle: 'Assigned homework by subject.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (subject, task, due) in _items)
            AppCard(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          subject,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(task),
                      ],
                    ),
                  ),
                  StatusBadge(due, tone: BadgeTone.info),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class ContactTeacherPage extends StatelessWidget {
  const ContactTeacherPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const PageScaffold(
      title: 'Contact Teacher',
      subtitle: 'Reach your class teacher during school hours.',
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Class Teacher: Ms. Ayesha Khan',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            SizedBox(height: 8),
            Text('Office hours: Mon–Fri, 1:30 PM – 2:30 PM'),
            Text('Front office: 042-111-222-333'),
            SizedBox(height: 8),
            Text(
              'Messages are shared via school notices and SMS — there is no '
              'two-way in-app chat.',
              style: TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}
