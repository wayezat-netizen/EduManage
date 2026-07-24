import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/widgets.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/message.dart';
import '../../domain/entities/message_thread.dart';
import '../controllers/message_providers.dart';
import '../widgets/thread_chat_view.dart';

class AdminMessagesPage extends ConsumerStatefulWidget {
  const AdminMessagesPage({super.key});

  @override
  ConsumerState<AdminMessagesPage> createState() => _AdminMessagesPageState();
}

class _AdminMessagesPageState extends ConsumerState<AdminMessagesPage> {
  MessageThread? _openThread;

  @override
  Widget build(BuildContext context) {
    final admin = ref.watch(authControllerProvider).valueOrNull;
    if (admin == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_openThread != null) {
      return PageScaffold(
        title: 'Messages',
        subtitle: 'Conversation with \${_openThread!.otherNameFor(admin.id)}',
        child: SizedBox(
          height: 560,
          child: ThreadChatView(
            thread: _openThread!,
            selfId: admin.id,
            selfName: admin.fullName,
            selfRole: SenderRole.admin,
            onBack: () => setState(() => _openThread = null),
          ),
        ),
      );
    }

    final threadsAsync = ref.watch(threadsForPartyProvider(admin.id));
    return PageScaffold(
      title: 'Messages',
      subtitle: 'Conversations with teachers.',
      child: threadsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('\$e')),
        data: (threads) {
          if (threads.isEmpty) {
            return const EmptyState(
              icon: Icons.forum_outlined,
              title: 'No messages yet',
              message: 'Messages from teachers will appear here.',
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final thread in threads) ...[
                AppCard(
                  onTap: () => setState(() => _openThread = thread),
                  child: Row(
                    children: [
                      Avatar.forName(thread.otherNameFor(admin.id), size: 36),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              thread.otherNameFor(admin.id),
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
                      if (thread.unreadFor(admin.id) > 0)
                        StatusBadge(
                          '\${thread.unreadFor(admin.id)}',
                          tone: BadgeTone.info,
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ],
          );
        },
      ),
    );
  }
}
