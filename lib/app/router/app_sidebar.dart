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
import 'nav_bar_styles.dart';

// Note: The rest of the AppSidebarNav class is unchanged.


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
              NavHeading(:final label) => _NavHeadingLabel(label: label),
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

/// The shared nav-row surface: a rounded pill that fills with the brand blue
/// gradient (plus a soft glow) when it owns the active route, and is otherwise
/// transparent so only the hover tint shows. Both the section headers and the
/// leaf tiles use this — the active look is defined exactly once.
class _NavHeadingLabel extends StatelessWidget {
  const _NavHeadingLabel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 18, 24, 7),
      child: Text(
        label.toUpperCase(),
        style: const TextStyle(
          color: NavBarStyles.sidebarTextMutedColor,
          fontSize: 9.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.1,
        ),
      ),
    );
  }
}

class _ExpandableSection extends StatefulWidget {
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
  State<_ExpandableSection> createState() => _ExpandableSectionState();
}

class _ExpandableSectionState extends State<_ExpandableSection> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final hasActiveChild = widget.group.items.any(
      (i) => widget.location == '${widget.base}/${i.path}',
    );
    final highlight = hasActiveChild && !widget.expanded;
    final isOn = highlight || widget.expanded;

    const Color activeColor = Color(0xFF3B82F6); // Royal blue active text/icon (from first/last sidebar mockup)
    const Color inactiveColor = NavBarStyles.sidebarTextColor;
    const Color activeBg = Color(0xFF132452); // Dark slate blue active bg (Mockup 1 Leftmost/4th)
    const Color activeBorder = Color(0xFF1E356A);
    const Color hoverBg = Color(0xFF1E293B); // Hover bg (Mockup 4)

    final Color currentColor = isOn ? activeColor : (_isHovered ? activeColor : inactiveColor);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
          child: FocusableActionDetector(
            onShowHoverHighlight: (v) => setState(() => _isHovered = v),
            child: AnimatedContainer(
              duration: NavBarStyles.hoverDuration,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: isOn
                    ? activeBg
                    : (_isHovered ? hoverBg : Colors.transparent),
                border: Border.all(
                  color: isOn ? activeBorder : Colors.transparent,
                  width: 1,
                ),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                hoverColor: Colors.transparent,
                splashColor: activeColor.withValues(alpha: 0.1),
                highlightColor: Colors.transparent,
                onTap: widget.onToggle,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 13,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        widget.group.icon,
                        size: 22,
                        color: currentColor,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          widget.group.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13.5,
                            color: currentColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      AnimatedRotation(
                        turns: widget.expanded ? 0.25 : 0,
                        duration: const Duration(milliseconds: 180),
                        child: Icon(
                          Icons.chevron_right_rounded,
                          size: 20,
                          color: currentColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          alignment: Alignment.topCenter,
          child: widget.expanded
              ? Padding(
                  padding: const EdgeInsets.only(left: 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final item in widget.group.items)
                        _NavTile(
                          base: widget.base,
                          location: widget.location,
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

class _NavTile extends StatefulWidget {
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
  State<_NavTile> createState() => _NavTileState();
}

class _NavTileState extends State<_NavTile> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final fullPath = '${widget.base}/${widget.item.path}';
    final active = widget.location == fullPath;

    const Color activeColor = Color(0xFF3B82F6); // Royal blue active text/icon (from first/last sidebar mockup)
    const Color inactiveColor = NavBarStyles.sidebarTextColor;
    const Color activeBg = Color(0xFF132452); // Dark slate blue active bg (Mockup 1 Leftmost/4th)
    const Color activeBorder = Color(0xFF1E356A);
    const Color hoverBg = Color(0xFF1E293B); // Hover bg (Mockup 4)

    final Color currentColor = active ? activeColor : (_isHovered ? activeColor : inactiveColor);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
      child: FocusableActionDetector(
        onShowHoverHighlight: (v) => setState(() => _isHovered = v),
        child: AnimatedContainer(
          duration: NavBarStyles.hoverDuration,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: active
                ? activeBg
                : (_isHovered ? hoverBg : Colors.transparent),
            border: Border.all(
              color: active ? activeBorder : Colors.transparent,
              width: 1,
            ),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            hoverColor: Colors.transparent,
            splashColor: activeColor.withValues(alpha: 0.1),
            highlightColor: Colors.transparent,
            onTap: () {
              context.go(fullPath);
              final scaffold = Scaffold.maybeOf(context);
              if (scaffold != null && scaffold.isDrawerOpen) {
                scaffold.closeDrawer();
              }
            },
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: 14,
                vertical: widget.dense ? 10 : 13,
              ),
              child: Row(
                children: [
                  Icon(
                    widget.item.icon,
                    size: widget.dense ? 19 : 22,
                    color: currentColor,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      widget.item.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: widget.dense ? 12.5 : 13.5,
                        color: currentColor,
                        fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

