import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../error/error_boundary.dart';
import '../error/failure.dart';
import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';
import 'empty_state.dart';
import 'loading_shimmer.dart';

/// A dialog content width that never overflows a phone: [max] on roomy screens,
/// shrinking to fit (with a 48px gutter) on narrow ones. Use for the
/// `SizedBox`/`ConstrainedBox` inside an `AlertDialog`.
double responsiveDialogWidth(BuildContext context, [double max = 520]) {
  final w = MediaQuery.sizeOf(context).width;
  return w < max + 48 ? (w - 48).clamp(280.0, max) : max;
}

/// The widest a management page's content is allowed to grow. Beyond this the
/// column is centred, so tables/forms don't stretch into unreadable 2000px
/// lines on an ultrawide monitor.
const double kPageMaxWidth = 1440;

/// Standard page chrome for a module screen: a scrollable page with an optional
/// breadcrumb trail, a title/subtitle header and trailing action(s). Used across
/// modules (School Setup, Finance, Examination, …) so every management screen
/// has one layout, one set of gutters and one max content width.
class PageScaffold extends StatelessWidget {
  const PageScaffold({
    super.key,
    required this.title,
    required this.subtitle,
    required this.child,
    this.action,
    this.actions,
    this.breadcrumbs,
    this.icon,
  }) : assert(
         action == null || actions == null,
         'Pass either action or actions, not both',
       );

  final String title;
  final String subtitle;
  final Widget child;

  /// Single trailing action. Prefer [actions] when there is more than one.
  final Widget? action;

  /// Trailing actions, laid out right-aligned and wrapping on narrow screens.
  final List<Widget>? actions;

  /// Ancestor trail shown above the title, e.g. `['School Setup', 'Classes']`.
  /// The last entry renders as the current (non-muted) crumb.
  final List<String>? breadcrumbs;

  /// Optional tinted glyph beside the title — the module identity cue.
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final width = MediaQuery.sizeOf(context).width;
    final narrow = width < 600;

    final trailing = actions ?? (action == null ? const <Widget>[] : [action!]);

    final titleRow = Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (icon != null && !narrow) ...[
          // A solid brand tile with a white glyph, not a 10%-tint wash: the
          // heading needs one high-contrast anchor to start on, and the faint
          // version read as part of the page background.
          Container(
            width: 46,
            height: 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [t.royalLight, t.royalHover],
              ),
              borderRadius: BorderRadius.circular(13),
              boxShadow: [
                BoxShadow(
                  color: t.royal.withValues(alpha: 0.30),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                  spreadRadius: -4,
                ),
              ],
            ),
            child: Icon(icon, color: Colors.white, size: 22),
          ),
          const SizedBox(width: 15),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                // Outfit, the app's display face — page titles were the one
                // heading still set in the body face, which is why they read
                // as large body text rather than as the page's headline. Same
                // treatment as the dashboard greeting.
                style: AppFont.display(
                  TextStyle(
                    fontSize: narrow ? 23 : 28,
                    height: 1.1,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.7,
                    color: t.text,
                  ),
                ),
              ),
              // An empty subtitle renders nothing at all — pages whose own
              // content already says what the screen is (the admission flow's
              // progress rail) pass '' rather than repeating themselves.
              if (subtitle.isNotEmpty) ...[
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: TextStyle(color: t.gray, fontSize: 13.5, height: 1.4),
                ),
              ],
            ],
          ),
        ),
      ],
    );

    return SingleChildScrollView(
      // Tighter gutters on phones, comfortable on desktop.
      padding: EdgeInsets.fromLTRB(
        narrow ? 16 : 28,
        narrow ? 16 : 24,
        narrow ? 16 : 28,
        narrow ? 24 : 36,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: kPageMaxWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (breadcrumbs != null && breadcrumbs!.isNotEmpty) ...[
                _Breadcrumbs(crumbs: breadcrumbs!),
                const SizedBox(height: 12),
              ],
              // On narrow screens the actions drop below the heading so a long
              // title + button never overflow; on wide screens they share a row.
              if (trailing.isEmpty)
                titleRow
              else if (narrow)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    titleRow,
                    const SizedBox(height: 14),
                    Wrap(spacing: 10, runSpacing: 10, children: trailing),
                  ],
                )
              else
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(child: titleRow),
                    const SizedBox(width: 16),
                    Wrap(spacing: 10, runSpacing: 10, children: trailing),
                  ],
                ),
              // A hairline closes the header band, so the title reads as the
              // page's masthead instead of floating loose above the first
              // card. The gaps around it are sized to add up to exactly the
              // old single gap (20 narrow / 26 wide), so pages that are tuned
              // to fit one screen — School Profile, the dashboards — don't get
              // taller just because the heading gained a rule.
              SizedBox(height: narrow ? 8 : 12),
              Divider(height: 1, thickness: 1, color: t.border),
              SizedBox(height: narrow ? 11 : 13),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

