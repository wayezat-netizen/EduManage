import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../domain/entities/section.dart';
import '../controllers/section_providers.dart';
import '../controllers/class_providers.dart';
import 'package:intl/intl.dart';

class SectionsPage extends ConsumerWidget {
  const SectionsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final sectionsAsync = ref.watch(sectionsProvider);
    final classes = ref.watch(classesProvider).valueOrNull ?? const [];

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Sections',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: t.text,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Manage sections, review classes and student counts',
                  style: TextStyle(color: t.gray),
                ),
              ],
            ),
            FilledButton.icon(
              onPressed: () => context.push('/admin/sections/add'),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add Section'),
            ),
          ],
        ),
        const SizedBox(height: 20),
        sectionsAsync.when(
          loading: () => const SizedBox(
            height: 246,
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (error, _) => SizedBox(
            height: 246,
            child: Center(
              child: Text(
                'Failed to load sections: $error',
                style: TextStyle(color: t.red),
              ),
            ),
          ),
          data: (sections) => _SummaryCards(sections: sections, t: t),
        ),
        const SizedBox(height: 24),
        sectionsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Center(
            child: Text(
              'Failed to load sections: $error',
              style: TextStyle(color: t.red),
            ),
          ),
          data: (sections) {
            if (sections.isEmpty)
              return Center(
                child: Text(
                  'No sections yet. Tap "Add Section" to create one.',
                  style: TextStyle(color: t.gray),
                ),
              );

            // No nested ListView: section rows remain on the main page.
            return Column(
              children: [
                for (final section in sections) ...[
                  _SectionCard(
                    section: section,
                    classCount: classes.where((c) => c.sectionId == section.id).length,
                    onToggleLock: () async {
                      await ref.read(sectionRepositoryProvider).updateSection(
                        id: section.id, name: section.name,
                        description: section.description ?? '',
                        status: section.isLocked ? 'active' : 'locked',
                        vicePrincipalId: section.vicePrincipalId,
                        vicePrincipalName: section.vicePrincipalName,
                        groupType: section.groupType,
                        createdAt: section.createdAt,
                      );
                      ref.invalidate(sectionsProvider);
                    },
                  ),
                  if (section != sections.last) const SizedBox(height: 12),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}

class _SummaryCards extends StatelessWidget {
  const _SummaryCards({required this.sections, required this.t});
  final List<Section> sections;
  final AppTokens t;

  @override
  Widget build(BuildContext context) {
    final active = sections.where((section) => !section.isLocked).length;
    final locked = sections.where((section) => section.isLocked).length;
    return Row(
      children: [
        Expanded(
          child: _StatCard(
            icon: Icons.layers_outlined,
            value: sections.length,
            label: 'Total Sections',
            detail: 'All registered sections',
            color: t.royal,
            background: t.blueLt,
            t: t,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _StatCard(
            icon: Icons.check_circle_outline,
            value: active,
            label: 'Active',
            detail: 'Sections currently open',
            color: t.green,
            background: t.greenLt,
            t: t,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _StatCard(
            icon: Icons.lock_outline,
            value: locked,
            label: 'Locked',
            detail: 'Sections currently locked',
            color: t.red,
            background: t.redLt,
            t: t,
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatefulWidget {
  const _StatCard({
    required this.icon,
    required this.value,
    required this.label,
    required this.detail,
    required this.color,
    required this.background,
    required this.t,
  });
  final IconData icon;
  final int value;
  final String label;
  final String detail;
  final Color color;
  final Color background;
  final AppTokens t;

  @override
  State<_StatCard> createState() => _StatCardState();
}

class _StatCardState extends State<_StatCard> {
  bool _hovered = false;

  Color _darken(Color color, [double amount = .22]) {
    final hsl = HSLColor.fromColor(color);
    return hsl
        .withLightness((hsl.lightness - amount).clamp(0.0, 1.0))
        .toColor();
  }

  @override
  Widget build(BuildContext context) {
    final card = widget;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedScale(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        scale: _hovered ? 1.012 : 1,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          transform: Matrix4.translationValues(0, _hovered ? -3 : 0, 0),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: card.t.surface,
            borderRadius: BorderRadius.circular(card.t.radiusLg),
            border: Border.all(
              color: _hovered ? card.color.withOpacity(.35) : card.t.border,
            ),
            boxShadow: _hovered
                ? [
                    BoxShadow(
                      color: card.color.withOpacity(.22),
                      blurRadius: 22,
                      spreadRadius: 2,
                      offset: const Offset(0, 8),
                    ),
                  ]
                : card.t.shadow,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(card.t.radiusLg - 1),
            child: Column(
              children: [
                // The accent is inside the card, so it is never clipped.
                Container(
                  height: 4,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [
                        _darken(card.color),
                        card.color.withOpacity(.55),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: card.background,
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: Icon(card.icon, color: card.color, size: 22),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '${card.value}',
                        style: TextStyle(
                          fontSize: 32,
                          height: 1,
                          fontWeight: FontWeight.w700,
                          color: card.t.text,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        card.label,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: card.t.text,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        card.detail,
                        style: TextStyle(fontSize: 12, color: card.t.gray),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionCard extends StatefulWidget {
  const _SectionCard({required this.section, required this.classCount, required this.onToggleLock});
  final Section section;
  final int classCount;
  final Future<void> Function() onToggleLock;

  @override
  State<_SectionCard> createState() => _SectionCardState();
}

class _SectionCardState extends State<_SectionCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final section = widget.section;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: t.surface,
          borderRadius: BorderRadius.circular(t.radius),
          border: Border.all(
            color: _hovered ? t.royal.withOpacity(.65) : t.border,
            width: _hovered ? 1.5 : 1,
          ),
          boxShadow: _hovered
              ? [
                  BoxShadow(
                    color: t.royal.withOpacity(.16),
                    blurRadius: 18,
                    spreadRadius: 1,
                    offset: const Offset(0, 6),
                  ),
                ]
              : t.shadow,
        ),
        child: Row(
          children: [
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    section.name,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: t.text,
                    ),
                  ),
                  if ((section.description ?? '').isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      section.description!,
                      style: TextStyle(fontSize: 12, color: t.gray),
                    ),
                  ],
                  const SizedBox(height: 6),
                  Text('Group: ${section.groupType ?? '-'}  •  Vice Principal: ${section.vicePrincipalName ?? '-'}', style: TextStyle(fontSize: 12, color: t.gray)),
                  const SizedBox(height: 3),
                  Text('Added: ${DateFormat('dd MMM yyyy, h:mm a').format(section.createdAt)}', style: TextStyle(fontSize: 12, color: t.gray)),
                ],
              ),
            ),
            Expanded(
              child: _MiniStat(
                label: 'Students',
                value: '${section.students}',
                t: t,
              ),
            ),
            Expanded(
              child: _MiniStat(
                label: 'Classes',
                value: '${widget.classCount}',
                t: t,
              ),
            ),
            Expanded(child: _StatusPill(status: section.status)),
            Align(
              alignment: Alignment.centerRight,
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                IconButton(
                  tooltip: section.isLocked ? 'Unlock section' : 'Lock section',
                  onPressed: widget.onToggleLock,
                  icon: Icon(section.isLocked ? Icons.lock_open_outlined : Icons.lock_outline),
                ),
                FilledButton.icon(
                  onPressed: () => context.push(
                    '/admin/sections/edit/${section.id}',
                    extra: section,
                  ),
                  icon: const Icon(Icons.edit_outlined, size: 16),
                  label: const Text('Edit'),
                ),
              ]),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.label, required this.value, required this.t});
  final String label;
  final String value;
  final AppTokens t;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(
        value,
        style: TextStyle(fontWeight: FontWeight.w600, color: t.text),
      ),
      Text(label, style: TextStyle(fontSize: 11, color: t.gray)),
    ],
  );
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.status});
  final String status;
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final active = status == 'active';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: active ? t.greenLt : t.redLt,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        active ? 'Active' : 'Locked',
        style: TextStyle(
          color: active ? t.green : t.red,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
