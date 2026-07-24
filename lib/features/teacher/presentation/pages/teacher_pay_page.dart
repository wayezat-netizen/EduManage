import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../teachers/domain/entities/staff.dart';
import '../../../teachers/presentation/controllers/current_staff_provider.dart';

final _pkr = NumberFormat.simpleCurrency(name: 'Rs ', decimalDigits: 0);

class _PayoutRecord {
  const _PayoutRecord({
    required this.month,
    required this.basic,
    required this.allowances,
    required this.deductions,
    required this.status,
  });
  final String month;
  final double basic;
  final double allowances;
  final double deductions;
  final String status;
  double get net => basic + allowances - deductions;
}

class _IncrementRecord {
  const _IncrementRecord({
    required this.date,
    required this.oldBasic,
    required this.newBasic,
    required this.reason,
  });
  final String date;
  final double oldBasic;
  final double newBasic;
  final String reason;
  double get hikeAmount => newBasic - oldBasic;
  double get hikePercent => oldBasic == 0 ? 0 : (hikeAmount / oldBasic * 100);
}

class TeacherPayPage extends ConsumerWidget {
  const TeacherPayPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final staffAsync = ref.watch(currentStaffProvider);

    return staffAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Padding(
        padding: const EdgeInsets.all(24),
        child: EmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Could not load your profile',
          message: err.toString(),
        ),
      ),
      data: (staff) {
        if (staff == null) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: EmptyState(
              icon: Icons.person_off_rounded,
              title: 'Staff member not found',
            ),
          );
        }
        return _PayView(staff: staff);
      },
    );
  }
}

class _PayView extends ConsumerStatefulWidget {
  const _PayView({required this.staff});
  final Staff staff;

  @override
  ConsumerState<_PayView> createState() => _PayViewState();
}

class _PayViewState extends ConsumerState<_PayView> {
  late final double _basic = widget.staff.basicSalary ?? 80000;
  late final double _allowances = _basic * 0.18;
  late final double _deductions = _basic * 0.07;
  double get _net => _basic + _allowances - _deductions;

  late final List<_PayoutRecord> _payouts = _buildPayouts();
  late final List<_IncrementRecord> _increments = _buildIncrements();

  List<_PayoutRecord> _buildPayouts() {
    const months = [
      'Dec 2025', 'Jan 2026', 'Feb 2026', 'Mar 2026', 'Apr 2026',
      'May 2026', 'Jun 2026', 'Jul 2026',
    ];
    final records = <_PayoutRecord>[];
    for (final month in months) {
      final basicThatMonth = month == 'Dec 2025' ? _basic - 10000 : _basic;
      records.add(_PayoutRecord(
        month: month,
        basic: basicThatMonth,
        allowances: basicThatMonth * 0.18,
        deductions: basicThatMonth * 0.07,
        status: 'Paid',
      ));
    }
    return records.reversed.toList();
  }

  List<_IncrementRecord> _buildIncrements() => [
        _IncrementRecord(date: 'Jan 2026', oldBasic: _basic - 10000, newBasic: _basic, reason: 'Annual performance increment'),
        _IncrementRecord(date: 'Jan 2025', oldBasic: _basic - 18000, newBasic: _basic - 10000, reason: 'Annual increment'),
        _IncrementRecord(date: 'Jan 2024', oldBasic: _basic - 25000, newBasic: _basic - 18000, reason: 'Annual increment'),
      ];

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;

