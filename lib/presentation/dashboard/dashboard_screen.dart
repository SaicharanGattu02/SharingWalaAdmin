import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../bloc/dashboard/dashboard_cubit.dart';
import '../../bloc/dashboard/dashboard_insights_cubit.dart';
import '../../bloc/dashboard/dashboard_state.dart';
import '../../core/theme/app_colors.dart';
import '../../widgets/empty_state.dart';
import 'widgets/dashboard_insights_section.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with WidgetsBindingObserver {
  Timer? timer;
  final auto = ValueNotifier<bool>(true);
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
    _schedule();
  }

  void _schedule() {
    timer?.cancel();
    if (auto.value) {
      timer = Timer.periodic(const Duration(minutes: 1), (_) {
        if (ModalRoute.of(context)?.isCurrent == true &&
            WidgetsBinding.instance.lifecycleState ==
                AppLifecycleState.resumed) {
          context.read<DashboardCubit>().fetchDashboardStats();
        }
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (auto.value &&
        state == AppLifecycleState.resumed &&
        ModalRoute.of(context)?.isCurrent == true) {
      context.read<DashboardCubit>().fetchDashboardStats();
    }
  }

  @override
  void dispose() {
    auto.dispose();
    timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _refresh() async {
    await Future.wait([
      context.read<DashboardCubit>().fetchDashboardStats(),
      context.read<DashboardInsightsCubit>().load(),
    ]);
  }

  @override
  Widget build(
    BuildContext context,
  ) => ValueListenableBuilder(
    valueListenable: auto,
    builder: (context, _, _) => _buildContent(context),
  );

  Widget _buildContent(BuildContext context) => BlocBuilder<DashboardCubit, DashboardState>(
    builder: (context, state) {
      if (state is DashboardError) {
        return EmptyState(
          title: 'Dashboard unavailable',
          message: state.message,
          onRetry: _refresh,
        );
      }
      if (state is! DashboardLoaded) {
        return const Center(child: CircularProgressIndicator());
      }
      final s = state.stats;
      final number = NumberFormat.decimalPattern('en_IN');
      Widget tile(
        String route,
        String name,
        int? value,
        IconData icon,
        String detail, {
        bool urgent = false,
      }) {
        final alert = urgent && (value ?? 0) > 0;
        final color = alert ? AppColors.error : AppColors.primaryDark;
        return Material(
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: alert ? AppColors.error : AppColors.lightBorder,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => context.go(route),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 18,
                        backgroundColor: alert
                            ? AppColors.errorBg
                            : AppColors.primarySoft,
                        child: Icon(icon, color: color, size: 19),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          name,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      const Icon(
                        Icons.arrow_outward_rounded,
                        size: 16,
                        color: AppColors.textMuted,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    value == null ? 'Unavailable' : number.format(value),
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: value == null ? 18 : 26,
                      color: alert ? color : AppColors.textDark,
                    ),
                  ),
                  Text(
                    detail,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }

      Widget section(String title, List<Widget> cards) => LayoutBuilder(
        builder: (context, c) {
          final cols = (c.maxWidth / 220).floor().clamp(1, cards.length);
          final width = (c.maxWidth - 12 * (cols - 1)) / cols;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 22, bottom: 12),
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final card in cards) SizedBox(width: width, child: card),
                ],
              ),
            ],
          );
        },
      );
      return RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.all(
            MediaQuery.sizeOf(context).width < 600 ? 12 : 24,
          ),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: const LinearGradient(
                  colors: [AppColors.darkBg, AppColors.primaryDark],
                  end: Alignment.bottomRight,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Operations overview',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Counts updated ${DateFormat('d MMM, HH:mm:ss').format(state.updated)}',
                    style: const TextStyle(color: Colors.white),
                  ),
                  if (state.warning != null)
                    Text(
                      state.warning!,
                      style: const TextStyle(
                        color: AppColors.warningBg,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: AppColors.primaryDark,
                        ),
                        onPressed: state.refreshing ? null : _refresh,
                        icon: const Icon(Icons.refresh),
                        label: Text(
                          state.refreshing ? 'Refreshing...' : 'Refresh all',
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Switch(
                            value: auto.value,
                            onChanged: (v) {
                              auto.value = v;
                              _schedule();
                            },
                          ),
                          const Flexible(
                            child: Text(
                              'Counts every minute',
                              style: TextStyle(color: Colors.white),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
            section('Review queues', [
              tile(
                '/sos',
                'Emergency SOS',
                s.unresolvedSos,
                Icons.sos_rounded,
                'Unresolved incidents',
                urgent: true,
              ),
              tile(
                '/reports',
                'Safety reports',
                s.openReports,
                Icons.flag_outlined,
                'Open or investigating',
                urgent: true,
              ),
              tile(
                '/drivers?status=PENDING',
                'Driver licences',
                s.pendingDrivers,
                Icons.badge_outlined,
                'Awaiting review',
              ),
              tile(
                '/parking-kyc?status=PENDING',
                'Parking KYC',
                s.pendingParking,
                Icons.local_parking,
                'Awaiting verification',
              ),
              tile(
                '/vehicles?status=PENDING',
                'Vehicles',
                s.pendingVehicles,
                Icons.directions_car_outlined,
                'Awaiting verification',
              ),
            ]),
            section('Platform activity', [
              tile(
                '/rides?status=IN_PROGRESS',
                'On the road',
                s.inProgress,
                Icons.route_outlined,
                'Trips in progress',
              ),
              tile(
                '/rides?status=ALL',
                'Active rides',
                s.activeRides,
                Icons.alt_route,
                'Published, full or underway',
              ),
              tile(
                '/rides?status=COMPLETED',
                'Completed',
                s.completedRides,
                Icons.done_all,
                'Completed rides',
              ),
              tile(
                '/bookings',
                'Bookings',
                s.totalBookings,
                Icons.confirmation_number_outlined,
                'All booking statuses',
              ),
              tile(
                '/users',
                'Members',
                s.totalUsers,
                Icons.people_outline,
                '${number.format(s.activeUsers)} active accounts',
              ),
              tile(
                '/drivers?status=ALL',
                'Drivers',
                s.totalDrivers,
                Icons.person_outline,
                s.approvedDrivers == null
                    ? 'All driver profiles'
                    : '${number.format(s.approvedDrivers)} approved',
              ),
              tile(
                '/vehicles',
                'Fleet',
                s.totalVehicles,
                Icons.commute,
                'Registered vehicles',
              ),
              tile(
                '/communities',
                'Communities',
                s.totalCommunities,
                Icons.groups_outlined,
                'Active networks',
              ),
            ]),
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                for (final item in [
                  ('/stranger', 'Moderate trips', Icons.travel_explore),
                  ('/banners', 'Banners & themes', Icons.palette_outlined),
                  (
                    '/staff',
                    'Staff & activity',
                    Icons.manage_accounts_outlined,
                  ),
                ])
                  OutlinedButton.icon(
                    onPressed: () => context.go(item.$1),
                    icon: Icon(item.$3),
                    label: Text(item.$2),
                  ),
              ],
            ),
            const SizedBox(height: 22),
            const DashboardInsightsSection(),
          ],
        ),
      );
    },
  );
}
