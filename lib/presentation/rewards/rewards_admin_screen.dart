import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../bloc/rewards/rewards_admin_repo.dart';
import '../../bloc/rewards/rewards_list_cubit.dart';
import '../../bloc/rewards/rewards_stats_cubit.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../models/admin_rewards_models.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/list_toolbar.dart';
import '../../widgets/pagination_bar.dart';
import '../../widgets/responsive_layout.dart';
import '../../widgets/stat_card.dart';
import '../../widgets/status_badge.dart';
import 'widgets/rewards_dialogs.dart';

/// Wala Rewards: monitor driver streaks, scratch cards and the coin ledger,
/// and process Wala Wallet payouts.
class RewardsAdminScreen extends StatefulWidget {
  const RewardsAdminScreen({super.key});

  @override
  State<RewardsAdminScreen> createState() => _RewardsAdminScreenState();
}

class _RewardsAdminScreenState extends State<RewardsAdminScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 4, vsync: this);

  // Each tab's list is owned by this page (created on open, closed on leave).
  late final RewardsListCubit<AdminWalletTx> _payouts;
  late final RewardsListCubit<AdminDriverStreak> _streaks;
  late final RewardsListCubit<AdminScratchCard> _cards;
  late final RewardsListCubit<AdminWalletTx> _ledger;

  @override
  void initState() {
    super.initState();
    final repo = context.read<RewardsAdminRepo>();
    _payouts = RewardsListCubit<AdminWalletTx>(
      fetch: ({filter, search, required page, required limit}) =>
          repo.getRedemptions(status: filter, search: search, page: page, limit: limit),
    )..load(filter: 'PENDING');
    _streaks = RewardsListCubit<AdminDriverStreak>(
      fetch: ({filter, search, required page, required limit}) => repo.getStreaks(
          minStreak: filter == null ? null : int.tryParse(filter), search: search, page: page, limit: limit),
    )..load();
    _cards = RewardsListCubit<AdminScratchCard>(
      fetch: ({filter, search, required page, required limit}) =>
          repo.getScratchCards(status: filter, search: search, page: page, limit: limit),
    )..load();
    _ledger = RewardsListCubit<AdminWalletTx>(
      fetch: ({filter, search, required page, required limit}) =>
          repo.getTransactions(type: filter, search: search, page: page, limit: limit),
    )..load();
    context.read<RewardsStatsCubit>().load();
  }

  @override
  void dispose() {
    _tabs.dispose();
    _payouts.close();
    _streaks.close();
    _cards.close();
    _ledger.close();
    super.dispose();
  }

  /// Refresh numbers after any write.
  void _refreshAll() {
    context.read<RewardsStatsCubit>().load();
    _payouts.refresh();
    _ledger.refresh();
    _cards.refresh();
  }

  void _openDriver(String userId) => showDriverRewardsDialog(context, userId, onChanged: _refreshAll);

  @override
  Widget build(BuildContext context) {
    return NestedScrollView(
      headerSliverBuilder: (context, _) => [
        SliverToBoxAdapter(
          child: _Header(
            onRefresh: _refreshAll,
            onReviewPayouts: () {
              _tabs.animateTo(0);
              if (_payouts.filter != 'PENDING') _payouts.setFilter('PENDING');
            },
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: BlocBuilder<RewardsStatsCubit, RewardsStatsState>(
              buildWhen: (a, b) => a.stats != b.stats,
              builder: (context, state) {
                final s = state.stats;
                return TabBar(
                  controller: _tabs,
                  isScrollable: true,
                  tabAlignment: TabAlignment.start,
                  labelColor: AppColors.primary,
                  unselectedLabelColor: AppColors.textMuted,
                  indicatorColor: AppColors.primary,
                  indicatorWeight: 3,
                  dividerColor: AppColors.lightBorder,
                  labelStyle: const TextStyle(fontWeight: FontWeight.w700),
                  tabs: [
                    _tab(Icons.payments_outlined, 'Payouts', s?.pendingPayoutCount, AppColors.warning),
                    _tab(Icons.local_fire_department_outlined, 'Streaks', s?.activeStreakDrivers, null),
                    _tab(Icons.card_giftcard_outlined, 'Scratch Cards', s?.cardsUnscratched, null),
                    _tab(Icons.receipt_long_outlined, 'Ledger', null, null),
                  ],
                );
              },
            ),
          ),
        ),
      ],
      body: TabBarView(
        controller: _tabs,
        children: [
          _PayoutsTab(cubit: _payouts, onChanged: _refreshAll, onUserTap: _openDriver),
          _StreaksTab(cubit: _streaks, onUserTap: _openDriver),
          _CardsTab(cubit: _cards, onUserTap: _openDriver),
          _LedgerTab(cubit: _ledger, onChanged: _refreshAll, onUserTap: _openDriver),
        ],
      ),
    );
  }

  /// Tab with an optional count pill (highlighted when [alert] is set).
  Widget _tab(IconData icon, String label, int? count, Color? alert) => Tab(
        height: 52,
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 18),
          const SizedBox(width: 8),
          Text(label),
          if (count != null && count > 0) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: alert ?? AppColors.lightDivider,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                count > 99 ? '99+' : '$count',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: alert != null ? Colors.white : AppColors.textMuted,
                ),
              ),
            ),
          ],
        ]),
      );
}

