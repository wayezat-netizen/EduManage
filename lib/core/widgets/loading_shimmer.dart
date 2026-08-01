import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import 'app_card.dart';

/// A softly pulsing placeholder block. Used to build skeletons that hold a
/// screen's shape while its data loads, instead of a spinner that collapses the
/// layout and then snaps it back open.
class LoadingShimmer extends StatefulWidget {
  const LoadingShimmer({
    super.key,
    this.width,
    this.height = 12,
    this.radius = 6,
  });

  final double? width;
  final double height;
  final double radius;

  @override
  State<LoadingShimmer> createState() => _LoadingShimmerState();
}

class _LoadingShimmerState extends State<LoadingShimmer>
    with SingleTickerProviderStateMixin {
  /// Fades the block in once and holds — deliberately NOT a repeating pulse.
  ///
  /// An endlessly breathing skeleton reads well, but it means a screen parked
  /// in its loading state never stops scheduling frames: `pumpAndSettle` then
  /// hangs instead of failing fast, which turned a page that simply had no data
  /// into a multi-minute test timeout. A one-shot settle keeps the placeholder's
  /// real job — holding the layout steady — with no such trap.
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    // Created here, never lazily from `didChangeDependencies`: a lazy `late`
    // controller builds its ticker on first access, and that access can land
    // while the element is being deactivated (an out-going AnimatedSwitcher
    // child), which throws "Looking up a deactivated widget's ancestor".
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.maybeOf(context)?.disableAnimations ?? false) {
      _pulse.value = 1;
    } else if (!_pulse.isAnimating && !_pulse.isCompleted) {
      _pulse.forward();
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return AnimatedBuilder(
      animation: _pulse,
      builder: (context, _) => Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: Color.lerp(
            t.bg2,
            t.border,
            0.55 * Curves.easeOut.transform(_pulse.value),
          ),
          borderRadius: BorderRadius.circular(widget.radius),
        ),
      ),
    );
  }
}

/// Table-shaped skeleton: a heading band over [rows] placeholder rows, wrapped
/// in the same [AppCard] an [AppDataTable] uses. Keeps a list page at roughly
/// its loaded height so nothing jumps when the data arrives.
class TableSkeleton extends StatelessWidget {
  const TableSkeleton({super.key, this.rows = 6, this.columns = 4});

  final int rows;
  final int columns;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    // Uneven widths read as text rather than as a grid of identical bars.
    const widths = [0.42, 0.26, 0.32, 0.22, 0.3, 0.24];

    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 46,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: t.bg2,
              border: Border(bottom: BorderSide(color: t.border)),
            ),
            child: Row(
              children: [
                for (var c = 0; c < columns; c++) ...[
                  if (c > 0) const SizedBox(width: 24),
                  Expanded(
                    flex: c == 0 ? 3 : 2,
                    child: const Align(
                      alignment: Alignment.centerLeft,
                      child: LoadingShimmer(width: 64, height: 9),
                    ),
                  ),
                ],
              ],
            ),
          ),
          for (var r = 0; r < rows; r++)
            Container(
              height: 52,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: t.border)),
              ),
              child: Row(
                children: [
                  for (var c = 0; c < columns; c++) ...[
                    if (c > 0) const SizedBox(width: 24),
                    Expanded(
                      flex: c == 0 ? 3 : 2,
                      child: LayoutBuilder(
                        builder: (context, box) => Align(
                          alignment: Alignment.centerLeft,
                          child: LoadingShimmer(
                            width:
                                box.maxWidth * widths[(r + c) % widths.length],
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}
