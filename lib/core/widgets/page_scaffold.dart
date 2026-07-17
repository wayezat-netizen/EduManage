import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../error/error_boundary.dart';
import '../error/failure.dart';
import '../theme/app_tokens.dart';
import 'empty_state.dart';

/// A dialog content width that never overflows a phone: [max] on roomy screens,
/// shrinking to fit (with a 48px gutter) on narrow ones. Use for the
/// `SizedBox`/`ConstrainedBox` inside an `AlertDialog`.
double responsiveDialogWidth(BuildContext context, [double max = 520]) {
  final w = MediaQuery.sizeOf(context).width;
  return w < max + 48 ? (w - 48).clamp(280.0, max) : max;
}

/// Standard page chrome for a module screen: a scrollable page with a
/// title/subtitle header and an optional trailing action. Used across modules
/// (Finance, Examination, …) so every management screen has one layout.
class PageScaffold extends StatelessWidget {
  const PageScaffold({
    super.key,
    required this.title,
    required this.subtitle,
    required this.child,
    this.action,
  });

  final String title;
  final String subtitle;
  final Widget child;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final width = MediaQuery.sizeOf(context).width;
    final narrow = width < 600;

    final heading = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: narrow ? 21 : 24,
            fontWeight: FontWeight.w700,
            color: t.text,
          ),
        ),
        const SizedBox(height: 4),
        Text(subtitle, style: TextStyle(color: t.gray)),
      ],
    );

    return SingleChildScrollView(
      // Tighter gutters on phones, comfortable on desktop.
      padding: EdgeInsets.all(narrow ? 16 : 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // On narrow screens the action drops below the heading so a long
          // title + button never overflow; on wide screens they share a row.
          if (action == null)
            heading
          else if (narrow)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                heading,
                const SizedBox(height: 12),
                Align(alignment: Alignment.centerLeft, child: action),
              ],
            )
          else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: heading),
                action!,
              ],
            ),
          const SizedBox(height: 24),
          child,
        ],
      ),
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
  });

  final AsyncValue<T> value;

  /// Provider to invalidate on Retry.
  final ProviderOrFamily refresh;
  final Widget Function(T data) builder;
  final String emptyTitle;
  final String? emptyMessage;
  final IconData emptyIcon;

  @override
  Widget build(BuildContext context) {
    return value.when(
      loading: () => const Padding(
        padding: EdgeInsets.only(top: 64),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (error, stack) => Consumer(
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
            icon: emptyIcon,
            title: emptyTitle,
            message: emptyMessage,
          );
        }
        return builder(data);
      },
    );
  }
}
