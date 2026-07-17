/// Admin Notice Board pages (audit §7): Notice (all), Saved Notice (bookmarked),
/// Add Notice (compose), Student Notice (class-targeted). All share the one
/// [noticesControllerProvider] — the shared notices module, driven role-aware.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/widgets.dart';
import '../../../students/presentation/controllers/student_providers.dart';
import '../../domain/entities/notice.dart';
import '../controllers/notice_providers.dart';

String _d(DateTime d) => '${d.day}/${d.month}/${d.year}';

class _NoticeList extends ConsumerWidget {
  const _NoticeList() : savedOnly = false, audience = null;
  const _NoticeList.saved() : savedOnly = true, audience = null;
  const _NoticeList.students() : savedOnly = false, audience = 'students';

  final bool savedOnly;
  final String? audience;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notices = ref.watch(noticesControllerProvider);
    return AsyncView<List<Notice>>(
      value: notices,
      refresh: noticesControllerProvider,
      emptyIcon: Icons.campaign_rounded,
      emptyTitle: 'No notices',
      builder: (all) {
        final rows = all.where((n) {
          if (savedOnly && !n.saved) return false;
          if (audience == 'students' &&
              n.audience != 'students' &&
              n.targetClass == null) {
            return false;
          }
          return true;
        }).toList();
        if (rows.isEmpty) {
          return const EmptyState(
            icon: Icons.inbox_rounded,
            title: 'Nothing here yet',
          );
        }
        return Column(children: [for (final n in rows) _NoticeCard(notice: n)]);
      },
    );
  }
}

class _NoticeCard extends ConsumerWidget {
  const _NoticeCard({required this.notice});

  final Notice notice;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AppCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (notice.pinned)
                      const Padding(
                        padding: EdgeInsets.only(right: 6),
                        child: Icon(Icons.push_pin_rounded, size: 15),
                      ),
                    Expanded(
                      child: Text(
                        notice.title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    StatusBadge(
                      notice.targetClass ?? notice.audience,
                      tone: BadgeTone.info,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(notice.body),
                const SizedBox(height: 6),
                Text(
                  'Published ${_d(notice.publishedAt)}'
                  '${notice.scheduledFor != null ? ' · scheduled ${_d(notice.scheduledFor!)}' : ''}',
                  style: const TextStyle(fontSize: 12),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: notice.saved ? 'Unsave' : 'Save',
            icon: Icon(
              notice.saved
                  ? Icons.bookmark_rounded
                  : Icons.bookmark_border_rounded,
              size: 20,
            ),
            onPressed: () => ref
                .read(noticesControllerProvider.notifier)
                .toggleSaved(notice.id),
          ),
        ],
      ),
    );
  }
}

class NoticePage extends StatelessWidget {
  const NoticePage({super.key});

  @override
  Widget build(BuildContext context) => const PageScaffold(
    title: 'Notice',
    subtitle: 'All posted notices (pinned first).',
    child: _NoticeList(),
  );
}

class SavedNoticePage extends StatelessWidget {
  const SavedNoticePage({super.key});

  @override
  Widget build(BuildContext context) => const PageScaffold(
    title: 'Saved Notice',
    subtitle: 'Notices you have bookmarked.',
    child: _NoticeList.saved(),
  );
}

class StudentNoticePage extends StatelessWidget {
  const StudentNoticePage({super.key});

  @override
  Widget build(BuildContext context) => const PageScaffold(
    title: 'Student Notice',
    subtitle: 'Notices targeted to students / specific classes.',
    child: _NoticeList.students(),
  );
}

/// Add Notice — compose form (audit §7: Subject, "Notice for", Description,
/// Schedule; class targeting makes it a Student Notice).
class AddNoticePage extends ConsumerStatefulWidget {
  const AddNoticePage({super.key});

  @override
  ConsumerState<AddNoticePage> createState() => _AddNoticePageState();
}

class _AddNoticePageState extends ConsumerState<AddNoticePage> {
  final _title = TextEditingController();
  final _body = TextEditingController();
  String _audience = 'all';
  String? _targetClass;
  DateTime? _schedule;

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _post() async {
    if (_title.text.trim().isEmpty || _body.text.trim().isEmpty) return;
    await ref
        .read(noticesControllerProvider.notifier)
        .addNotice(
          title: _title.text.trim(),
          body: _body.text.trim(),
          audience: _targetClass != null ? 'students' : _audience,
          scheduledFor: _schedule,
          targetClass: _targetClass,
        );
    if (!mounted) return;
    _title.clear();
    _body.clear();
    setState(() {
      _targetClass = null;
      _schedule = null;
    });
    AppSnackbar.success(context, 'Notice posted.');
  }

  @override
  Widget build(BuildContext context) {
    final classes = ref.watch(classesListProvider);
    return PageScaffold(
      title: 'Add Notice',
      subtitle: 'Compose a notice for the whole audience or a specific class.',
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _title,
              decoration: const InputDecoration(labelText: 'Subject'),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: _audience,
              decoration: const InputDecoration(labelText: 'Notice for'),
              items: const [
                DropdownMenuItem(value: 'all', child: Text('Everyone')),
                DropdownMenuItem(value: 'students', child: Text('Students')),
                DropdownMenuItem(value: 'teachers', child: Text('Teachers')),
              ],
              onChanged: (v) => setState(() => _audience = v ?? 'all'),
            ),
            const SizedBox(height: 10),
            classes.maybeWhen(
              data: (list) => DropdownButtonFormField<String?>(
                initialValue: _targetClass,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Target class (optional → Student Notice)',
                ),
                items: [
                  const DropdownMenuItem(
                    value: null,
                    child: Text('No specific class'),
                  ),
                  for (final c in list)
                    DropdownMenuItem(
                      value: c['name'] as String,
                      child: Text(c['name'] as String),
                    ),
                ],
                onChanged: (v) => setState(() => _targetClass = v),
              ),
              orElse: () => const SizedBox.shrink(),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _body,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Description',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    _schedule == null
                        ? 'Schedule: publish now'
                        : 'Scheduled: ${_d(_schedule!)}',
                  ),
                ),
                TextButton(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: DateTime.now(),
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (picked != null) setState(() => _schedule = picked);
                  },
                  child: const Text('Schedule'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: AppButton(
                label: 'Post Notice',
                icon: Icons.campaign_rounded,
                onPressed: _post,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
