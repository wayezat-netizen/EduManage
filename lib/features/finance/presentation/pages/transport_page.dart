/// Transport screen — clean-slate module (audit Part-E decision 5; no reference
/// pattern). Manage routes (name, vehicle, driver, capacity, monthly fee) and
/// assign/unassign students per route.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/finance_refs.dart';
import '../../domain/entities/transport_route.dart';
import '../controllers/fee_plan_controllers.dart';
import '../controllers/transport_controller.dart';
import '../finance_format.dart';

const _schoolId = 'demo-school';

class TransportPage extends ConsumerWidget {
  const TransportPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final board = ref.watch(transportControllerProvider);
    return PageScaffold(
      title: 'Transport',
      subtitle: 'Bus routes and student assignments.',
      action: FilledButton.icon(
        onPressed: () => _showRouteDialog(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Route'),
      ),
      child: AsyncView<TransportBoard>(
        value: board,
        refresh: transportControllerProvider,
        builder: (data) {
          if (data.routes.isEmpty) {
            return const EmptyState(
              icon: Icons.directions_bus_rounded,
              title: 'No routes yet',
              message: 'Add a transport route to get started.',
            );
          }
          return Column(
            children: [
              for (final route in data.routes)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: _RouteCard(
                    route: route,
                    assignments: data.forRoute(route.id),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _RouteCard extends ConsumerWidget {
  const _RouteCard({required this.route, required this.assignments});

  final TransportRoute route;
  final List<TransportAssignment> assignments;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      route.name,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: t.text,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${route.vehicle} · ${route.driverName} · ${formatPkr(route.monthlyFee)}/mo',
                      style: TextStyle(color: t.gray, fontSize: 13),
                    ),
                  ],
                ),
              ),
              _CapacityBadge(
                used: assignments.length,
                capacity: route.capacity,
              ),
              IconButton(
                tooltip: 'Edit route',
                icon: const Icon(Icons.edit_outlined, size: 18),
                onPressed: () => _showRouteDialog(context, existing: route),
              ),
              IconButton(
                tooltip: 'Delete route',
                icon: const Icon(Icons.delete_outline_rounded, size: 18),
                onPressed: () => _confirmDeleteRoute(context, ref, route),
              ),
            ],
          ),
          const Divider(height: 24),
          if (assignments.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                'No students assigned.',
                style: TextStyle(color: t.gray),
              ),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final a in assignments)
                  Chip(
                    label: Text('${a.studentName} · ${a.className}'),
                    onDeleted: () => ref
                        .read(transportControllerProvider.notifier)
                        .unassign(a.id),
                  ),
              ],
            ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: assignments.length >= route.capacity
                  ? null
                  : () => _showAssignDialog(context, route, assignments),
              icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
              label: Text(
                assignments.length >= route.capacity
                    ? 'Route full'
                    : 'Assign Student',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDeleteRoute(
    BuildContext context,
    WidgetRef ref,
    TransportRoute route,
  ) async {
    final ok = await ConfirmDialog.show(
      context,
      title: 'Delete route?',
      message:
          '${route.name} and its ${assignments.length} assignment(s) will be removed.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!ok) return;
    await ref.read(transportControllerProvider.notifier).deleteRoute(route.id);
  }
}

class _CapacityBadge extends StatelessWidget {
  const _CapacityBadge({required this.used, required this.capacity});

  final int used;
  final int capacity;

  @override
  Widget build(BuildContext context) {
    final full = used >= capacity;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: StatusBadge(
        '$used / $capacity',
        tone: full ? BadgeTone.warning : BadgeTone.info,
      ),
    );
  }
}

// ── Route add/edit dialog ────────────────────────────────────────────────────

Future<void> _showRouteDialog(
  BuildContext context, {
  TransportRoute? existing,
}) => showDialog<void>(
  context: context,
  builder: (_) => _RouteDialog(existing: existing),
);

class _RouteDialog extends ConsumerStatefulWidget {
  const _RouteDialog({this.existing});

