/// **The fee & challan workflow — one module, one door.**
///
/// Every screen that creates, edits, prices, settles or reports on a fee goes
/// through this file. Before it existed the same job was done by a different
/// hand-rolled form on each page: the Challan screen had its own generate and
/// edit dialogs, Class/Student Fee Plan had another pair, the admission flow
/// had a third, and none of them agreed on what a challan costs once arrears
/// and part payments are in play.
///
/// The rules that must hold everywhere, and now do because there is one
/// implementation of each:
///
/// * **What a plan bills** — [FeePlan.schedule]: the first challan carries the
///   joining fees plus one tuition instalment, later challans carry tuition
///   alone.
/// * **What a scholarship discounts** — tuition, never the joining fees, and
///   it follows the student onto every challan run ([tuitionDiscountFor]).
/// * **What is owed** — `challan.balance` (face amount + arrears − received),
///   never the raw `amount`.
/// * **How money is taken** — [openRecordPaymentPage], which writes a receipt;
///   nothing else may flip a challan to paid.
/// * **How a month closes** — [runMonthEnd]: roll unpaid balances forward,
///   then issue the new month's challans.
///
/// Forms are pages, not dialogs, matching the rest of the admin surface.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/widgets.dart';
import '../domain/entities/fee_challan.dart';
import '../domain/entities/fee_plan.dart';
import 'controllers/challan_controller.dart';
import 'controllers/fee_plan_controllers.dart';
import '../../../core/utils/money_format.dart';
import 'pages/record_payment_page.dart';

// The module's public surface. Callers import this file alone.
export 'controllers/challan_controller.dart'
    show challanControllerProvider, feePaymentsProvider;
export 'controllers/finance_providers.dart' show tuitionDiscountProvider;
export 'pages/record_payment_page.dart'
    show openRecordPaymentPage, openChallanLedgerPage;
export 'widgets/fee_plan_forms.dart'
    show showClassPlanForm, showStudentPlanForm;

// ── Scholarships, applied consistently ───────────────────────────────────────

// [tuitionDiscountProvider] lives in `controllers/finance_providers.dart` so
// both this module and the plan forms can reach it without an import cycle;
// it is re-exported here so callers still only need this one file.

// ── Month end ────────────────────────────────────────────────────────────────

/// `yyyy-MM` for the month [now] falls in.
String billingPeriodOf(DateTime now) =>
    '${now.year}-${now.month.toString().padLeft(2, '0')}';

/// True when this month's tuition challans have not been issued yet and there
/// is at least one student plan to bill. Drives the reminder banner, so a
/// month can't quietly slip by unbilled.
final monthEndDueProvider = FutureProvider<bool>((ref) async {
  final plans = await ref.watch(studentFeePlanControllerProvider.future);
  final billable = plans.where(
    (p) => p.studentId != null && p.tuition > 0,
  );
  if (billable.isEmpty) return false;

  final challans = await ref.watch(challanControllerProvider.future);
  final period = billingPeriodOf(DateTime.now());
  final issued = challans
      .where((c) => c.billingPeriod == period)
      .map((c) => c.studentId)
      .toSet();
  return billable.any((p) => !issued.contains(p.studentId));
});

/// Close the month: roll every unpaid balance onto the student's next challan,
/// then issue this month's tuition challans (with each student's scholarship
/// applied). Order matters — rolling first lets the new challan absorb the
/// arrears in the same pass.
Future<String> runMonthEnd(WidgetRef ref) async {
  final plans = await ref.read(studentFeePlanControllerProvider.future);
  final summary = await ref
      .read(challanControllerProvider.notifier)
      .runMonthEnd(plans);
  ref.invalidate(monthEndDueProvider);
  return summary;
}

/// The banner the Challan and Finance dashboard screens show when a month is
/// unbilled. A month-end that has to be remembered is a month-end that gets
/// forgotten.
class MonthEndBanner extends ConsumerStatefulWidget {
  const MonthEndBanner({super.key});

  @override
  ConsumerState<MonthEndBanner> createState() => _MonthEndBannerState();
}

