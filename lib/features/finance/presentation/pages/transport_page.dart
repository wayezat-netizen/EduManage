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
              _CapacityBadge(used: assignments.length, capacity: route.capacity),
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
}) =>
    showDialog<void>(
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
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _vehicle;
  late final TextEditingController _driver;
  late final TextEditingController _capacity;
  late final TextEditingController _fee;
  var _submitting = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _name = TextEditingController(text: e?.name ?? '');
    _vehicle = TextEditingController(text: e?.vehicle ?? '');
    _driver = TextEditingController(text: e?.driverName ?? '');
    _capacity = TextEditingController(text: e?.capacity.toString() ?? '');
    _fee = TextEditingController(
      text: e?.monthlyFee == null ? '' : e!.monthlyFee.toStringAsFixed(0),
    );
  }

  @override
  void dispose() {
    _name.dispose();
    _vehicle.dispose();
    _driver.dispose();
    _capacity.dispose();
    _fee.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);
    final route = TransportRoute(
      id: widget.existing?.id ?? '',
      schoolId: _schoolId,
      name: _name.text.trim(),
      vehicle: _vehicle.text.trim(),
      driverName: _driver.text.trim(),
      capacity: int.parse(_capacity.text.trim()),
      monthlyFee: double.parse(_fee.text.trim()),
    );
    await ref.read(transportControllerProvider.notifier).saveRoute(route);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.existing == null ? 'Add Route' : 'Edit Route'),
      content: SizedBox(
        width: 380,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _name,
                  decoration: const InputDecoration(
                    labelText: 'Route name',
                    isDense: true,
                  ),
                  validator: _required,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _vehicle,
                  decoration: const InputDecoration(
                    labelText: 'Vehicle',
                    hintText: 'e.g. Van A (LEA-1234)',
                    isDense: true,
                  ),
                  validator: _required,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _driver,
                  decoration: const InputDecoration(
                    labelText: 'Driver name',
                    isDense: true,
                  ),
                  validator: _required,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _capacity,
                        decoration: const InputDecoration(
                          labelText: 'Capacity',
                          isDense: true,
                        ),
                        keyboardType: TextInputType.number,
                        validator: (v) {
                          final n = int.tryParse((v ?? '').trim());
                          if (n == null || n <= 0) return 'Invalid';
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _fee,
                        decoration: const InputDecoration(
                          labelText: 'Monthly fee',
                          prefixText: 'Rs ',
                          isDense: true,
                        ),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        validator: (v) {
                          final n = double.tryParse((v ?? '').trim());
                          if (n == null || n < 0) return 'Invalid';
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _submitting ? null : _submit,
          child: _submitting
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(widget.existing == null ? 'Add' : 'Save'),
        ),
      ],
    );
  }

  static String? _required(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Required' : null;
}

// ── Assign-student dialog ────────────────────────────────────────────────────

Future<void> _showAssignDialog(
  BuildContext context,
  TransportRoute route,
  List<TransportAssignment> current,
) =>
    showDialog<void>(
      context: context,
      builder: (_) => _AssignDialog(route: route, current: current),
    );

class _AssignDialog extends ConsumerStatefulWidget {
  const _AssignDialog({required this.route, required this.current});

  final TransportRoute route;
  final List<TransportAssignment> current;

  @override
  ConsumerState<_AssignDialog> createState() => _AssignDialogState();
}

class _AssignDialogState extends ConsumerState<_AssignDialog> {
  StudentRef? _student;
  var _submitting = false;

  Future<void> _submit() async {
    final student = _student;
    if (student == null) return;
    setState(() => _submitting = true);
    await ref.read(transportControllerProvider.notifier).assign(
          TransportAssignment(
            id: '',
            routeId: widget.route.id,
            studentId: student.id,
            studentName: student.name,
            className: student.className,
          ),
        );
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final students = ref.watch(studentsProvider);
    final assignedIds = widget.current.map((a) => a.studentId).toSet();
    return AlertDialog(
      title: Text('Assign to ${widget.route.name}'),
      content: SizedBox(
        width: 360,
        child: students.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (e, _) => Text('Could not load students: $e'),
          data: (list) {
            final available =
                list.where((s) => !assignedIds.contains(s.id)).toList();
            if (available.isEmpty) {
              return const Text('All students are already on this route.');
            }
            return DropdownButtonFormField<StudentRef>(
              initialValue: _student,
              decoration: const InputDecoration(
                labelText: 'Student',
                isDense: true,
              ),
              items: [
                for (final s in available)
                  DropdownMenuItem(
                    value: s,
                    child: Text('${s.name} — ${s.className}'),
                  ),
              ],
              onChanged: (s) => setState(() => _student = s),
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _submitting || _student == null ? null : _submit,
          child: _submitting
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Assign'),
        ),
      ],
    );
  }
}