// ================================================================ header

class _Header extends StatefulWidget {
  final VoidCallback onRefresh;
  final VoidCallback onReviewPayouts;
  const _Header({required this.onRefresh, required this.onReviewPayouts});

  @override
  State<_Header> createState() => _HeaderState();
}

class _HeaderState extends State<_Header> {
  final _showInsights = ValueNotifier<bool>(false);

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: _showInsights,
    builder: (context, _, _) => _buildContent(context),
  );

  Widget _buildContent(BuildContext context) {
    return BlocBuilder<RewardsStatsCubit, RewardsStatsState>(
      builder: (context, state) {
        final s = state.stats;
        final mobile = ResponsiveLayout.isMobile(context);
        final cols = ResponsiveLayout.isDesktop(context) ? 4 : (mobile ? 1 : 2);
        return Padding(
          padding: EdgeInsets.fromLTRB(mobile ? 16 : 24, 24, mobile ? 16 : 24, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Title row
              Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Wala Rewards', style: AppTextStyles.h2),
                    const SizedBox(height: 2),
                    Text('Driver streak rewards and wallet payouts · 1,000 coins = ₹100',
                        style: AppTextStyles.subtitle),
                  ]),
                ),
                OutlinedButton.icon(
                  onPressed: state.loading ? null : widget.onRefresh,
                  icon: state.loading
                      ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.refresh, size: 16),
                  label: Text(mobile ? '' : 'Refresh'),
                ),
              ]),
              if (state.error != null) ...[
                const SizedBox(height: 12),
                _Banner(
                  color: AppColors.error,
                  bg: AppColors.errorBg,
                  icon: Icons.error_outline,
                  title: 'Couldn\'t load the latest numbers',
                  message: state.error!,
                  actionLabel: 'Try again',
                  onAction: widget.onRefresh,
                ),
              ],
              const SizedBox(height: 16),

              if (s == null && state.loading)
                _loadingCards(cols)
              else if (s != null) ...[
                // 1. What needs doing right now
                if (s.pendingPayoutCount > 0)
                  _Banner(
                    color: AppColors.warning,
                    bg: AppColors.warningBg,
                    icon: Icons.notifications_active_outlined,
                    title: '${s.pendingPayoutCount} payout${s.pendingPayoutCount == 1 ? '' : 's'} waiting · '
                        '${formatRupees(s.pendingPayoutRupees)}',
                    message: 'Send the money by UPI, then mark each one as paid with its UTR.',
                    actionLabel: 'Review payouts',
                    onAction: widget.onReviewPayouts,
                  )
                else
                  const _Banner(
                    color: AppColors.success,
                    bg: AppColors.successBg,
                    icon: Icons.check_circle_outline,
                    title: 'All caught up',
                    message: 'No payouts are waiting right now.',
                  ),
                const SizedBox(height: 16),

                // 2. The four numbers that matter
                GridView.count(
                  crossAxisCount: cols,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 16,
                  crossAxisSpacing: 16,
                  childAspectRatio: cols == 1 ? 3.4 : 2.2,
                  children: [
                    StatCard(
                      title: 'Owed to drivers',
                      value: formatRupees(s.outstandingRupees),
                      subtitle: '${formatCoins(s.coinsOutstanding)} coins in wallets',
                      icon: Icons.account_balance_wallet_outlined,
                      iconColor: AppColors.primary,
                      iconBgColor: AppColors.primarySoft,
                    ),
                    StatCard(
                      title: 'Paid out',
                      value: formatRupees(s.paidPayoutRupees),
                      subtitle: '${s.paidPayoutCount} payouts'
                          '${s.failedPayoutCount > 0 ? ' · ${s.failedPayoutCount} failed' : ''}',
                      icon: Icons.check_circle_outline,
                      iconColor: AppColors.success,
                      iconBgColor: AppColors.successBg,
                    ),
                    StatCard(
                      title: 'Drivers on a streak',
                      value: '${s.activeStreakDrivers}',
                      subtitle: '${s.cyclesCompletedToday} finished today\'s Up & Down',
                      icon: Icons.local_fire_department_outlined,
                      iconColor: const Color(0xFFEA580C),
                      iconBgColor: const Color(0xFFFFF7ED),
                    ),
                    StatCard(
                      title: 'Scratch cards won',
                      value: '${s.cardsTotal}',
                      subtitle: '${s.cardsUnscratched} not scratched yet',
                      icon: Icons.card_giftcard_outlined,
                      iconColor: const Color(0xFFDB2777),
                      iconBgColor: const Color(0xFFFDF2F8),
                    ),
                  ],
                ),

                // 3. Details on demand
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: () => _showInsights.value = !_showInsights.value,
                  icon: Icon(_showInsights.value ? Icons.expand_less : Icons.expand_more),
                  label: Text(_showInsights.value ? 'Hide insights' : 'More insights (trends, coin tiers, totals)'),
                ),
                AnimatedSize(
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeOut,
                  alignment: Alignment.topCenter,
                  child: !_showInsights.value
                      ? const SizedBox(width: double.infinity)
                      : Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Column(children: [
                            Wrap(spacing: 12, runSpacing: 12, children: [
                              _pill('Coins issued', formatCoins(s.coinsIssued)),
                              _pill('Coins redeemed', formatCoins(s.coinsRedeemed)),
                              _pill('Refunded', formatCoins(s.coinsRefunded)),
                              _pill('Admin adjustments', formatCoins(s.coinsAdjusted)),
                              _pill('On unscratched cards', formatCoins(s.lockedInUnscratchedCards)),
                              _pill('About to win (Day 4)', '${s.driversOnFinalDay} drivers'),
                            ]),
                            const SizedBox(height: 16),
                            if (mobile) ...[
                              _DailyChart(points: s.daily),
                              const SizedBox(height: 16),
                              SizedBox(height: 140, child: _TierCard(tiers: s.tierDistribution)),
                            ] else
                              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Expanded(flex: 3, child: _DailyChart(points: s.daily)),
                                const SizedBox(width: 16),
                                Expanded(child: SizedBox(height: 240, child: _TierCard(tiers: s.tierDistribution))),
                              ]),
                          ]),
                        ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _pill(String label, String value) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.lightCard,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.lightBorder),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Text(label, style: AppTextStyles.caption),
          const SizedBox(height: 2),
          Text(value, style: AppTextStyles.bodyBold),
        ]),
      );

  Widget _loadingCards(int cols) => GridView.count(
        crossAxisCount: cols,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 16,
        crossAxisSpacing: 16,
        childAspectRatio: cols == 1 ? 3.4 : 2.2,
        children: List.generate(
          4,
          (_) => Container(
            decoration: BoxDecoration(color: AppColors.lightDivider, borderRadius: BorderRadius.circular(16)),
          ),
        ),
      );

  @override
  void dispose() {
    _showInsights.dispose();
    super.dispose();
  }
}

