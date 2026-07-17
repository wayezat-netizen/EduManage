import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../theme/app_tokens.dart';
import 'app_button.dart';

/// Session-only "has this banner been dismissed" flag, keyed by whatever
/// [AlertBanner.dismissKey] the caller passes — deliberately not persisted
/// beyond the app session (no backend concept of a dismissed banner yet).
final bannerDismissedProvider = StateProvider.family<bool, String>(
  (ref, key) => false,
);

/// A left-accent-border callout with an optional call-to-action — for
/// surfacing something that needs attention above the fold (e.g. "292 fee
/// challans are overdue"). Pass [dismissKey] to give it a close button.
class AlertBanner extends ConsumerWidget {
  const AlertBanner({
    super.key,
    required this.title,
    required this.message,
    this.icon = Icons.error_outline_rounded,
    this.ctaLabel,
    this.onCta,
    this.dismissKey,
  });

  final String title;
  final String message;
  final IconData icon;
  final String? ctaLabel;
  final VoidCallback? onCta;
  final String? dismissKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (dismissKey != null && ref.watch(bannerDismissedProvider(dismissKey!))) {
      return const SizedBox.shrink();
    }

    final t = Theme.of(context).extension<AppTokens>()!;
    final narrow = MediaQuery.sizeOf(context).width < 640;

    // A `Border` can only carry a `borderRadius` when every side is the same
    // color, so the royal left accent can't just be one side of a single
    // Border — it's a separate colored strip, clipped to the same rounded
    // corners as the uniform-gray outer border.
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(t.radius),
        border: Border.all(color: t.border),
        boxShadow: t.shadowMd,
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 3, color: t.royal),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(13, 14, 12, 14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(icon, color: t.royal, size: 20),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: TextStyle(
                              color: t.text,
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            message,
                            style: TextStyle(color: t.gray, fontSize: 12.5),
                          ),
                          if (narrow && ctaLabel != null) ...[
                            const SizedBox(height: 12),
                            AppButton(label: ctaLabel!, onPressed: onCta),
                          ],
                        ],
                      ),
                    ),
                    if (!narrow && ctaLabel != null) ...[
                      const SizedBox(width: 12),
                      AppButton(label: ctaLabel!, onPressed: onCta),
                    ],
                    if (dismissKey != null)
                      IconButton(
                        icon: Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: t.grayLt,
                        ),
                        tooltip: 'Dismiss',
                        onPressed: () =>
                            ref
                                    .read(
                                      bannerDismissedProvider(
                                        dismissKey!,
                                      ).notifier,
                                    )
                                    .state =
                                true,
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