  final TransportRoute? existing;

  @override
  ConsumerState<_RouteDialog> createState() => _RouteDialogState();
}

class _RouteDialogState extends ConsumerState<_RouteDialog> {
  bool get _isEdit => widget.existing != null;

  List<AppFormFieldSpec> get _fields => [
    const TextSpec('name', 'Route name', required: true),
    const TextSpec(
      'vehicle',
      'Vehicle',
      required: true,
      hintText: 'e.g. Van A (LEA-1234)',
    ),
    const TextSpec('driver', 'Driver name', required: true),
    FieldRow([
      TextSpec(
        'capacity',
        'Capacity',
        keyboardType: TextInputType.number,
        validator: (text) {
          final n = int.tryParse(text);
          return (n == null || n <= 0) ? 'Invalid' : null;
        },
      ),
      TextSpec(
        'fee',
        'Monthly fee',
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        prefixText: 'Rs ',
        validator: (text) {
          final n = double.tryParse(text);
          return (n == null || n < 0) ? 'Invalid' : null;
        },
      ),
    ]),
  ];

  Map<String, dynamic> get _initialValues {
    final e = widget.existing;
    return {
      'name': e?.name ?? '',
      'vehicle': e?.vehicle ?? '',
      'driver': e?.driverName ?? '',
      'capacity': e?.capacity.toString() ?? '',
      'fee': e?.monthlyFee == null ? '' : e!.monthlyFee.toStringAsFixed(0),
    };
  }

  Future<void> _onSubmit(Map<String, dynamic> values) async {
    final route = TransportRoute(
      id: widget.existing?.id ?? '',
      schoolId: _schoolId,
      name: (values['name'] as String).trim(),
      vehicle: (values['vehicle'] as String).trim(),
      driverName: (values['driver'] as String).trim(),
      capacity: int.parse(values['capacity'] as String),
      monthlyFee: double.parse(values['fee'] as String),
    );
    await ref.read(transportControllerProvider.notifier).saveRoute(route);
  }

  @override
  Widget build(BuildContext context) {
    return AppFormDialog(
      title: _isEdit ? 'Edit Route' : 'Add Route',
      fields: _fields,
      initialValues: _initialValues,
      submitLabel: _isEdit ? 'Save' : 'Add',
      successMessage: _isEdit ? 'Route updated.' : 'Route added.',
      onSubmit: _onSubmit,
    );
  }
}

// ── Assign-student dialog ────────────────────────────────────────────────────

Future<void> _showAssignDialog(
  BuildContext context,
  TransportRoute route,
  List<TransportAssignment> current,
) => showDialog<void>(
  context: context,
  builder: (_) => _AssignDialog(route: route, current: current),
);

class _AssignDialog extends ConsumerWidget {
  const _AssignDialog({required this.route, required this.current});

  final TransportRoute route;
  final List<TransportAssignment> current;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final assignedIds = current.map((a) => a.studentId).toSet();
    final studentsAsync = ref
        .watch(studentsProvider)
        .whenData(
          (list) => [
            for (final s in list)
              if (!assignedIds.contains(s.id))
                (s, '${s.name} — ${s.className}'),
          ],
        );

    return AppFormDialog(
      title: 'Assign to ${route.name}',
      fields: [
        DropdownSpec(
          'studentId',
          'Student',
          required: true,
          itemsAsync: studentsAsync,
        ),
      ],
      initialValues: const {'studentId': null},
      submitLabel: 'Assign',
      successMessage: 'Student assigned.',
      onSubmit: (values) async {
        final student = values['studentId'] as StudentRef;
        await ref
            .read(transportControllerProvider.notifier)
            .assign(
              TransportAssignment(
                id: '',
                routeId: route.id,
                studentId: student.id,
                studentName: student.name,
                className: student.className,
              ),
            );
      },
    );
  }
}