/// Full-width message strip with an optional action.
class _Banner extends StatelessWidget {
  final Color color;
  final Color bg;
  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _Banner({
    required this.color,
    required this.bg,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final mobile = ResponsiveLayout.isMobile(context);
    final action = actionLabel == null
        ? null
        : FilledButton(
            style: FilledButton.styleFrom(backgroundColor: color, foregroundColor: Colors.white),
            onPressed: onAction,
            child: Text(actionLabel!),
          );
    final text = Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      Text(title, style: AppTextStyles.bodyBold.copyWith(color: AppColors.textDark)),
      const SizedBox(height: 2),
      Text(message, style: AppTextStyles.caption),
    ]);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: .35)),
      ),
      child: mobile
          ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [Icon(icon, color: color), const SizedBox(width: 12), Expanded(child: text)]),
              if (action != null) ...[const SizedBox(height: 12), SizedBox(width: double.infinity, child: action)],
            ])
          : Row(children: [
              Icon(icon, color: color, size: 28),
              const SizedBox(width: 14),
              Expanded(child: text),
              ?action,
            ]),
    );
  }
}
class _TierCard extends StatelessWidget {
  final Map<String, int> tiers;
  const _TierCard({required this.tiers});

  @override
  Widget build(BuildContext context) {
    final total = tiers.values.fold<int>(0, (a, b) => a + b);
    const expected = {'10-49': 80, '50-80': 15, '81-150': 5};
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.lightCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.lightBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Coin tiers (actual vs target)', style: AppTextStyles.caption),
          const SizedBox(height: 8),
          for (final e in expected.entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(children: [
                SizedBox(width: 56, child: Text(e.key, style: AppTextStyles.caption)),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: total == 0 ? 0 : (tiers[e.key] ?? 0) / total,
                      minHeight: 6,
                      backgroundColor: AppColors.lightDivider,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${total == 0 ? 0 : ((tiers[e.key] ?? 0) * 100 / total).round()}% / ${e.value}%',
                  style: AppTextStyles.caption,
                ),
              ]),
            ),
        ],
      ),
    );
  }
}

