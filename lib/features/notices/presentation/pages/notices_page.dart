/// Student Notice module (spec §1). Read-only: students can view but never
/// create / edit / delete. Notices come from the shared [noticesControllerProvider]
/// (the same source Admin/Teacher post into), scoped to what this student may
/// see, and grouped into sections. Tapping a card marks it read.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/notice.dart';
import '../controllers/notice_providers.dart';
import '../widgets/notice_ui.dart';

/// The student Notices sections (spec §1 "Separate sections").
enum _Section {
  all('All'),
  school('School Notices'),
  homework('Homework'),
  assignments('Assignments'),
  exams('Upcoming Exams'),
  dueToday('Due Today'),
  expired('Expired'),
  unread('Unread'),
  read('Read');

  const _Section(this.label);
  final String label;
}

class NoticeBoardPage extends ConsumerStatefulWidget {
  const NoticeBoardPage({super.key});

  @override
  ConsumerState<NoticeBoardPage> createState() => _NoticeBoardPageState();
}

class _NoticeBoardPageState extends ConsumerState<NoticeBoardPage> {
  _Section _section = _Section.all;

  /// Which notices this student is allowed to see. Class/section scoping is
  /// broadened here (the student→class roster link is wired separately); the
  /// hard rules — never teacher-only, never another teacher's/student's notice —
  /// are enforced.
  bool _visibleToStudent(Notice n, String studentId) {
    if (n.audience == 'teachers') return false;
    if (n.targetTeacherId != null) return false;
    if (n.targetStudentId != null && n.targetStudentId != studentId) {
      return false;
    }
    return true;
  }

  bool _inSection(Notice n, String studentId) => switch (_section) {
    _Section.all => !n.isExpired,
    _Section.school =>
      (n.noticeType == 'notice' || n.noticeType == 'announcement') &&
          !n.isExpired,
    _Section.homework => n.noticeType == 'homework' && !n.isExpired,
    _Section.assignments => n.noticeType == 'assignment' && !n.isExpired,
    _Section.exams =>
      (n.noticeType == 'exam' || n.noticeType == 'test') && !n.isExpired,
    _Section.dueToday => n.isDueToday,
    _Section.expired => n.isExpired,
    _Section.unread => !n.isReadBy(studentId) && !n.isExpired,
    _Section.read => n.isReadBy(studentId),
  };

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).valueOrNull;
    final notices = ref.watch(noticesControllerProvider);
    final studentId = user?.id ?? '';

    return PageScaffold(
      title: 'Notices',
      subtitle: 'School announcements, homework and reminders for you.',
      child: AsyncView<List<Notice>>(
        value: notices,
        refresh: noticesControllerProvider,
        emptyIcon: Icons.campaign_rounded,
        emptyTitle: 'No notices yet',
        emptyMessage: 'Notices from your school and teachers will appear here.',
        builder: (all) {
          final visible = all
              .where((n) => _visibleToStudent(n, studentId))
              .toList();
          final unreadCount = visible
              .where((n) => !n.isReadBy(studentId) && !n.isExpired)
              .length;
          final rows = visible
              .where((n) => _inSection(n, studentId))
              .toList();

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SectionChips(
                selected: _section,
                unreadCount: unreadCount,
                onSelect: (s) => setState(() => _section = s),
              ),
              const SizedBox(height: 18),
              if (rows.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: EmptyState(
                    icon: Icons.inbox_rounded,
                    title: 'Nothing in this section',
                    message: 'Check another section or come back later.',
                  ),
                )
              else
                for (final n in rows) ...[
                  NoticeCard(
                    notice: n,
                    unread: !n.isReadBy(studentId),
                    onTap: studentId.isEmpty
                        ? null
                        : () => ref
                              .read(noticesControllerProvider.notifier)
                              .markRead(n.id, studentId),
                  ),
                  const SizedBox(height: 12),
                ],
            ],
          );
        },
      ),
    );
  }
}

/// The horizontally-wrapping section selector.
class _SectionChips extends StatelessWidget {
  const _SectionChips({
    required this.selected,
    required this.unreadCount,
    required this.onSelect,
  });

  final _Section selected;
  final int unreadCount;
  final ValueChanged<_Section> onSelect;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final s in _Section.values)
          ChoiceChip(
            label: Text(
              s == _Section.unread && unreadCount > 0
                  ? '${s.label} ($unreadCount)'
                  : s.label,
            ),
            selected: selected == s,
            onSelected: (_) => onSelect(s),
            showCheckmark: false,
            labelStyle: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: selected == s ? Colors.white : t.gray,
            ),
            backgroundColor: t.surface,
            selectedColor: t.royal,
            side: BorderSide(color: selected == s ? t.royal : t.border),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(999),
            ),
          ),
      ],
    );
  }
}