/// `School Setup › Classes` trail. Purely informational — the sidebar owns
/// navigation, so crumbs are not tappable and never mislead about where a tap
/// would land.
class _Breadcrumbs extends StatelessWidget {
  const _Breadcrumbs({required this.crumbs});

  final List<String> crumbs;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (var i = 0; i < crumbs.length; i++) ...[
          if (i > 0)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Icon(
                Icons.chevron_right_rounded,
                size: 15,
                color: t.grayLt,
              ),
            ),
          Text(
            crumbs[i],
            style: TextStyle(
              fontSize: 12,
              fontWeight: i == crumbs.length - 1
                  ? FontWeight.w600
                  : FontWeight.w500,
              color: i == crumbs.length - 1 ? t.text : t.gray,
            ),
          ),
        ],
      ],
    );
  }
}

/// Groups related cards under a small titled band — the "proper sectioning"
/// that keeps a long setup page from reading as a stack of loose boxes.
class PageSection extends StatelessWidget {
  const PageSection({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // A short brand accent tab anchors the section label so a
                      // long page reads as titled bands, not a loose stack.
                      Container(
                        width: 3,
                        height: 13,
                        decoration: BoxDecoration(
                          color: t.royal,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Flexible + ellipsis: a section that also has a trailing
                      // action gets a narrow slot on a phone, and an uppercased
                      // title with letter-spacing overflowed it rather than
                      // truncating.
                      Flexible(
                        child: Text(
                          title.toUpperCase(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.7,
                            color: t.gray,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 3),
                    Padding(
                      // Align the subtitle under the label text, past the bar.
                      padding: const EdgeInsets.only(left: 11),
                      child: Text(
                        subtitle!,
                        style: TextStyle(fontSize: 13, color: t.grayLt),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            ?trailing,
          ],
        ),
        const SizedBox(height: 12),
        child,
      ],
    );
  }
}

/// Renders the standard async states for a list/section:
/// loading → spinner · error → [EmptyState] + Retry (invalidates [refresh]) ·
/// empty [Iterable] data → [EmptyState] · data → [builder].
class AsyncView<T> extends StatelessWidget {
  const AsyncView({
    super.key,
    required this.value,
    required this.refresh,
    required this.builder,
    this.emptyTitle = 'Nothing here yet',
    this.emptyMessage,
    this.emptyIcon = Icons.inbox_outlined,
    this.skeleton,
  });

  final AsyncValue<T> value;

  /// Provider to invalidate on Retry.
  final ProviderOrFamily refresh;
  final Widget Function(T data) builder;
  final String emptyTitle;
  final String? emptyMessage;
  final IconData emptyIcon;

  /// Placeholder shown while loading. Defaults to a [TableSkeleton], since
  /// nearly every caller resolves to a table — a page-shaped placeholder keeps
  /// the layout still, where the old centred spinner collapsed the page and
  /// then snapped it back open when the data landed.
  final Widget? skeleton;

  @override
  Widget build(BuildContext context) {
    // One cross-fade for the whole loading → content swap, so the skeleton
    // dissolves into the real rows instead of being replaced in one frame.
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 240),
      switchInCurve: Curves.easeOut,
      child: value.when(
        // Defaults left alone deliberately: `skipLoadingOnRefresh` stays true so
        // a refresh keeps showing the current rows instead of flashing the
        // skeleton over data the user is already reading.
        loading: () => KeyedSubtree(
          key: const ValueKey('async-loading'),
          child: skeleton ?? const TableSkeleton(),
        ),
        error: (error, stack) => Consumer(
          key: const ValueKey('async-error'),
          builder: (context, ref, _) => ErrorState(
            title: 'Could not load',
            message: error is Failure
                ? error.message
                : "We couldn't load this content. Please try again.",
            details: '$error\n\n$stack',
            onRetry: () => ref.invalidate(refresh),
          ),
        ),
        data: (data) {
          if (data is Iterable && data.isEmpty) {
            return EmptyState(
              key: const ValueKey('async-empty'),
              icon: emptyIcon,
              title: emptyTitle,
              message: emptyMessage,
            );
          }
          return KeyedSubtree(
            key: const ValueKey('async-data'),
            child: builder(data),
          );
        },
      ),
    );
  }
}