class _DailyChart extends StatelessWidget {
  final List<RewardsDailyPoint> points;
  const _DailyChart({required this.points});

  @override
  Widget build(BuildContext context) {
    final maxY = points.fold<int>(0, (m, p) => [m, p.coinsIssued, p.coinsRedeemed].reduce((a, b) => a > b ? a : b));
    return Container(
      height: 240,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      decoration: BoxDecoration(
        color: AppColors.lightCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.lightBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Text('Last 30 days', style: AppTextStyles.bodyBold),
            const Spacer(),
            _legend(AppColors.primary, 'Coins issued'),
            const SizedBox(width: 12),
            _legend(AppColors.warning, 'Coins redeemed'),
          ]),
          const SizedBox(height: 12),
          Expanded(
            child: BarChart(
              BarChartData(
                maxY: maxY == 0 ? 10 : maxY * 1.15,
                gridData: const FlGridData(drawVerticalLine: false),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(),
                  rightTitles: const AxisTitles(),
                  leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 44)),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (v, _) {
                        final i = v.toInt();
                        if (i < 0 || i >= points.length || i % 5 != 0) return const SizedBox.shrink();
                        return Text(points[i].date.substring(5), style: AppTextStyles.caption);
                      },
                    ),
                  ),
                ),
                barTouchData: BarTouchData(
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipItem: (group, _, rod, rodIndex) {
                      final p = points[group.x];
                      return BarTooltipItem(
                        '${p.date}\n${rodIndex == 0 ? 'Issued' : 'Redeemed'}: ${formatCoins(rod.toY.toInt())}'
                        '${rodIndex == 0 ? '\nCards: ${p.cardsIssued}' : ''}',
                        const TextStyle(color: Colors.white, fontSize: 12),
                      );
                    },
                  ),
                ),
                barGroups: [
                  for (var i = 0; i < points.length; i++)
                    BarChartGroupData(x: i, barsSpace: 2, barRods: [
                      BarChartRodData(toY: points[i].coinsIssued.toDouble(), color: AppColors.primary, width: 5),
                      BarChartRodData(toY: points[i].coinsRedeemed.toDouble(), color: AppColors.warning, width: 5),
                    ]),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _legend(Color c, String label) => Row(children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(2))),
        const SizedBox(width: 4),
        Text(label, style: AppTextStyles.caption),
      ]);
}

