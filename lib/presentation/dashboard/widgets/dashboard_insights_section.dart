import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../bloc/dashboard/dashboard_insights_cubit.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../models/admin_extra_models.dart';
import '../../../widgets/responsive_layout.dart';

/// Charts (rides & bookings, new users, car vs bike) + recent activity.
class DashboardInsightsSection extends StatelessWidget {
  const DashboardInsightsSection({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DashboardInsightsCubit, DashboardInsightsState>(
      builder: (context, state) {
        final isDesktop = ResponsiveLayout.isDesktop(context);
        final charts = state.charts;
        void retry() => context.read<DashboardInsightsCubit>().load();

        Widget chartBody(Widget Function(DashboardCharts c) build, bool Function(DashboardCharts c) empty) {
          if (state.loading && charts == null) return const _Loading();
          if (charts == null) {
            return _Message(
              icon: Icons.cloud_off_rounded,
              text: state.error ?? 'Could not load charts.',
              onRetry: retry,
            );
          }
          if (empty(charts)) {
            return const _Message(icon: Icons.insights_outlined, text: 'No data yet');
          }
          return build(charts);
        }

        final ridesCard = _Panel(
          title: 'Rides & bookings',
          subtitle: 'Last 6 months',
          legend: const [
            _LegendDot(color: AppColors.primaryDark, label: 'Rides'),
            _LegendDot(color: AppColors.info, label: 'Bookings'),
          ],
          child: chartBody(
            (c) => _RidesLineChart(points: c.rideTrends),
            (c) => c.rideTrends.every((p) => p.value == 0 && p.secondary == 0),
          ),
        );
        final usersCard = _Panel(
          title: 'New users',
          subtitle: 'Sign-ups per month',
          child: chartBody(
            (c) => _UsersBarChart(points: c.userGrowth),
            (c) => c.userGrowth.every((p) => p.value == 0),
          ),
        );
        final modeCard = _Panel(
          title: 'Car vs bike',
          subtitle: 'Share of rides',
          child: chartBody(
            (c) => _ModeDonut(points: c.modeDistribution),
            (c) => c.modeDistribution.fold<double>(0, (s, p) => s + p.value) == 0,
          ),
        );
        final activityCard = _ActivityPanel(state: state, onRetry: retry);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text('Insights', style: AppTextStyles.h3)),
                if (state.loading && charts != null)
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (isDesktop) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 3, child: ridesCard),
                  const SizedBox(width: 16),
                  Expanded(flex: 2, child: modeCard),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 3, child: usersCard),
                  const SizedBox(width: 16),
                  Expanded(flex: 2, child: activityCard),
                ],
              ),
            ] else ...[
              ridesCard,
              const SizedBox(height: 16),
              usersCard,
              const SizedBox(height: 16),
              modeCard,
              const SizedBox(height: 16),
              activityCard,
            ],
          ],
        );
      },
    );
  }
}

// ----------------------------------------------------------------------------
// Panels & states
// ----------------------------------------------------------------------------

class _Panel extends StatelessWidget {
  final String title;
  final String subtitle;
  final List<Widget> legend;
  final Widget child;

  const _Panel({
    required this.title,
    required this.subtitle,
    required this.child,
    this.legend = const [],
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.lightCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.lightBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppTextStyles.bodyBold),
                    Text(subtitle, style: AppTextStyles.caption),
                  ],
                ),
              ),
              Wrap(spacing: 12, children: legend),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(height: 220, child: child),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(label, style: AppTextStyles.caption),
      ],
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.lightDivider,
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Center(
        child: SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(strokeWidth: 2.5, color: AppColors.primary),
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  final IconData icon;
  final String text;
  final VoidCallback? onRetry;

  const _Message({required this.icon, required this.text, this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 32, color: AppColors.textLightMuted),
          const SizedBox(height: 8),
          Text(text, textAlign: TextAlign.center, style: AppTextStyles.caption),
          if (onRetry != null) ...[
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Retry'),
              style: TextButton.styleFrom(foregroundColor: AppColors.primaryDark),
            ),
          ],
        ],
      ),
    );
  }
}