class _MonthEndBannerState extends ConsumerState<MonthEndBanner> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final due = ref.watch(monthEndDueProvider).valueOrNull ?? false;
    if (!due) return const SizedBox.shrink();
    final period = billingPeriodOf(DateTime.now());

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: AlertBanner(
        title: 'Challans for $period have not been issued.',
        message:
            'Run month end to carry forward unpaid balances and issue this '
            "month's tuition challans.",
        ctaLabel: _busy ? 'Working…' : 'Run month end',
        onCta: _busy ? null : _run,
      ),
    );
  }

  Future<void> _run() async {
    setState(() => _busy = true);
    try {
      final summary = await runMonthEnd(ref);
      if (mounted) AppSnackbar.success(context, summary);
    } catch (e) {
      if (mounted) AppSnackbar.error(context, '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}

// ── Challan forms (were per-page dialogs) ────────────────────────────────────

/// Issue a batch of challans for a class.
Future<void> openGenerateChallansForm(BuildContext context) =>
    Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => const _GenerateChallansPage()),
    );

/// Amend a single challan. Refuses to go below what has already been received
/// and refuses to touch a challan whose balance has been rolled forward —
/// editing either would silently break the ledger.
Future<void> openEditChallanForm(BuildContext context, FeeChallan challan) =>
    Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => _EditChallanPage(challan: challan)),
    );

class _GenerateChallansPage extends ConsumerStatefulWidget {
  const _GenerateChallansPage();

  @override
  ConsumerState<_GenerateChallansPage> createState() =>
      _GenerateChallansPageState();
}

class _GenerateChallansPageState extends ConsumerState<_GenerateChallansPage> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _amount = TextEditingController();
  String? _className;
  DateTime _dueDate = DateTime.now().add(const Duration(days: 14));
  bool _busy = false;

  @override
  void dispose() {
    _title.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _className == null) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(challanControllerProvider.notifier)
          .generateForClass(
            className: _className!,
            title: _title.text.trim(),
            amount: double.parse(_amount.text.trim()),
            dueDate: _dueDate,
          );
      if (!mounted) return;
      AppSnackbar.success(context, 'Challans generated.');
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      AppSnackbar.error(context, '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    // Classes come from the roster, not free text: a typo used to produce a
    // batch of challans against a class that does not exist.
    final classes = ref.watch(classesProvider).valueOrNull ?? const [];

    return _FormPage(
      title: 'Generate Challans',
      subtitle: 'Issue one challan to every student in a class.',
      submitLabel: 'Generate',
      busy: _busy,
      onSubmit: _submit,
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButtonFormField<String>(
              initialValue: _className,
              decoration: const InputDecoration(
                labelText: 'Class *',
                isDense: true,
              ),
              items: [
                for (final c in classes)
                  DropdownMenuItem(value: c.name, child: Text(c.name)),
              ],
              validator: (v) => v == null ? 'Pick a class' : null,
              onChanged: (v) => setState(() => _className = v),
            ),
            const SizedBox(height: 12),
            AppTextField(
              label: 'Title',
              controller: _title,
              hintText: 'e.g. Annual Sports Fee',
              validator: (v) => v.trim().isEmpty ? 'Required' : null,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: AppTextField(
                    label: 'Amount',
                    controller: _amount,
                    prefixText: 'Rs ',
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    validator: (v) {
                      final n = double.tryParse(v.trim());
                      return (n == null || n <= 0)
                          ? 'Enter a valid amount'
                          : null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _DateField(
                    label: 'Due date',
                    value: _dueDate,
                    onChanged: (d) => setState(() => _dueDate = d),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              'This creates an extra challan alongside the fee plan — use it '
              'for one-off charges, not monthly tuition (month end issues '
              'those).',
              style: TextStyle(fontSize: 12.5, color: t.gray),
            ),
          ],
        ),
      ),
    );
  }
}

class _EditChallanPage extends ConsumerStatefulWidget {
  const _EditChallanPage({required this.challan});

  final FeeChallan challan;

  @override
  ConsumerState<_EditChallanPage> createState() => _EditChallanPageState();
}