// ================================================================ shared list scaffold

class _ListScaffold<T> extends StatelessWidget {
  final RewardsListCubit<T> cubit;
  final Widget filters;
  final String searchHint;
  final String itemLabel;
  final String emptyTitle;
  final String emptyMessage;
  final IconData emptyIcon;
  final Widget Function(BuildContext, T) itemBuilder;
  final Widget? action;
  final String Function(String? filter)? emptyTitleFor;
  final String Function(String? filter)? emptyMessageFor;
  final IconData Function(String? filter)? emptyIconFor;

  const _ListScaffold({
    required this.cubit,
    required this.filters,
    required this.searchHint,
    required this.itemLabel,
    required this.emptyTitle,
    required this.emptyMessage,
    required this.emptyIcon,
    required this.itemBuilder,
    this.action,
    this.emptyTitleFor,
    this.emptyMessageFor,
    this.emptyIconFor,
  });

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<RewardsListCubit<T>, RewardsListState<T>>(
      bloc: cubit,
      builder: (context, state) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
          child: Column(
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SizedBox(
                    width: 320,
                    child: SearchField(
                      initialValue: cubit.search ?? '',
                      hintText: searchHint,
                      onSearch: cubit.setSearch,
                    ),
                  ),
                  filters,
                  ?action,
                ],
              ),
              const SizedBox(height: 12),
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.lightCard,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.lightBorder),
                  ),
                  child: state.loading
                      ? ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: 5,
                          separatorBuilder: (_, _) => const SizedBox(height: 12),
                          itemBuilder: (_, _) => Container(
                            height: 56,
                            decoration: BoxDecoration(
                              color: AppColors.lightDivider,
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        )
                      : state.items.isEmpty
                          ? EmptyState(
                              title: state.error != null
                                  ? 'Could not load'
                                  : (emptyTitleFor?.call(cubit.filter) ?? emptyTitle),
                              message: state.error ?? (emptyMessageFor?.call(cubit.filter) ?? emptyMessage),
                              icon: state.error != null
                                  ? Icons.cloud_off_outlined
                                  : (emptyIconFor?.call(cubit.filter) ?? emptyIcon),
                              onRetry: cubit.refresh,
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                              itemCount: state.items.length,
                              separatorBuilder: (_, _) => const Divider(height: 1),
                              itemBuilder: (context, i) => itemBuilder(context, state.items[i]),
                            ),
                ),
              ),
              if (state.loaded)
                PagedFooter(
                  info: state.pageInfo,
                  refreshing: state.refreshing,
                  error: state.items.isEmpty ? null : state.error,
                  itemLabel: itemLabel,
                  onPageChanged: cubit.goToPage,
                  onLimitChanged: cubit.setPageSize,
                  onRetry: cubit.refresh,
                ),
            ],
          ),
        );
      },
    );
  }
}

Widget _chips(String? selected, Map<String?, String> options, ValueChanged<String?> onSelected) => Wrap(
      spacing: 8,
      children: [
        for (final e in options.entries)
          ChoiceChip(
            label: Text(e.value),
            selected: selected == e.key,
            onSelected: (_) => onSelected(e.key),
          ),
      ],
    );

Widget _userCell(RewardsUser? u, String userId, ValueChanged<String> onTap) => InkWell(
      onTap: () => onTap(userId),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Text(u?.displayName ?? userId,
            style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.primary)),
        if (u != null) Text(u.phone, style: AppTextStyles.caption),
      ]),
    );

// ================================================================ payouts

class _PayoutsTab extends StatelessWidget {
  final RewardsListCubit<AdminWalletTx> cubit;
  final VoidCallback onChanged;
  final ValueChanged<String> onUserTap;
  const _PayoutsTab({required this.cubit, required this.onChanged, required this.onUserTap});