// ----------------------------------------------------------------------------
// Charts
// ----------------------------------------------------------------------------

String _compact(double v) => NumberFormat.compact().format(v);

FlTitlesData _titles(List<ChartPoint> points) => FlTitlesData(
      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      leftTitles: AxisTitles(
        sideTitles: SideTitles(
          showTitles: true,
          reservedSize: 36,
          getTitlesWidget: (v, meta) {
            if (v == meta.max || v == meta.min && v != 0) return const SizedBox.shrink();
            return Text(_compact(v), style: AppTextStyles.caption.copyWith(fontSize: 10));
          },
        ),
      ),
      bottomTitles: AxisTitles(
        sideTitles: SideTitles(
          showTitles: true,
          interval: 1,
          reservedSize: 24,
          getTitlesWidget: (v, meta) {
            final i = v.toInt();
            if (v != i.toDouble() || i < 0 || i >= points.length) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(points[i].label, style: AppTextStyles.caption.copyWith(fontSize: 10)),
            );
          },
        ),
      ),
    );

FlGridData get _grid => FlGridData(
      show: true,
      drawVerticalLine: false,
      getDrawingHorizontalLine: (_) => const FlLine(color: AppColors.lightDivider, strokeWidth: 1),
    );

class _RidesLineChart extends StatelessWidget {
  final List<ChartPoint> points;

  const _RidesLineChart({required this.points});

  LineChartBarData _line(List<FlSpot> spots, Color color) => LineChartBarData(
        spots: spots,
        isCurved: true,
        preventCurveOverShooting: true,
        color: color,
        barWidth: 3,
        dotData: const FlDotData(show: true),
        belowBarData: BarAreaData(show: true, color: color.withValues(alpha: 0.08)),
      );

  @override
  Widget build(BuildContext context) {
    return LineChart(
      LineChartData(
        minY: 0,
        gridData: _grid,
        borderData: FlBorderData(show: false),
        titlesData: _titles(points),
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (_) => AppColors.darkBg,
            getTooltipItems: (spots) => spots
                .map((s) => LineTooltipItem(
                      '${s.barIndex == 0 ? 'Rides' : 'Bookings'}: ${s.y.toInt()}',
                      const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
                    ))
                .toList(),
          ),
        ),
        lineBarsData: [
          _line([for (var i = 0; i < points.length; i++) FlSpot(i.toDouble(), points[i].value)],
              AppColors.primaryDark),
          _line([for (var i = 0; i < points.length; i++) FlSpot(i.toDouble(), points[i].secondary)],
              AppColors.info),
        ],
      ),
    );
  }
}

class _UsersBarChart extends StatelessWidget {
  final List<ChartPoint> points;

  const _UsersBarChart({required this.points});

  @override
  Widget build(BuildContext context) {
    return BarChart(
      BarChartData(
        minY: 0,
        gridData: _grid,
        borderData: FlBorderData(show: false),
        titlesData: _titles(points),
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipColor: (_) => AppColors.darkBg,
            getTooltipItem: (group, _, rod, _) => BarTooltipItem(
              '${rod.toY.toInt()} new users',
              const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
            ),
          ),
        ),
        barGroups: [
          for (var i = 0; i < points.length; i++)
            BarChartGroupData(x: i, barRods: [
              BarChartRodData(
                toY: points[i].value,
                width: 18,
                color: AppColors.success,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
              ),
            ]),
        ],
      ),
    );
  }
}

class _ModeDonut extends StatelessWidget {
  final List<ChartPoint> points;

  const _ModeDonut({required this.points});

  static Color _color(String mode) => mode.toUpperCase() == 'BIKE' ? AppColors.purple : AppColors.primary;

