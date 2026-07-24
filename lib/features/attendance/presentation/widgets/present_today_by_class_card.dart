import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../controllers/attendance_summary_providers.dart';

class PresentTodayByClassCard extends ConsumerWidget {
  const PresentTodayByClassCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final rowsAsync = ref.watch(presentTodayByClassProvider);

    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Present Today by Class', style: TextStyle(color: t.text, fontSize: 13, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          rowsAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Center(child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator())),
            ),
            error: (e, _) => Text('Could not load attendance', style: TextStyle(color: t.red, fontSize: 11)),
            data: (rows) {
              final withMarks = rows.where((r) => r.total > 0).toList();
              if (withMarks.isEmpty) {
                return Text('No attendance marked yet today.', style: TextStyle(color: t.gray, fontSize: 11.5));
              }
              return Column(children: [for (final r in withMarks.take(8)) _row(t, r)]);
            },
          ),
        ],
      ),
    );
  }

  Widget _row(AppTokens t, ClassPresentToday r) {
    final full = r.total == 0 ? 0.0 : r.present / r.total;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(flex: 3, child: Text(r.className, style: TextStyle(color: t.text, fontSize: 11.5, fontWeight: FontWeight.w600))),
          Expanded(
            flex: 2,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(value: full, minHeight: 6, backgroundColor: t.bg2, valueColor: AlwaysStoppedAnimation(t.green)),
            ),
          ),
          const SizedBox(width: 8),
          Text('${r.present}/${r.total}', style: TextStyle(color: t.gray, fontSize: 10.5, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}