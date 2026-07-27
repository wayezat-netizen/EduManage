/// Shared presentation helpers + the premium notice card, reused by every
/// role's Notices screen (Admin board, Teacher compose list, Student sections)
/// so a notice looks identical everywhere. Pure presentation — all data comes
/// from the [Notice] entity, so swapping the repo to Supabase changes nothing
/// here.
library;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/notice.dart';

final _dateFmt = DateFormat('d MMM yyyy');

String formatNoticeDate(DateTime d) => _dateFmt.format(d);

/// Priority → badge tone (colour) for the coloured priority chip.
BadgeTone noticePriorityTone(String priority) => switch (priority) {
  'urgent' => BadgeTone.danger,
  'high' => BadgeTone.warning,
  'low' => BadgeTone.neutral,
  _ => BadgeTone.info, // normal
};

/// A glyph per notice kind — the leading icon-chip identity cue.
IconData noticeTypeIcon(String noticeType) => switch (noticeType) {
  'homework' => Icons.menu_book_rounded,
  'assignment' => Icons.assignment_rounded,
  'exam' || 'test' => Icons.event_note_rounded,
  'reminder' => Icons.alarm_rounded,
  'announcement' => Icons.campaign_rounded,
  _ => Icons.notifications_rounded,
};

/// A short human label for the notice's target/audience, e.g. "Grade 6 · A",
/// "Teachers", "Everyone".
String noticeScopeLabel(Notice n) {
  if (n.targetStudentId != null) return 'Specific student';
  if (n.targetTeacherId != null) return 'Specific teacher';
  if (n.targetClass != null) {
    return n.targetSection != null
        ? '${n.targetClass} · ${n.targetSection}'
        : n.targetClass!;
  }
  return switch (n.audience) {
    'students' => 'Students',
    'teachers' => 'Teachers',
    _ => 'Everyone',
  };
}

/// The premium notice card. [onToggleSaved] shows the bookmark button when set
/// (omit it for view-only roles). [onTap] fires when the card is opened (used to
/// mark it read). [unread] draws the unread dot.
class NoticeCard extends StatelessWidget {
  const NoticeCard({
    super.key,
    required this.notice,
    this.onToggleSaved,
    this.onTap,
    this.unread = false,
  });

  final Notice notice;
  final VoidCallback? onToggleSaved;
  final VoidCallback? onTap;
  final bool unread;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final tone = noticePriorityTone(notice.priority);
    final accent = switch (tone) {
      BadgeTone.danger => t.red,
      BadgeTone.warning => t.amber,
      BadgeTone.success => t.green,
      BadgeTone.info => t.royal,
      BadgeTone.neutral => t.gray,
    };

    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  noticeTypeIcon(notice.noticeType),
                  color: accent,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (unread)
                          Container(
                            width: 8,
                            height: 8,
                            margin: const EdgeInsets.only(right: 8),
                            decoration: BoxDecoration(
                              color: t.royal,
                              shape: BoxShape.circle,
                            ),
                          ),
                        if (notice.pinned)
                          Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: Icon(
                              Icons.push_pin_rounded,
                              size: 14,
                              color: t.grayLt,
                            ),
                          ),
                        Expanded(
                          child: Text(
                            notice.title,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14.5,
                              color: t.text,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      notice.body,
                      style: TextStyle(fontSize: 13, color: t.text, height: 1.45),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              StatusBadge(_priorityLabel(notice.priority), tone: tone),
              if (onToggleSaved != null)
                IconButton(
                  tooltip: notice.saved ? 'Unsave' : 'Save',
                  visualDensity: VisualDensity.compact,
                  icon: Icon(
                    notice.saved
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                    size: 20,
                    color: notice.saved ? t.royal : t.grayLt,
                  ),
                  onPressed: onToggleSaved,
                ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _MetaChip(
                icon: Icons.groups_outlined,
                label: noticeScopeLabel(notice),
              ),
              if (notice.category != null)
                _MetaChip(icon: Icons.sell_outlined, label: notice.category!),
              if (notice.subject != null)
                _MetaChip(icon: Icons.book_outlined, label: notice.subject!),
              _MetaChip(
                icon: Icons.person_outline_rounded,
                label: notice.createdBy ?? 'Admin Office',
              ),
              _MetaChip(
                icon: Icons.schedule_rounded,
                label: formatNoticeDate(notice.publishedAt),
              ),
              if (notice.dueDate != null)
                _MetaChip(
                  icon: Icons.event_available_outlined,
                  label: 'Due ${formatNoticeDate(notice.dueDate!)}',
                  tint: notice.isDueToday ? t.amber : null,
                ),
              if (notice.isExpired)
                _MetaChip(
                  icon: Icons.history_toggle_off_rounded,
                  label: 'Expired',
                  tint: t.gray,
                )
              else if (notice.expiresAt != null)
                _MetaChip(
                  icon: Icons.hourglass_bottom_rounded,
                  label: 'Until ${formatNoticeDate(notice.expiresAt!)}',
                ),
              if (notice.attachmentName != null)
                _MetaChip(
                  icon: Icons.attach_file_rounded,
                  label: notice.attachmentName!,
                  tint: t.royal,
                ),
            ],
          ),
        ],
      ),
    );
  }

  static String _priorityLabel(String p) => switch (p) {
    'urgent' => 'Urgent',
    'high' => 'High',
    'low' => 'Low',
    _ => 'Normal',
  };
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({required this.icon, required this.label, this.tint});

  final IconData icon;
  final String label;
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final c = tint ?? t.gray;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: t.bg2,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: t.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: c),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              color: c,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
