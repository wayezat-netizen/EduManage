/// "Transport — live monitoring" dialog: Live buses tab + Routes & Bookings
/// tab, with add-route and assign-student flows.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_tokens.dart';
import '../controllers/transport_controller.dart';

// TODO: swap this placeholder for real names from your studentsProvider,
// e.g. ref.watch(studentsProvider).valueOrNull?.map((s) => s.fullName) ?? [].
const List<String> kPlaceholderStudentNames = [
  'Ali Hassan',
  'Zoya Malik',
  'Bilal Ahmed',
  'Sara Khan',
  'Hamza Tariq',
  'Areeba Noor',
  'Usman Javed',
  'Fatima Riaz',
  'Ahsan Ali',
  'Mahnoor Fayyaz',
];

class TransportDialog extends ConsumerStatefulWidget {
  const TransportDialog({
    super.key,
    this.initialTabIndex = 0,
    this.studentNames = kPlaceholderStudentNames,
  });

  /// 0 = Live buses, 1 = Routes & Bookings.
  final int initialTabIndex;
  final List<String> studentNames;

  @override
  ConsumerState<TransportDialog> createState() => _TransportDialogState();
}

class _TransportDialogState extends ConsumerState<TransportDialog> {
  late int _tab;

  @override
  void initState() {
    super.initState();
    _tab = widget.initialTabIndex;
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final routes = ref.watch(transportControllerProvider);

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560, maxHeight: 620),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Transport — live monitoring',
                style: TextStyle(
                  color: t.text,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                'Routes, live buses and student bookings',
                style: TextStyle(color: t.gray, fontSize: 12.5),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: t.royal.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _TabButton(
                        label: 'Live buses',
                        active: _tab == 0,
                        onTap: () => setState(() => _tab = 0),
                      ),
                    ),
                    Expanded(
                      child: _TabButton(
                        label: 'Routes & bookings',
                        active: _tab == 1,
                        onTap: () => setState(() => _tab = 1),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Flexible(
                child: SingleChildScrollView(
                  child: _tab == 0
                      ? _liveBusesList(t, routes)
                      : _routesList(context, t, routes),
                ),
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Close'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _liveBusesList(AppTokens t, List<TransportRoute> routes) {
    return Column(
      children: [
        for (final r in routes)
          _RouteCard(route: r, t: t, showAssign: false, onAssign: null),
      ],
    );
  }

  Widget _routesList(
    BuildContext context,
    AppTokens t,
    List<TransportRoute> routes,
  ) {
    return Column(
      children: [
        for (final r in routes)
          _RouteCard(
            route: r,
            t: t,
            showAssign: true,
            onAssign: () => _openAssignStudent(context, r),
          ),
        const SizedBox(height: 4),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: () => _openAddRoute(context),
            child: const Text('+ Add new route'),
          ),
        ),
      ],
    );
  }

  void _openAssignStudent(BuildContext context, TransportRoute route) {
    String? selected = widget.studentNames.isNotEmpty
        ? widget.studentNames.first
        : null;
    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text('Assign student'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Add a student to ${route.name}',
                style: const TextStyle(fontSize: 12.5),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: selected,
                items: widget.studentNames
                    .map(
                      (name) =>
                          DropdownMenuItem(value: name, child: Text(name)),
                    )
                    .toList(),
                onChanged: (v) => setDialogState(() => selected = v),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: selected == null
                  ? null
                  : () {
                      ref
                          .read(transportControllerProvider.notifier)
                          .assignStudent(
                            routeId: route.id,
                            studentName: selected!,
                          );
                      Navigator.of(dialogContext).pop();
                    },
              child: const Text('Assign to route'),
            ),
          ],
        ),
      ),
    );
  }

  void _openAddRoute(BuildContext context) {
    final nameCtrl = TextEditingController();
    final driverCtrl = TextEditingController();
    final capacityCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Add new route'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Route name / destination',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: driverCtrl,
              decoration: const InputDecoration(labelText: 'Driver name'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: capacityCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Bus capacity'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (nameCtrl.text.trim().isEmpty ||
                  driverCtrl.text.trim().isEmpty) {
                return;
              }
              ref
                  .read(transportControllerProvider.notifier)
                  .addRoute(
                    name: nameCtrl.text.trim(),
                    driver: driverCtrl.text.trim(),
                    capacity: int.tryParse(capacityCtrl.text.trim()) ?? 30,
                  );
              Navigator.of(dialogContext).pop();
            },
            child: const Text('Create route'),
          ),
        ],
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.label,
    required this.active,
    required this.onTap,
  });
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: active ? t.royal : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: active ? Colors.white : t.gray,
          ),
        ),
      ),
    );
  }
}

class _RouteCard extends StatelessWidget {
  const _RouteCard({
    required this.route,
    required this.t,
    required this.showAssign,
    required this.onAssign,
  });
  final TransportRoute route;
  final AppTokens t;
  final bool showAssign;
  final VoidCallback? onAssign;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.black.withValues(alpha: 0.08)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                route.name,
                style: TextStyle(
                  color: t.text,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
                decoration: BoxDecoration(
                  color: (route.onTime ? t.green : t.red).withValues(
                    alpha: 0.12,
                  ),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  route.onTime ? 'On time' : 'Delayed',
                  style: TextStyle(
                    color: route.onTime ? t.green : t.red,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Driver: ${route.driver} · ${route.assignedStudents.length}/${route.capacity} students'
            '${showAssign && route.assignedStudents.isNotEmpty ? ' (${route.assignedStudents.join(', ')})' : ''}',
            style: TextStyle(color: t.gray, fontSize: 11.5),
          ),
          if (showAssign) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: onAssign,
                child: const Text(
                  '+ Assign student',
                  style: TextStyle(fontSize: 12),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
