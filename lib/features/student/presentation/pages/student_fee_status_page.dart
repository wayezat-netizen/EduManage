/// Student Fee Status — read-only view of the student's own challans, sourced
/// from the shared finance repository (build_plan §4C: student reads, Wayez
/// writes). Renders loading / empty / error states.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../finance/domain/entities/fee_challan.dart';
import '../../../finance/presentation/finance_format.dart';
import '../controllers/student_providers.dart';

class StudentFeeStatusPage extends ConsumerWidget {
  const StudentFeeStatusPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final challans = ref.watch(studentFeeChallansProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Fee Status',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: t.text,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Your fee challans and their status.',
            style: TextStyle(color: t.gray),
          ),
          const SizedBox(height: 24),
          challans.when(
            loading: () => const Padding(
              padding: EdgeInsets.only(top: 64),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (error, _) => EmptyState(
              icon: Icons.error_outline_rounded,
              title: 'Could not load your fees',
              message: error is Failure ? error.message : error.toString(),
              action: FilledButton(
                onPressed: () => ref.invalidate(studentFeeChallansProvider),
                child: const Text('Retry'),
              ),
            ),
            data: (list) => list.isEmpty
                ? const EmptyState(
                    icon: Icons.receipt_long_rounded,
                    title: 'No challans',
                    message: 'You have no fee challans right now.',
                  )
                : _FeeList(challans: list),
          ),
        ],
      ),
    );
  }
}

class _FeeList extends StatelessWidget {
  const _FeeList({required this.challans});

  final List<FeeChallan> challans;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final due = challans
        .where((c) => c.status != 'paid')
        .fold<double>(0, (sum, c) => sum + c.amount);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppCard(
          child: Row(
            children: [
              Icon(
                due > 0
                    ? Icons.warning_amber_rounded
                    : Icons.check_circle_rounded,
                color: due > 0 ? t.red : t.green,
              ),
              const SizedBox(width: 12),
              Text(
                due > 0 ? 'Outstanding: ${formatPkr(due)}' : 'All dues cleared',
                style: TextStyle(color: t.text, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        for (final c in challans) _FeeRow(challan: c),
      ],
    );
  }
}

class _FeeRow extends StatelessWidget {
  const _FeeRow({required this.challan});

  final FeeChallan challan;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppCard(
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    challan.title,
                    style: TextStyle(
                      color: t.text,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Due ${formatDate(challan.dueDate)}',
                    style: TextStyle(color: t.gray, fontSize: 12),
                  ),
                ],
              ),
            ),
            Text(
              formatPkr(challan.amount),
              style: TextStyle(color: t.text, fontWeight: FontWeight.w600),
            ),
            const SizedBox(width: 12),
            StatusBadge.forStatus(
              challan.isOverdue ? 'overdue' : challan.status,
            ),
          ],
        ),
      ),
    );
  }
}