  @override
  Widget build(BuildContext context) {
    final total = points.fold<double>(0, (s, p) => s + p.value);
    return Row(
      children: [
        Expanded(
          child: PieChart(
            PieChartData(
              centerSpaceRadius: 46,
              sectionsSpace: 3,
              sections: points
                  .where((p) => p.value > 0)
                  .map((p) => PieChartSectionData(
                        value: p.value,
                        color: _color(p.label),
                        radius: 34,
                        title: '${(p.value / total * 100).round()}%',
                        titleStyle: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textDark,
                        ),
                      ))
                  .toList(),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: points
              .map((p) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(color: _color(p.label), shape: BoxShape.circle),
                        ),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(p.label.toUpperCase() == 'BIKE' ? 'Bike' : 'Car', style: AppTextStyles.bodyBold),
                            Text('${p.value.toInt()} rides', style: AppTextStyles.caption),
                          ],
                        ),
                      ],
                    ),
                  ))
              .toList(),
        ),
      ],
    );
  }
}

// ----------------------------------------------------------------------------
// Recent activity
// ----------------------------------------------------------------------------

String timeAgo(String? iso) {
  final dt = DateTime.tryParse(iso ?? '')?.toLocal();
  if (dt == null) return '';
  final diff = DateTime.now().difference(dt);
  if (diff.inSeconds < 60) return 'just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
  if (diff.inHours < 24) return '${diff.inHours} h ago';
  if (diff.inDays < 7) return '${diff.inDays} d ago';
  return DateFormat('d MMM').format(dt);
}

class _ActivityPanel extends StatelessWidget {
  final DashboardInsightsState state;
  final VoidCallback onRetry;

  const _ActivityPanel({required this.state, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final a = state.activity;
    Widget body;
    if (state.loading && a == null) {
      body = const SizedBox(height: 200, child: _Loading());
    } else if (a == null) {
      body = SizedBox(
        height: 200,
        child: _Message(
          icon: Icons.cloud_off_rounded,
          text: state.error ?? 'Could not load recent activity.',
          onRetry: onRetry,
        ),
      );
    } else {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Group(
            title: 'Pending driver reviews',
            icon: Icons.verified_user_outlined,
            color: AppColors.warning,
            entries: a.pendingDrivers,
            empty: 'No licences waiting',
            onTap: () => context.go('/drivers'),
          ),
          _Group(
            title: 'Open safety reports',
            icon: Icons.report_gmailerrorred_rounded,
            color: AppColors.error,
            entries: a.openReports,
            empty: 'No open reports',
            onTap: () => context.go('/reports'),
          ),
          _Group(
            title: 'Latest admin actions',
            icon: Icons.history_rounded,
            color: AppColors.info,
            entries: a.recentLogs,
            empty: 'No recent actions',
            onTap: () => context.go('/staff'),
          ),
        ],
      );
    }

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.lightCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.lightBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Recent activity', style: AppTextStyles.bodyBold),
          Text('What needs attention right now', style: AppTextStyles.caption),
          const SizedBox(height: 12),
          body,
        ],
      ),
    );
  }
}

class _Group extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final List<ActivityEntry> entries;
  final String empty;
  final VoidCallback onTap;

  const _Group({
    required this.title,
    required this.icon,
    required this.color,
    required this.entries,
    required this.empty,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Icon(icon, size: 16, color: color),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      title.toUpperCase(),
                      style: AppTextStyles.caption.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                        fontSize: 10.5,
                      ),
                    ),
                  ),
                  if (entries.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${entries.length}',
                        style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w800),
                      ),
                    ),
                  const SizedBox(width: 4),
                  const Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.unselect),
                ],
              ),
            ),
          ),
          if (entries.isEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 22, top: 2),
              child: Text(empty, style: AppTextStyles.caption),
            )
          else
            ...entries.take(4).map(
                  (e) => InkWell(
                    onTap: onTap,
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(22, 6, 4, 6),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(e.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600)),
                                Text(e.subtitle,
                                    maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTextStyles.caption),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(timeAgo(e.createdAt), style: AppTextStyles.caption.copyWith(fontSize: 11)),
                        ],
                      ),
                    ),
                  ),
                ),
        ],
      ),
    );
  }
}
