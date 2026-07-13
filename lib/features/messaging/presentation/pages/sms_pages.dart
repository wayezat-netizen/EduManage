/// SMS broadcast pages (audit §B.6): Send SMS to Student/Teacher/Staff and the
/// View SMS sent-log. One-way only — there is no inbox/reply (audit: no two-way
/// messaging anywhere).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/sms_message.dart';
import '../controllers/sms_providers.dart';

class SendSmsPage extends ConsumerStatefulWidget {
  const SendSmsPage({super.key, required this.recipientGroup});

  final String recipientGroup;

  @override
  ConsumerState<SendSmsPage> createState() => _SendSmsPageState();
}

class _SendSmsPageState extends ConsumerState<SendSmsPage> {
  final _message = TextEditingController();
  final _count = TextEditingController(text: '1');
  String? _category;

  @override
  void dispose() {
    _message.dispose();
    _count.dispose();
    super.dispose();
  }

  bool get _isStudent => widget.recipientGroup == SmsRecipient.student;

  Future<void> _send() async {
    if (_message.text.trim().isEmpty) return;
    final messenger = ScaffoldMessenger.of(context);
    await ref.read(smsControllerProvider.notifier).send(
          recipientGroup: widget.recipientGroup,
          category: _isStudent ? _category : null,
          message: _message.text.trim(),
          recipientCount: int.tryParse(_count.text.trim()) ?? 1,
        );
    if (!mounted) return;
    _message.clear();
    setState(() => _category = null);
    messenger.showSnackBar(
      SnackBar(content: Text('SMS sent to ${widget.recipientGroup}s.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PageScaffold(
      title: 'Send SMS to ${widget.recipientGroup}',
      subtitle: 'One-way broadcast message.',
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_isStudent) ...[
              DropdownButtonFormField<String>(
                initialValue: _category,
                isExpanded: true,
                decoration: const InputDecoration(
                    labelText: 'Message Category (optional)'),
                items: [
                  for (final c in SmsCategory.values)
                    DropdownMenuItem(value: c, child: Text(c)),
                ],
                onChanged: (v) => setState(() => _category = v),
              ),
              const SizedBox(height: 10),
            ],
            TextField(
              controller: _count,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Recipient count'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _message,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Message',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                onPressed: _send,
                icon: const Icon(Icons.send_rounded),
                label: const Text('Send SMS'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ViewSmsPage extends ConsumerWidget {
  const ViewSmsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sent = ref.watch(smsControllerProvider);
    return PageScaffold(
      title: 'View SMS',
      subtitle: 'Sent-message log.',
      child: AsyncView<List<SmsMessage>>(
        value: sent,
        refresh: smsControllerProvider,
        emptyIcon: Icons.sms_rounded,
        emptyTitle: 'No SMS sent yet',
        builder: (list) => AppDataTable<SmsMessage>(
          rows: list,
          columns: [
            AppColumn(label: 'To', cell: (m) => Text(m.recipientGroup)),
            AppColumn(label: 'Category', cell: (m) => Text(m.category ?? '—')),
            AppColumn(label: 'Message', cell: (m) => Text(m.message)),
            AppColumn(
              label: 'Recipients',
              numeric: true,
              cell: (m) => Text('${m.recipientCount}'),
            ),
            AppColumn(
              label: 'Sent',
              cell: (m) =>
                  Text('${m.sentAt.day}/${m.sentAt.month}/${m.sentAt.year}'),
            ),
          ],
        ),
      ),
    );
  }
}
