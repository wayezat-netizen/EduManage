import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

/// A designed "couldn't load this" surface for a failed data fetch — a calm
/// icon, a one-line human message, and a Retry button. In debug builds it also
/// offers a collapsible technical detail so developers still see the cause,
/// while production users never meet a raw exception.
///
/// Use this in list/section error branches (see `AsyncView`) so a Supabase or
/// network failure renders as product chrome, not a stack trace.
class ErrorState extends StatelessWidget {
  const ErrorState({
    super.key,
    this.title = 'Something went wrong',
    this.message = "We couldn't load this content. Please try again.",
    this.onRetry,
    this.details,
    this.icon = Icons.cloud_off_rounded,
  });

  final String title;
  final String message;
  final VoidCallback? onRetry;

  /// Raw technical detail (exception text). Shown only in debug, behind a
  /// disclosure, never to production users.
  final String? details;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: t.redLt,
                  borderRadius: BorderRadius.circular(t.radius),
                ),
                child: Icon(icon, size: 26, color: t.red),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: t.text,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(color: t.gray, fontSize: 13.5, height: 1.45),
              ),
              if (onRetry != null) ...[
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Retry'),
                ),
              ],
              if (kDebugMode && details != null && details!.isNotEmpty) ...[
                const SizedBox(height: 16),
                _DebugDetails(details: details!),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _DebugDetails extends StatefulWidget {
  const _DebugDetails({required this.details});
  final String details;

  @override
  State<_DebugDetails> createState() => _DebugDetailsState();
}

class _DebugDetailsState extends State<_DebugDetails> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          child: TextButton.icon(
            onPressed: () => setState(() => _open = !_open),
            icon: Icon(
              _open ? Icons.expand_less_rounded : Icons.expand_more_rounded,
              size: 18,
            ),
            label: Text(_open ? 'Hide details' : 'Show details (debug)'),
          ),
        ),
        if (_open)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(top: 4),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: t.bg2,
              borderRadius: BorderRadius.circular(t.radiusSm),
              border: Border.all(color: t.border),
            ),
            child: SelectableText(
              widget.details,
              style: TextStyle(
                color: t.gray,
                fontSize: 11.5,
                height: 1.4,
                fontFamily: 'monospace',
              ),
            ),
          ),
      ],
    );
  }
}

/// Global fallback for **uncaught build-phase exceptions**. Installed via
/// `ErrorWidget.builder` in `main()` so a single widget throwing during build
/// paints a calm, self-contained panel instead of Flutter's full red screen.
///
/// This runs in a context where no ancestor `Theme`/`Directionality`/`Material`
/// is guaranteed, so it deliberately depends on none of them and hard-codes a
/// neutral slate palette.
Widget appErrorWidget(FlutterErrorDetails details) {
  return Directionality(
    textDirection: TextDirection.ltr,
    child: DefaultTextStyle(
      style: const TextStyle(
        color: Color(0xFF0F172A),
        fontSize: 14,
        decoration: TextDecoration.none,
      ),
      child: Container(
        color: const Color(0xFFF8FAFC),
        alignment: Alignment.center,
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.error_outline_rounded,
                size: 26,
                color: Color(0xFFEF4444),
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Something went wrong',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                decoration: TextDecoration.none,
              ),
            ),
            const SizedBox(height: 6),
            const SizedBox(
              width: 360,
              child: Text(
                'This section ran into an unexpected problem. Try navigating away and back.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Color(0xFF64748B),
                  fontSize: 13,
                  decoration: TextDecoration.none,
                ),
              ),
            ),
            if (kDebugMode) ...[
              const SizedBox(height: 14),
              ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: 520,
                  maxHeight: 160,
                ),
                child: SingleChildScrollView(
                  child: Text(
                    details.exceptionAsString(),
                    style: const TextStyle(
                      color: Color(0xFF94A3B8),
                      fontSize: 11,
                      fontFamily: 'monospace',
                      decoration: TextDecoration.none,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}
