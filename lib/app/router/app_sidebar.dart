/// The sidebar's scrolling navigation list — data-driven from [AppNav] and
/// shared by every role. There is exactly ONE expandable-section component
/// ([_ExpandableSection]) used for every collapsible group, and one
/// [_NavTile] for every leaf/child — no per-section or per-role duplication.
///
/// Collapse model: **accordion** (a single section open at a time). Chosen over
/// multi-open because the Admin menu is long — keeping one section open at a
/// time keeps the list scannable for a first-time user. The section containing
/// the active route is auto-expanded, and manual toggles are respected.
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

  @override
  void initState() {
    super.initState();
    _openSection = _sectionForLocation(widget.location);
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
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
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
    final hasActiveChild =
        group.items.any((i) => location == '$base/${i.path}');
    // A collapsed section whose active child is hidden still signals "you are
    // here" by tinting its header.
    final highlight = hasActiveChild && !expanded;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
          child: Material(
            color: highlight ? t.sidebarActiveBg : Colors.transparent,
            borderRadius: BorderRadius.circular(t.radiusSm),
            child: InkWell(
              borderRadius: BorderRadius.circular(t.radiusSm),
              onTap: onToggle,
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: Row(
                  children: [
                    Icon(
                      group.icon,
                      size: 20,
                      color: (highlight || expanded)
                          ? t.sidebarActiveColor
                          : t.sidebarTextLt,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        group.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: (highlight || expanded)
                              ? t.sidebarActiveColor
                              : t.sidebarText,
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
                        color: t.sidebarTextLt,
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
                  padding: const EdgeInsets.only(left: 16),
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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      child: Material(
        color: active ? t.sidebarActiveBg : Colors.transparent,
        borderRadius: BorderRadius.circular(t.radiusSm),
        child: InkWell(
          borderRadius: BorderRadius.circular(t.radiusSm),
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
              horizontal: 12,
              vertical: dense ? 8 : 10,
            ),
            child: Row(
              children: [
                Icon(
                  item.icon,
                  size: dense ? 18 : 20,
                  color: active ? t.sidebarActiveColor : t.sidebarTextLt,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: dense ? 13 : null,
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