  @override
  Widget build(BuildContext context) {
    return _ListScaffold<AdminWalletTx>(
      cubit: cubit,
      searchHint: 'Search driver, phone, UPI ID or UTR',
      itemLabel: 'payouts',
      emptyTitle: 'No payouts here',
      emptyMessage: 'Redemption requests from drivers appear here.',
      emptyIcon: Icons.payments_outlined,
      emptyTitleFor: (f) => f == 'PENDING' ? 'All caught up 🎉' : 'No payouts here',
      emptyMessageFor: (f) => f == 'PENDING'
          ? 'There are no payouts waiting. New requests from drivers show up here.'
          : 'Nothing matches these filters.',
      emptyIconFor: (f) => f == 'PENDING' ? Icons.task_alt : Icons.payments_outlined,
      filters: BlocBuilder<RewardsListCubit<AdminWalletTx>, RewardsListState<AdminWalletTx>>(
        bloc: cubit,
        builder: (_, _) => _chips(
          cubit.filter,
          const {'PENDING': 'Pending', 'PAID': 'Paid', 'FAILED': 'Failed', null: 'All'},
          cubit.setFilter,
        ),
      ),
      itemBuilder: (context, tx) => _PayoutCard(
        tx: tx,
        onUserTap: onUserTap,
        onMarkPaid: () async {
          final r = await showMarkPaidDialog(context, tx);
          if (r != null && context.mounted) {
            showActionSnack(context, r);
            onChanged();
          }
        },
        onMarkFailed: () async {
          final r = await confirmMarkFailed(context, tx);
          if (r != null && context.mounted) {
            showActionSnack(context, r);
            if (r.ok) onChanged();
          }
        },
      ),
    );
  }
}

/// One payout: who, how much, where to send it, and the next step.
class _PayoutCard extends StatelessWidget {
  final AdminWalletTx tx;
  final ValueChanged<String> onUserTap;
  final VoidCallback onMarkPaid;
  final VoidCallback onMarkFailed;

  const _PayoutCard({
    required this.tx,
    required this.onUserTap,
    required this.onMarkPaid,
    required this.onMarkFailed,
  });