class _EditChallanPageState extends ConsumerState<_EditChallanPage> {
  final _formKey = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.challan.title);
  late final _amount = TextEditingController(
    text: widget.challan.amount.toStringAsFixed(0),
  );
  late DateTime _dueDate = widget.challan.dueDate;
  bool _busy = false;

  FeeChallan get _c => widget.challan;
  bool get _locked => _c.status == FeeStatus.carriedOver;

  @override
  void dispose() {
    _title.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(challanControllerProvider.notifier)
          .editChallan(
            _c.copyWith(
              title: _title.text.trim(),
              amount: double.parse(_amount.text.trim()),
              dueDate: _dueDate,
            ),
          );
      if (!mounted) return;
      AppSnackbar.success(context, 'Challan updated.');
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      AppSnackbar.error(context, '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;

    return _FormPage(
      title: 'Edit Challan ${_c.challanNo ?? _c.id}',
      subtitle: '${_c.studentName} · ${_c.className}',
      submitLabel: 'Save',
      busy: _busy,
      onSubmit: _locked ? null : _submit,
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_locked)
              _Notice(
                tone: t.red,
                icon: Icons.lock_rounded,
                text:
                    'This challan was closed when its balance was carried '
                    'forward. Amend the challan that absorbed it instead — '
                    'editing this one would leave the ledger inconsistent.',
              )
            else if (_c.received > 0)
              _Notice(
                tone: t.amber,
                icon: Icons.info_rounded,
                text:
                    '${formatPkr(_c.received)} has already been received '
                    'against this challan, so the amount cannot be reduced '
                    'below that.',
              ),
            const SizedBox(height: 14),
            // A closed challan is read-only: the fields stay visible (you can
            // still see what it said) but nothing can be changed.
            AbsorbPointer(
              absorbing: _locked,
              child: Opacity(
                opacity: _locked ? 0.55 : 1,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
            AppTextField(
              label: 'Title',
              controller: _title,
              validator: (v) => v.trim().isEmpty ? 'Required' : null,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: AppTextField(
                    label: 'Amount',
                    controller: _amount,
                    prefixText: 'Rs ',
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    validator: (v) {
                      final n = double.tryParse(v.trim());
                      if (n == null || n <= 0) return 'Enter a valid amount';
                      // The face amount plus arrears must still cover what has
                      // been taken, or the challan would owe a negative sum.
                      if (n + _c.arrears < _c.received) {
                        return 'At least ${formatPkr(_c.received - _c.arrears)} '
                            '— already received';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _DateField(
                    label: 'Due date',
                    value: _dueDate,
                    enabled: !_locked,
                    onChanged: (d) => setState(() => _dueDate = d),
                  ),
                ),
              ],
            ),
                  ],
                ),
              ),
            ),
            if (_c.arrears > 0) ...[
              const SizedBox(height: 14),
              Text(
                'Includes ${formatPkr(_c.arrears)} carried forward from an '
                'earlier challan. That part is not editable here.',
                style: TextStyle(fontSize: 12.5, color: t.gray),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ── Shared form chrome ───────────────────────────────────────────────────────

class _FormPage extends StatelessWidget {
  const _FormPage({
    required this.title,
    required this.subtitle,
    required this.submitLabel,
    required this.busy,
    required this.onSubmit,
    required this.child,
  });

  final String title;
  final String subtitle;
  final String submitLabel;
  final bool busy;
  final VoidCallback? onSubmit;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Scaffold(
      backgroundColor: t.bg,
      body: SafeArea(
        child: PageScaffold(
          title: title,
          subtitle: subtitle,
          breadcrumbs: const ['Finance', 'Challans'],
          icon: Icons.receipt_long_rounded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppCard(child: child),
              const SizedBox(height: 20),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                children: [
                  AppButton(
                    label: 'Cancel',
                    variant: AppButtonVariant.text,
                    onPressed: busy
                        ? null
                        : () => Navigator.of(context).pop(),
                  ),
                  AppButton(
                    label: submitLabel,
                    loading: busy,
                    onPressed: busy ? null : onSubmit,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DateField extends StatelessWidget {
  const _DateField({
    required this.label,
    required this.value,
    required this.onChanged,
    this.enabled = true,
  });

  final String label;
  final DateTime value;
  final ValueChanged<DateTime> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: enabled
          ? () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: value,
                firstDate: DateTime.now().subtract(const Duration(days: 365)),
                lastDate: DateTime.now().add(const Duration(days: 730)),
              );
              if (picked != null) onChanged(picked);
            }
          : null,
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          isDense: true,
          enabled: enabled,
          suffixIcon: const Icon(Icons.calendar_today_rounded, size: 16),
        ),
        child: Text(formatDate(value)),
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({
    required this.tone,
    required this.icon,
    required this.text,
  });

  final Color tone;
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(t.radius),
        border: Border.all(color: tone.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: tone),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text, style: TextStyle(fontSize: 12.5, color: t.text)),
          ),
        ],
      ),
    );
  }
}
