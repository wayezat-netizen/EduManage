/// Small shared leaf pages that round out the Teacher/Student menus (audit
/// §B.6/§B.7): Homework (a lightweight assignment list — the reference site has
/// no standalone assignments feature, so this is a clean-slate minimal list) and
/// Contact Teacher (Phase 4: real two-way in-app messaging, replacing the
/// former static office-hours placeholder).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../messaging/domain/entities/message.dart';
import '../../../messaging/presentation/controllers/message_providers.dart';
import '../../../messaging/presentation/widgets/thread_chat_view.dart';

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

class ContactTeacherPage extends ConsumerWidget {
  const ContactTeacherPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final student = ref.watch(authControllerProvider).valueOrNull;
    if (student == null) {
      return const Center(child: CircularProgressIndicator());
    }

    final contactAsync = ref.watch(studentClassTeacherProvider);
    // No class teacher on file is a gap in the school's records, not an error
    // the student can act on — say so plainly instead of surfacing a
    // "Bad state:" exception where the conversation should be.
    if (contactAsync.valueOrNull == null && !contactAsync.isLoading) {
      return const PageScaffold(
        title: 'Contact Teacher',
        subtitle: 'Message your class teacher directly.',
        child: EmptyState(
          icon: Icons.person_search_outlined,
          title: 'No class teacher assigned yet',
          message: 'Your class has no class teacher on record. Please ask the '
              'school office to assign one, then come back here.',
        ),
      );
    }

    final threadAsync = ref.watch(studentTeacherThreadProvider);

    return PageScaffold(
      title: 'Contact Teacher',
      subtitle: 'Message your class teacher directly.',
      child: threadAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => EmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Could not open conversation',
          message: e.toString(),
        ),
        data: (thread) => SizedBox(
          height: 560,
          child: ThreadChatView(
            thread: thread,
            selfId: student.id,
            selfName: student.fullName,
            selfRole: SenderRole.student,
          ),
        ),
      ),
    );
  }
}