  @override
  Widget build(BuildContext context) {
    final mobile = ResponsiveLayout.isMobile(context);
    final name = tx.user?.displayName ?? 'Unknown driver';
    final initials = name.trim().split(RegExp(r'\s+')).take(2).map((w) => w.isEmpty ? '' : w[0]).join().toUpperCase();
    final waitingFor = DateTime.now().difference(tx.timestamp);

    final who = InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => onUserTap(tx.userId),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        CircleAvatar(
          radius: 20,
          backgroundColor: AppColors.primarySoft,
          child: Text(initials, style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800)),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text(name, style: AppTextStyles.bodyBold, overflow: TextOverflow.ellipsis),
            Text(
              tx.isPendingPayout ? 'Requested ${_ago(waitingFor)}' : 'Requested ${formatDateTime(tx.timestamp)}',
              style: AppTextStyles.caption.copyWith(
                color: tx.isPendingPayout && waitingFor.inDays >= 2 ? AppColors.error : null,
              ),
            ),
          ]),
        ),
      ]),
    );

    final amount = Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      Text(formatRupees(tx.rupeeEquivalent.abs()),
          style: AppTextStyles.h3.copyWith(fontWeight: FontWeight.w800)),
      Text('${formatCoins(tx.coinsDelta.abs())} coins', style: AppTextStyles.caption),
    ]);

    final upi = Container(
      padding: const EdgeInsets.only(left: 12, right: 4),
      decoration: BoxDecoration(
        color: AppColors.lightBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.lightBorder),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.account_balance_outlined, size: 16, color: AppColors.textMuted),
        const SizedBox(width: 8),
        Flexible(child: SelectableText(tx.payoutUpiId ?? '-', style: AppTextStyles.body)),
        IconButton(
          tooltip: 'Copy UPI ID',
          iconSize: 16,
          icon: const Icon(Icons.copy_rounded),
          onPressed: tx.payoutUpiId == null
              ? null
              : () {
                  Clipboard.setData(ClipboardData(text: tx.payoutUpiId!));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('UPI ID copied'), duration: Duration(seconds: 1)),
                  );
                },
        ),
      ]),
    );

    final Widget trailing = tx.isPendingPayout
        ? Wrap(spacing: 8, runSpacing: 8, children: [
            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: AppColors.success),
              icon: const Icon(Icons.check, size: 16),
              label: const Text('Mark paid'),
              onPressed: onMarkPaid,
            ),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: AppColors.error),
              onPressed: onMarkFailed,
              child: const Text('Payment failed'),
            ),
          ])
        : Column(crossAxisAlignment: CrossAxisAlignment.end, mainAxisSize: MainAxisSize.min, children: [
            StatusBadge(status: tx.payoutStatus ?? '-'),
            const SizedBox(height: 4),
            if (tx.payoutReference != null) SelectableText('UTR ${tx.payoutReference}', style: AppTextStyles.caption),
            Text(formatDateTime(tx.payoutProcessedAt), style: AppTextStyles.caption),
            if (tx.adminNote != null)
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 220),
                child: Text(tx.adminNote!,
                    style: AppTextStyles.caption, maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.end),
              ),
          ]);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
      child: mobile
          ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [Expanded(child: who), amount]),
              const SizedBox(height: 10),
              upi,
              const SizedBox(height: 10),
              trailing,
            ])
          : Row(children: [
              Expanded(flex: 3, child: Align(alignment: Alignment.centerLeft, child: who)),
              Expanded(flex: 2, child: amount),
              Expanded(flex: 3, child: Align(alignment: Alignment.centerLeft, child: upi)),
              const SizedBox(width: 12),
              trailing,
            ]),
    );
  }

  static String _ago(Duration d) {
    if (d.inMinutes < 1) return 'just now';
    if (d.inHours < 1) return '${d.inMinutes} min ago';
    if (d.inDays < 1) return '${d.inHours} h ago';
    return '${d.inDays} day${d.inDays == 1 ? '' : 's'} ago';
  }
}
// ================================================================ streaks

class _StreaksTab extends StatelessWidget {
  final RewardsListCubit<AdminDriverStreak> cubit;
  final ValueChanged<String> onUserTap;
  const _StreaksTab({required this.cubit, required this.onUserTap});

  @override
  Widget build(BuildContext context) {
    return _ListScaffold<AdminDriverStreak>(
      cubit: cubit,
      searchHint: 'Search driver name or phone',
      itemLabel: 'drivers',
      emptyTitle: 'No streaks yet',
      emptyMessage: 'Drivers appear here after their first rewarded trip.',
      emptyIcon: Icons.local_fire_department_outlined,
      filters: BlocBuilder<RewardsListCubit<AdminDriverStreak>, RewardsListState<AdminDriverStreak>>(
        bloc: cubit,
        builder: (_, _) => _chips(
          cubit.filter,
          const {null: 'All', '1': 'Active (1+)', '3': 'Day 3+', '4': 'Day 4 (about to win)'},
          cubit.setFilter,
        ),
      ),
      itemBuilder: (context, s) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Wrap(spacing: 24, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
          SizedBox(width: 200, child: _userCell(s.user, s.userId, onUserTap)),
          Row(mainAxisSize: MainAxisSize.min, children: [
            for (var i = 0; i < s.target; i++)
              Container(
                margin: const EdgeInsets.only(right: 4),
                width: 26,
                height: 26,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: i < s.currentStreak ? AppColors.brand : AppColors.lightDivider,
                ),
                child: i < s.currentStreak
                    ? const Icon(Icons.check, size: 14)
                    : Text(i == s.target - 1 ? '🎁' : '${i + 1}', style: AppTextStyles.caption),
              ),
            const SizedBox(width: 8),
            Text('${s.currentStreak}/${s.target}', style: AppTextStyles.bodyBold),
          ]),
          _legChip('Up', s.todayUpCompleted),
          _legChip('Down', s.todayDownCompleted),
          Text('Last activity ${s.lastUpdatedDate ?? '-'}', style: AppTextStyles.caption),
        ]),
      ),
    );
  }

  Widget _legChip(String label, bool done) => Chip(
        visualDensity: VisualDensity.compact,
        avatar: Icon(done ? Icons.check_circle : Icons.radio_button_unchecked,
            size: 16, color: done ? AppColors.success : AppColors.textMuted),
        label: Text('Today $label'),
        backgroundColor: done ? AppColors.successBg : AppColors.lightBg,
      );
}

