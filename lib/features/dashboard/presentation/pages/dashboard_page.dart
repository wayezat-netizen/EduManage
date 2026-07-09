// lib/features/dashboard/presentation/pages/dashboard_page.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../widgets/kpi_card.dart';
import '../widgets/chart_card.dart';

class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final user = ref.watch(authControllerProvider).valueOrNull;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Welcome back, ${user?.fullName ?? ''}',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: t.text),
          ),
          const SizedBox(height: 4),
          Text('Here is what is happening at your school today.',
              style: TextStyle(color: t.gray)),
          const SizedBox(height: 24),

          // ---- KPI ROW ----
          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth > 900;
              final cards = [
                KpiCard(
                  label: 'Total Students',
                  value: '1,284',
                  icon: Icons.person_outline_rounded,
                  iconBg: const Color(0xFFE8F1FB),
                  iconColor: const Color(0xFF1A4F8B),
                  delta: '4.2% from last term',
                  isUp: true,
                ),
                KpiCard(
                  label: 'Total Teachers',
                  value: '86',
                  icon: Icons.cast_for_education_outlined,
                  iconBg: const Color(0xFFE3F5ED),
                  iconColor: const Color(0xFF2BA471),
                  delta: '3 new this term',
                  isUp: true,
                ),
                KpiCard(
                  label: 'Fee Collected',
                  value: 'Rs 8.4M',
                  icon: Icons.credit_card_outlined,
                  iconBg: const Color(0xFFFBF1DD),
                  iconColor: const Color(0xFFD4A537),
                  delta: '92% of total dues',
                  isUp: true,
                ),
                KpiCard(
                  label: "Today's Attendance",
                  value: '94.1%',
                  icon: Icons.event_available_rounded,
                  iconBg: const Color(0xFFFCEAEC),
                  iconColor: const Color(0xFFD64550),
                  delta: '1.3% vs yesterday',
                  isUp: false,
                ),
              ];

              if (isWide) {
                return Row(
                  children: cards
                      .map((c) => Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(right: 16),
                              child: c,
                            ),
                          ))
                      .toList(),
                );
              }
              return GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 16,
                crossAxisSpacing: 16,
                childAspectRatio: 1.3,
                children: cards,
              );
            },
          ),

          const SizedBox(height: 22),

          // ---- CHARTS ROW ----
          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth > 900;
              final attendanceChart = ChartCard(
                title: 'Weekly Attendance',
                subtitle: 'Present vs absent, last 10 school days',
                chart: _AttendanceBarChart(t: t),
              );
              final revenueChart = ChartCard(
                title: 'Monthly Fee Collection',
                subtitle: "Revenue collected per month (Rs '000)",
                chart: _RevenueBarChart(t: t),
              );

              if (isWide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: attendanceChart),
                    const SizedBox(width: 18),
                    Expanded(child: revenueChart),
                  ],
                );
              }
              return Column(
                children: [
                  attendanceChart,
                  const SizedBox(height: 18),
                  revenueChart,
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _AttendanceBarChart extends StatelessWidget {
  final AppTokens t;
  const _AttendanceBarChart({required this.t});

  static const present = [1200, 1190, 1210, 1180, 1225, 1195, 1208, 1176, 1215, 1202];
  static const absent = [52, 60, 48, 70, 42, 58, 52, 74, 45, 54];
  static const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri'];

  @override
  Widget build(BuildContext context) {
    return BarChart(
      BarChartData(
        maxY: 1400,
        gridData: FlGridData(
          drawVerticalLine: false,
          horizontalInterval: 200,
          getDrawingHorizontalLine: (_) => FlLine(color: t.border, strokeWidth: 1),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 40,
              interval: 200,
              getTitlesWidget: (v, _) => Text(v.toInt().toString(),
                  style: TextStyle(fontSize: 10, color: t.gray)),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (v, _) => Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(days[v.toInt()],
                    style: TextStyle(fontSize: 10.5, color: t.gray)),
              ),
            ),
          ),
        ),
        barGroups: List.generate(days.length, (i) {
          return BarChartGroupData(
            x: i,
            barRods: [
              BarChartRodData(
                toY: (present[i] + absent[i]).toDouble(),
                width: 22,
                borderRadius: BorderRadius.circular(4),
                rodStackItems: [
                  BarChartRodStackItem(0, present[i].toDouble(), t.royal),
                  BarChartRodStackItem(
                      present[i].toDouble(), (present[i] + absent[i]).toDouble(), t.amber),
                ],
              ),
            ],
          );
        }),
      ),
    );
  }
}

class _RevenueBarChart extends StatelessWidget {
  final AppTokens t;
  const _RevenueBarChart({required this.t});

  static const months = ['Sep', 'Oct', 'Nov', 'Dec', 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun'];
  static const revenue = [610, 700, 670, 730, 790, 760, 830, 780, 870, 830];

  @override
  Widget build(BuildContext context) {
    return BarChart(
      BarChartData(
        maxY: 900,
        gridData: FlGridData(
          drawVerticalLine: false,
          horizontalInterval: 100,
          getDrawingHorizontalLine: (_) => FlLine(color: t.border, strokeWidth: 1),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 40,
              interval: 100,
              getTitlesWidget: (v, _) => Text(v.toInt().toString(),
                  style: TextStyle(fontSize: 10, color: t.gray)),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (v, _) => Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(months[v.toInt()],
                    style: TextStyle(fontSize: 10.5, color: t.gray)),
              ),
            ),
          ),
        ),
        barGroups: List.generate(months.length, (i) {
          return BarChartGroupData(
            x: i,
            barRods: [
              BarChartRodData(
                toY: revenue[i].toDouble(),
                width: 18,
                borderRadius: BorderRadius.circular(5),
                color: t.royal,
              ),
            ],
          );
        }),
      ),
    );
  }
}