    return PageScaffold(
      title: 'Salary & Career',
      subtitle: 'Your salary breakdown, payout history, and career growth.',
      breadcrumbs: const ['Teacher', 'Salary & Career'],
      icon: Icons.payments_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          StatCardGrid(
            children: [
              StatCard(label: 'Basic Salary', value: _pkr.format(_basic), icon: Icons.account_balance_wallet_rounded, tint: t.royal),
              StatCard(label: 'Allowances', value: _pkr.format(_allowances), icon: Icons.add_card_rounded, tint: t.green),
              StatCard(label: 'Deductions', value: _pkr.format(_deductions), icon: Icons.remove_circle_outline_rounded, tint: t.red),
              StatCard(label: 'Net Salary', value: _pkr.format(_net), icon: Icons.savings_rounded, tint: t.amber),
            ],
          ),
          const SizedBox(height: 16),
          _payoutTrendCard(t),
          const SizedBox(height: 16),
          _payoutHistoryCard(t),
          const SizedBox(height: 16),
          _incrementHistoryCard(t),
        ],
      ),
    );
  }

  Widget _payoutTrendCard(AppTokens t) {
    final points = _payouts.reversed.toList();
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Payout Trend', style: TextStyle(color: t.text, fontSize: 15, fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text('Net salary over the last ${points.length} months', style: TextStyle(color: t.gray, fontSize: 12)),
          const SizedBox(height: 16),
          SizedBox(
            height: 220,
            child: LineChart(
              LineChartData(
                minY: 0,
                gridData: FlGridData(
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (_) => FlLine(color: t.border, strokeWidth: 1),
                ),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 44,
                      getTitlesWidget: (v, m) => Text(
                        _pkr.format(v).replaceAll('Rs ', ''),
                        style: TextStyle(color: t.grayLt, fontSize: 9),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 28,
                      getTitlesWidget: (v, m) {
                        final i = v.toInt();
                        if (i < 0 || i >= points.length) return const SizedBox.shrink();
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(points[i].month.split(' ').first, style: TextStyle(color: t.grayLt, fontSize: 9)),
                        );
                      },
                    ),
                  ),
                ),
                lineTouchData: LineTouchData(
                  touchTooltipData: LineTouchTooltipData(
                    getTooltipColor: (_) => t.navy,
                    getTooltipItems: (spots) => [
                      for (final s in spots)
                        LineTooltipItem(_pkr.format(s.y), const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
                lineBarsData: [
                  LineChartBarData(
                    spots: [for (var i = 0; i < points.length; i++) FlSpot(i.toDouble(), points[i].net)],
                    isCurved: true,
                    color: t.royal,
                    barWidth: 3,
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [t.royal.withValues(alpha: 0.22), t.royal.withValues(alpha: 0)],
                      ),
                    ),
                    dotData: FlDotData(
                      getDotPainter: (spot, percent, bar, index) => FlDotCirclePainter(
                        radius: index == points.length - 1 ? 5 : 3,
                        color: t.royal,
                        strokeColor: t.surface,
                        strokeWidth: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _payoutHistoryCard(AppTokens t) {
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
            child: Text('Payout History', style: TextStyle(color: t.text, fontSize: 15, fontWeight: FontWeight.w700)),
          ),
          AppDataTable<_PayoutRecord>(
            rows: _payouts,
            columns: [
              AppColumn(label: 'Month', cell: (r) => Text(r.month, style: const TextStyle(fontWeight: FontWeight.w600))),
              AppColumn(label: 'Basic Salary', numeric: true, cell: (r) => Text(_pkr.format(r.basic))),
              AppColumn(label: 'Allowances', numeric: true, cell: (r) => Text(_pkr.format(r.allowances))),
              AppColumn(label: 'Status', cell: (r) => StatusBadge.forStatus(r.status)),
              AppColumn(
                label: '',
                cell: (r) => TextButton.icon(
                  onPressed: () => _showPayslip(r),
                  icon: const Icon(Icons.receipt_long_rounded, size: 16),
                  label: const Text('Pay Check'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _incrementHistoryCard(AppTokens t) {
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
            child: Text('Increment History', style: TextStyle(color: t.text, fontSize: 15, fontWeight: FontWeight.w700)),
          ),
          AppDataTable<_IncrementRecord>(
            rows: _increments,
            columns: [
              AppColumn(label: 'Date', cell: (r) => Text(r.date, style: const TextStyle(fontWeight: FontWeight.w600))),
              AppColumn(label: 'Old Basic', numeric: true, cell: (r) => Text(_pkr.format(r.oldBasic))),
              AppColumn(label: 'New Basic', numeric: true, cell: (r) => Text(_pkr.format(r.newBasic))),
              AppColumn(
                label: 'Increment',
                numeric: true,
                cell: (r) => Text(
                  '+${_pkr.format(r.hikeAmount)} (${r.hikePercent.toStringAsFixed(1)}%)',
                  style: TextStyle(color: t.green, fontWeight: FontWeight.w700),
                ),
              ),
              AppColumn(
                label: '',
                cell: (r) => TextButton.icon(
                  onPressed: () => _showIncrementDetail(r),
                  icon: const Icon(Icons.visibility_rounded, size: 16),
                  label: const Text('View'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showIncrementDetail(_IncrementRecord r) {
    showDialog<void>(
      context: context,
      builder: (_) => AppDialog(
        title: 'Increment Detail — ${r.date}',
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Previous Basic Salary: ${_pkr.format(r.oldBasic)}'),
            const SizedBox(height: 6),
            Text('New Basic Salary: ${_pkr.format(r.newBasic)}'),
            const SizedBox(height: 6),
            Text('Increment Amount: ${_pkr.format(r.hikeAmount)} (${r.hikePercent.toStringAsFixed(1)}%)'),
            const SizedBox(height: 6),
            Text('Reason: ${r.reason}'),
          ],
        ),
        actions: [
          AppButton(label: 'Close', variant: AppButtonVariant.text, onPressed: () => Navigator.pop(context)),
        ],
      ),
    );
  }

  Future<void> _showPayslip(_PayoutRecord r) async {
    await showDialog<void>(
      context: context,
      builder: (_) => AppDialog(
        title: 'Pay Slip — ${r.month}',
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Employee: ${widget.staff.fullName}'),
            Text('Post: ${widget.staff.post}'),
            const Divider(height: 20),
            Text('Basic Salary: ${_pkr.format(r.basic)}'),
            Text('Allowances: ${_pkr.format(r.allowances)}'),
            Text('Deductions: - ${_pkr.format(r.deductions)}'),
            const Divider(height: 20),
            Text('Net Payable: ${_pkr.format(r.net)}', style: const TextStyle(fontWeight: FontWeight.w800)),
          ],
        ),
        actions: [
          AppButton(
            label: 'Download PDF',
            icon: Icons.download_rounded,
            variant: AppButtonVariant.ghost,
            onPressed: () => _downloadPayslip(r),
          ),
          AppButton(label: 'Close', variant: AppButtonVariant.text, onPressed: () => Navigator.pop(context)),
        ],
      ),
    );
  }

  Future<void> _downloadPayslip(_PayoutRecord r) async {
    final doc = pw.Document();
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a5,
        build: (_) => pw.Padding(
          padding: const pw.EdgeInsets.all(24),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text('Pay Slip — ${r.month}', style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 12),
              pw.Text('Employee: ${widget.staff.fullName}'),
              pw.Text('Post: ${widget.staff.post}'),
              pw.Divider(),
              pw.Text('Basic Salary: ${_pkr.format(r.basic)}'),
              pw.Text('Allowances: ${_pkr.format(r.allowances)}'),
              pw.Text('Deductions: -${_pkr.format(r.deductions)}'),
              pw.Divider(),
              pw.Text('Net Payable: ${_pkr.format(r.net)}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
            ],
          ),
        ),
      ),
    );
    final bytes = await doc.save();
    await Printing.sharePdf(bytes: bytes, filename: 'payslip_${r.month.replaceAll(' ', '_')}.pdf');
  }
}