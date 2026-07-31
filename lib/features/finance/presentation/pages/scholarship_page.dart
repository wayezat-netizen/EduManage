/// Scholarship screen — award scholarships and see every award (audit §B.4
/// step 1). Approval happens on the Scholarships Given queue.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/scholarship.dart';
import '../controllers/scholarship_controller.dart';
import '../../../../core/utils/money_format.dart';
import '../widgets/scholarship_dialog.dart';

class ScholarshipPage extends ConsumerWidget {
  const ScholarshipPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scholarships = ref.watch(scholarshipControllerProvider);
    return PageScaffold(
      title: 'Scholarships',
      subtitle: 'Award and track student scholarships.',
      icon: Icons.volunteer_activism_rounded,
      action: AppButton(
        label: 'Award Scholarship',
        icon: Icons.add_rounded,
        onPressed: () => showAwardScholarshipDialog(context),
      ),
      child: AsyncView<List<Scholarship>>(
        value: scholarships,
        refresh: scholarshipControllerProvider,
        emptyIcon: Icons.volunteer_activism_rounded,
        emptyTitle: 'No scholarships yet',
        emptyMessage: 'Award a scholarship to get started.',
        builder: (list) => AppDataTable<Scholarship>(
          rows: list,
          initialSortColumn: 0,
          itemLabel: 'scholarships',
          emptyIcon: Icons.volunteer_activism_rounded,
          emptyTitle: 'No scholarships yet',
          columns: [
            AppColumn(
              label: 'Student',
              cell: (s) => NameCell(s.studentName),
              sortBy: (s) => s.studentName,
            ),
            AppColumn(
              label: 'Class',
              cell: (s) => TagCell(s.className),
              sortBy: (s) => s.className,
            ),
            AppColumn(label: 'Type', cell: (s) => ValueCell(s.type.label)),
            AppColumn(
              label: 'Applies To',
              cell: (s) => ValueCell(s.scope.label, muted: true),
            ),
            AppColumn(
              label: 'Value',
              numeric: true,
              // A discount is money off, so it carries the same weight and
              // tabular figures as every other amount in the module.
              cell: (s) => Builder(
                builder: (context) {
                  final t = Theme.of(context).extension<AppTokens>()!;
                  return Text(
                    scholarshipValueLabel(s),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: t.green,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  );
                },
              ),
            ),
            AppColumn(
              label: 'Status',
              cell: (s) => StatusBadge.forStatus(s.status),
            ),
          ],
        ),
      ),
    );
  }
}

/// The award value rendered as `25%` or `Rs 5,000`.
String scholarshipValueLabel(Scholarship s) =>
    s.isFlatAmount ? formatPkr(s.amount!) : s.percentLabel;
