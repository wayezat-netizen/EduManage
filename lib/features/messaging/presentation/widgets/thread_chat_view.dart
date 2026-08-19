import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/message_thread.dart';
import '../../domain/entities/message.dart';
import '../controllers/message_providers.dart';

class ThreadChatView extends ConsumerStatefulWidget {
  const ThreadChatView({
    super.key,
    required this.thread,
    required this.selfId,
    required this.selfName,
    required this.selfRole,
    this.onBack,
  });

  final MessageThread thread;
  final String selfId;
  final String selfName;
  final SenderRole selfRole;
  final VoidCallback? onBack;

  @override
  ConsumerState<ThreadChatView> createState() => _ThreadChatViewState();
}

class _ThreadChatViewState extends ConsumerState<ThreadChatView> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(messageRepositoryProvider).markThreadRead(
            threadId: widget.thread.id,
            readerId: widget.selfId,
          );
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _send() async {
    final text = _controller.text;
    if (text.trim().isEmpty) return;
    _controller.clear();
    final ok = await ref.read(messageComposerControllerProvider.notifier).send(
          threadId: widget.thread.id,
          senderId: widget.selfId,
          senderName: widget.selfName,
          senderRole: widget.selfRole,
          body: text,
        );
    if (!mounted) return;
    if (ok) {
      _scrollToBottom();
      return;
    }
    // The field was cleared optimistically — put the text back and say so,
    // rather than letting a failed send look like a delivered one.
    _controller.text = text;
    _controller.selection = TextSelection.collapsed(offset: text.length);
    final err = ref.read(messageComposerControllerProvider).error;
    AppSnackbar.error(context, 'Message not sent${err == null ? '' : ': $err'}');
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>();
    final otherName = widget.thread.otherNameFor(widget.selfId);
    final messagesAsync = ref.watch(messagesStreamProvider(widget.thread.id));

    return Column(
      children: [
        AppCard(
          child: Row(
            children: [
              if (widget.onBack != null) ...[
                IconButton(
                  onPressed: widget.onBack,
                  icon: const Icon(Icons.arrow_back_rounded),
                ),
                const SizedBox(width: 4),
              ],
              Avatar.forName(otherName, size: 36),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  otherName,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: messagesAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('$e')),
            data: (messages) {
              _scrollToBottom();
              if (messages.isEmpty) {
                return const EmptyState(
                  icon: Icons.chat_bubble_outline_rounded,
                  title: 'No messages yet',
                  message: 'Say hello to start the conversation.',
                );
              }
              return ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.symmetric(vertical: 8),
                itemCount: messages.length,
                itemBuilder: (context, i) {
                  final m = messages[i];
                  final isMine = m.senderId == widget.selfId;
                  return Align(
                    alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      padding:
                          const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      constraints: const BoxConstraints(maxWidth: 320),
                      decoration: BoxDecoration(
                        color: isMine
                            ? (t?.royal ?? Theme.of(context).colorScheme.primary)
                            : (t?.bg2 ?? Colors.grey.shade200),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            m.body,
                            style: TextStyle(
                              color: isMine ? Colors.white : (t?.text ?? Colors.black),
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${m.sentAt.hour.toString().padLeft(2, '0')}:${m.sentAt.minute.toString().padLeft(2, '0')}',
                            style: TextStyle(
                              fontSize: 10,
                              color: isMine ? Colors.white70 : (t?.gray ?? Colors.grey),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                decoration: const InputDecoration(
                  hintText: 'Type a message…',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                onSubmitted: (_) => _send(),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              onPressed: _send,
              icon: const Icon(Icons.send_rounded),
            ),
          ],
        ),
      ],
    );
  }
}