// ================================================================ cards

class _CardsTab extends StatelessWidget {
  final RewardsListCubit<AdminScratchCard> cubit;
  final ValueChanged<String> onUserTap;
  const _CardsTab({required this.cubit, required this.onUserTap});

  @override
  Widget build(BuildContext context) {
    return _ListScaffold<AdminScratchCard>(
      cubit: cubit,
      searchHint: 'Search driver name or phone',
      itemLabel: 'cards',
      emptyTitle: 'No scratch cards yet',
      emptyMessage: 'A card is issued when a driver completes a 5-day streak.',
      emptyIcon: Icons.card_giftcard_outlined,
      filters: BlocBuilder<RewardsListCubit<AdminScratchCard>, RewardsListState<AdminScratchCard>>(
        bloc: cubit,
        builder: (_, _) => _chips(
          cubit.filter,
          const {null: 'All', 'UNSCRATCHED': 'Unscratched', 'SCRATCHED': 'Scratched'},
          cubit.setFilter,
        ),
      ),
      itemBuilder: (context, c) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Wrap(spacing: 24, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
          SizedBox(width: 200, child: _userCell(c.user, c.userId, onUserTap)),
          SizedBox(
            width: 130,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${c.coinAmount} coins', style: AppTextStyles.bodyBold),
              Text(formatRupees(coinsToRupees(c.coinAmount)), style: AppTextStyles.caption),
            ]),
          ),
          StatusBadge(status: c.isScratched ? 'SCRATCHED' : 'UNSCRATCHED'),
          Text('Issued ${formatDateTime(c.createdAt)}', style: AppTextStyles.caption),
          if (c.scratchedAt != null) Text('Scratched ${formatDateTime(c.scratchedAt)}', style: AppTextStyles.caption),
          if (c.sourceRideId != null) SelectableText('Ride ${c.sourceRideId}', style: AppTextStyles.caption),
        ]),
      ),
    );
  }
}

// ================================================================ ledger

class _LedgerTab extends StatelessWidget {
  final RewardsListCubit<AdminWalletTx> cubit;
  final VoidCallback onChanged;
  final ValueChanged<String> onUserTap;
  const _LedgerTab({required this.cubit, required this.onChanged, required this.onUserTap});

  @override
  Widget build(BuildContext context) {
    return _ListScaffold<AdminWalletTx>(
      cubit: cubit,
      searchHint: 'Search driver name or phone',
      itemLabel: 'transactions',
      emptyTitle: 'No transactions',
      emptyMessage: 'Coin credits, redemptions, refunds and adjustments appear here.',
      emptyIcon: Icons.receipt_long_outlined,
      filters: BlocBuilder<RewardsListCubit<AdminWalletTx>, RewardsListState<AdminWalletTx>>(
        bloc: cubit,
        builder: (_, _) => _chips(
          cubit.filter,
          const {
            null: 'All',
            'STREAK_REWARD': 'Rewards',
            'REDEMPTION': 'Redemptions',
            'REDEMPTION_REFUND': 'Refunds',
            'ADMIN_ADJUSTMENT': 'Adjustments',
          },
          cubit.setFilter,
        ),
      ),
      action: FilledButton.icon(
        icon: const Icon(Icons.tune, size: 16),
        label: const Text('Adjust coins'),
        onPressed: () async {
          final r = await showAdjustCoinsDialog(context);
          if (r != null && context.mounted) {
            showActionSnack(context, r);
            onChanged();
          }
        },
      ),
      itemBuilder: (context, tx) => LedgerRow(tx: tx, onUserTap: onUserTap),
    );
  }
}
