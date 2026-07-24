import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/widgets.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/message.dart';
import '../../domain/entities/message_thread.dart';
import '../controllers/message_providers.dart';
import '../widgets/thread_chat_view.dart';

class TeacherMessagesPage extends ConsumerStatefulWidget {
  const TeacherMessagesPage({super.key});

  @override
  ConsumerState<TeacherMessagesPage> createState() =>
      _TeacherMessagesPageState();
}

class _TeacherMessagesPageState extends ConsumerState<TeacherMessagesPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  MessageThread? _openStudentThread;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final teacher = ref.watch(authControllerProvider).valueOrNull;
    if (teacher == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return PageScaffold(
      title: 'Messages',
      subtitle: 'Chat with students and the front office.',
      child: SizedBox(
        height: 620,
        child: Column(
          children: [
            TabBar(
              controller: _tabController,
              isScrollable: true,
              tabs: const [Tab(text: 'Students'), Tab(text: 'Admin')],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildStudentsTab(teacher.id, teacher.fullName),
                  _AdminChatTab(teacherId: teacher.id, teacherName: teacher.fullName),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStudentsTab(String teacherId, String teacherName) {
    if (_openStudentThread != null) {
      return ThreadChatView(
        thread: _openStudentThread!,
        selfId: teacherId,
        selfName: teacherName,
        selfRole: SenderRole.teacher,
        onBack: () => setState(() => _openStudentThread = null),
      );
    }

    final threadsAsync = ref.watch(threadsForPartyProvider(teacherId));
    return threadsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('$e')),
      data: (threads) {
        final studentThreads = threads
            .where((t) => t.otherRoleFor(teacherId) == SenderRole.student)
            .toList();
        if (studentThreads.isEmpty) {
          return const EmptyState(
            icon: Icons.forum_outlined,
            title: 'No student messages yet',
            message: 'Messages from students will appear here.',
          );
        }
        return ListView.separated(
          itemCount: studentThreads.length,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (context, i) {
            final thread = studentThreads[i];
            final unread = thread.unreadFor(teacherId);
            return AppCard(
              onTap: () => setState(() => _openStudentThread = thread),
              child: Row(
                children: [
                  Avatar.forName(thread.otherNameFor(teacherId), size: 36),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          thread.otherNameFor(teacherId),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          thread.lastMessagePreview ?? 'No messages yet',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  if (unread > 0) StatusBadge('\$unread', tone: BadgeTone.info),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _AdminChatTab extends ConsumerWidget {
  const _AdminChatTab({required this.teacherId, required this.teacherName});

  final String teacherId;
  final String teacherName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final threadAsync = ref.watch(teacherAdminThreadProvider);
    return threadAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('\$e')),
      data: (thread) => ThreadChatView(
        thread: thread,
        selfId: teacherId,
        selfName: teacherName,
        selfRole: SenderRole.teacher,
      ),
    );
  }
}
