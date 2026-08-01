/// Topbar notification bell: badge with unread count, dropdown list of
/// notifications, and an "Add notification" action that opens a small form.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_tokens.dart';
import '../controllers/notifications_controller.dart';

class NotificationBell extends ConsumerWidget {
  const NotificationBell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final notifications = ref.watch(notificationsProvider);

    return PopupMenuButton<String>(
      tooltip: '',
      offset: const Offset(0, 48),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      itemBuilder: (context) => [
        PopupMenuItem(
          enabled: false,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Notifications',
                style: TextStyle(
                  color: t.text,
                  fontWeight: FontWeight.w700,
                  fontSize: 13.5,
                ),
              ),
              TextButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  _openAddNotification(context, ref);
                },
                child: const Text('+ New', style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
        ),
        const PopupMenuDivider(),
        if (notifications.isEmpty)
          const PopupMenuItem(
            enabled: false,
            child: Text(
              'No notifications yet',
              style: TextStyle(fontSize: 12.5),
            ),
          ),
        for (final n in notifications)
          PopupMenuItem(
            enabled: false,
            child: SizedBox(
              width: 260,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: n.color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(n.icon, size: 15, color: n.color),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          n.title,
                          style: TextStyle(
                            color: t.text,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          n.message,
                          style: TextStyle(color: t.gray, fontSize: 11),
                        ),
                        Text(
                          n.timeLabel,
                          style: const TextStyle(
                            color: Colors.grey,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
      child: Badge(
        isLabelVisible: notifications.isNotEmpty,
        label: Text('${notifications.length}'),
        backgroundColor: t.red,
        child: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: t.royal.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(Icons.notifications_rounded, size: 18, color: t.royal),
        ),
      ),
    );
  }

  void _openAddNotification(BuildContext context, WidgetRef ref) {
    final titleCtrl = TextEditingController();
    final messageCtrl = TextEditingController();
    // Both controllers are dialog-scoped; without this they leaked on every
    // open. `showDialog`'s future completes once the route is fully gone, so
    // disposing there is safe.
    final formKey = GlobalKey<FormState>();
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('New notification'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Validated rather than silently ignored: tapping Add with an
              // empty title used to do nothing at all — no error, no close —
              // leaving the user with a dialog that looked broken.
              TextFormField(
                controller: titleCtrl,
                autofocus: true,
                decoration: const InputDecoration(labelText: 'Title'),
                validator: (v) => (v ?? '').trim().isEmpty
                    ? 'Enter a title for this notification.'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: messageCtrl,
                decoration: const InputDecoration(labelText: 'Message'),
                maxLines: 2,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (!(formKey.currentState?.validate() ?? false)) return;
              ref
                  .read(notificationsProvider.notifier)
                  .add(
                    title: titleCtrl.text.trim(),
                    message: messageCtrl.text.trim(),
                  );
              Navigator.of(dialogContext).pop();
            },
            child: const Text('Add'),
          ),
        ],
      ),
    ).whenComplete(() {
      titleCtrl.dispose();
      messageCtrl.dispose();
    });
  }
}
