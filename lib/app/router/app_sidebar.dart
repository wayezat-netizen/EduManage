/// The sidebar's scrolling navigation list — data-driven from [AppNav] and
/// shared by every role. There is exactly ONE expandable-section component
/// ([_ExpandableSection]) used for every collapsible group, and one
/// [_NavTile] for every leaf/child — no per-section or per-role duplication.
///
/// Collapse model: **accordion** (a single section open at a time). Chosen over
/// multi-open because the Admin menu is long — keeping one section open at a
/// time keeps the list scannable for a first-time user. The section containing
/// the active route is auto-expanded, and manual toggles are respected.
///
/// NOTE: all colors here come from the `sidebar*` tokens on [AppTokens] —
/// never from `t.text`/`t.gray` (those are for the light content area and
/// are unreadable against a dark sidebar background).
///
/// COLOR RULE (important): every inactive icon and every inactive label uses
/// the SAME token — `t.sidebarText` — so nothing looks "dimmer" than
/// anything else. The only visual distinction for the active route is the
/// pill-shaped `t.sidebarActiveBg` background + `t.sidebarActiveColor` text —
/// never a different brightness for inactive items.
library;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_tokens.dart';
import 'nav_config.dart';

class AppSidebarNav extends StatefulWidget {
  const AppSidebarNav({
    super.key,
    required this.role,
    required this.base,
    required this.location,
  });

  final AppRole role;
  final String base;

  /// Current router path (e.g. `/admin/students`) — drives active highlight and
  /// which section auto-expands.
  final String location;

  @override
  State<AppSidebarNav> createState() => _AppSidebarNavState();
}

class _AppSidebarNavState extends State<AppSidebarNav> {
  /// Label of the currently-open section, or null if all collapsed.
  String? _openSection;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _openSection = _sectionForLocation(widget.location);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant AppSidebarNav oldWidget) {
    super.didUpdateWidget(oldWidget);
    // On navigation, reveal the section that owns the new active route (covers
    // deep-links / redirects into a collapsed section). Navigating to a leaf
    // leaves the current section as-is, so a manual open choice is respected.
    if (oldWidget.location != widget.location) {
      final active = _sectionForLocation(widget.location);
      if (active != null && active != _openSection) {
        setState(() => _openSection = active);
      }
    }
  }

  /// The section label containing [location], or null if it's a top-level leaf.
  String? _sectionForLocation(String location) {
    for (final entry in AppNav.forRole(widget.role)) {
      if (entry is NavSection) {
        for (final item in entry.group.items) {
          if (location == '${widget.base}/${item.path}') {
            return entry.group.label;
          }
        }
      }
    }
    return null;
  }

  void _toggle(String label) {
    setState(() => _openSection = _openSection == label ? null : label);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    // A visible (but quiet) scroll affordance so a long nav that overflows the
    // viewport reads as scrollable instead of "cut off". Thumb tinted to the
    // sidebar's own light token so it shows on the dark chrome.
    return RawScrollbar(
      controller: _scrollController,
      thumbColor: t.sidebarTextLt.withValues(alpha: 0.45),
      radius: const Radius.circular(8),
      thickness: 5,
      thumbVisibility: false,
      child: ListView(
        controller: _scrollController,
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 2),
        children: [
          for (final entry in AppNav.forRole(widget.role))
            switch (entry) {
              NavLeaf(:final item) => _NavTile(
                base: widget.base,
                location: widget.location,
                item: item,
              ),
              NavSection(:final group) => _ExpandableSection(
                group: group,
                base: widget.base,
                location: widget.location,
                expanded: _openSection == group.label,
                onToggle: () => _toggle(group.label),
              ),
            },
        ],
      ),
    );
  }
}

/// The one reusable collapsible section: a tappable parent header (with a
/// rotating chevron) that expands/collapses its child [_NavTile]s.
class _ExpandableSection extends StatelessWidget {
  const _ExpandableSection({
    required this.group,
    required this.base,
    required this.location,
    required this.expanded,
    required this.onToggle,
  });

  final NavGroup group;
  final String base;
  final String location;
  final bool expanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final hasActiveChild = group.items.any(
      (i) => location == '$base/${i.path}',
    );
    // A collapsed section whose active child is hidden still signals "you are
    // here" by tinting its header — same pill treatment as an active leaf.
    final highlight = hasActiveChild && !expanded;
    final isOn = highlight || expanded;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
          child: Material(
            color: isOn ? t.sidebarActiveBg : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              hoverColor: t.sidebarHover,
              splashColor: t.sidebarHover,
              highlightColor: t.sidebarHover,
              onTap: onToggle,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 13,
                ),
                child: Row(
                  children: [
                    Icon(
                      group.icon,
                      size: 22,
                      // Same token as the label below — icon and text always
                      // match in brightness.
                      color: isOn ? t.sidebarActiveColor : t.sidebarText,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        group.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          color: isOn ? t.sidebarActiveColor : t.sidebarText,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    AnimatedRotation(
                      turns: expanded ? 0.25 : 0,
                      duration: const Duration(milliseconds: 180),
                      child: Icon(
                        Icons.chevron_right_rounded,
                        size: 20,
                        color: isOn ? t.sidebarActiveColor : t.sidebarText,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        // Smoothly reveal/hide the children.
        AnimatedSize(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          alignment: Alignment.topCenter,
          child: expanded
              ? Padding(
                  padding: const EdgeInsets.only(left: 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final item in group.items)
                        _NavTile(
                          base: base,
                          location: location,
                          item: item,
                          dense: true,
                        ),
                    ],
                  ),
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}

/// One navigable row → `context.go(path)`. Used for both top-level leaves and
/// (in [dense] form) the children of an expanded section.
class _NavTile extends StatelessWidget {
  const _NavTile({
    required this.base,
    required this.location,
    required this.item,
    this.dense = false,
  });

  final String base;
  final String location;
  final NavItem item;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final fullPath = '$base/${item.path}';
    final active = location == fullPath;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
      child: Material(
        color: active ? t.sidebarActiveBg : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          hoverColor: t.sidebarHover,
          splashColor: t.sidebarHover,
          highlightColor: t.sidebarHover,
          onTap: () {
            context.go(fullPath);
            // Close the drawer if we're in the narrow (drawer) layout.
            final scaffold = Scaffold.maybeOf(context);
            if (scaffold != null && scaffold.isDrawerOpen) {
              scaffold.closeDrawer();
            }
          },
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: 14,
              vertical: dense ? 10 : 13,
            ),
            child: Row(
              children: [
                Icon(
                  item.icon,
                  size: dense ? 19 : 22,
                  // Same token as the label — no separate "dim" icon color.
                  color: active ? t.sidebarActiveColor : t.sidebarText,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: dense ? 13.5 : 15,
                      color: active ? t.sidebarActiveColor : t.sidebarText,
                      fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                    ),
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
