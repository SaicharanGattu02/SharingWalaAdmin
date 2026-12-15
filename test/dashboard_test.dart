import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sharingwalaadmin/bloc/dashboard/dashboard_cubit.dart';
import 'package:sharingwalaadmin/bloc/dashboard/dashboard_state.dart';
import 'package:sharingwalaadmin/bloc/dashboard/dashboard_repo.dart';
import 'package:sharingwalaadmin/bloc/dashboard/dashboard_insights_cubit.dart';
import 'package:sharingwalaadmin/models/admin_models.dart';
import 'package:sharingwalaadmin/models/admin_extra_models.dart';
import 'package:sharingwalaadmin/presentation/dashboard/dashboard_screen.dart';
import 'package:sharingwalaadmin/presentation/shell/admin_search.dart';

class SampleRepo extends Fake implements DashboardRepo {
  bool offline = false;
  int requests = 0;
  @override
  Future<DashboardStats> getStats() async {
    requests++;
    if (offline) throw Exception();
    return DashboardStats.fromJson({
      'trustAndSafety': {'unresolvedSos': 2},
      'parking': {'pendingVerification': 5},
      'rides': {'inProgress': 9},
    });
  }

  @override
  Future<DashboardCharts> getCharts() async =>
      DashboardCharts(rideTrends: [], userGrowth: [], modeDistribution: []);
  @override
  Future<DashboardActivity> getActivity() async =>
      DashboardActivity(recentLogs: [], pendingDrivers: [], openReports: []);
}

void main() {
  test('Legacy counts stay unknown', () {
    final s = DashboardStats.fromJson({});
    expect(s.unresolvedSos, isNull);
    expect(s.pendingParking, isNull);
  });
  test('Failed refresh retains last counts and recovers', () async {
    final repo = SampleRepo();
    final c = DashboardCubit(repo: repo);
    await Future.wait([c.fetchDashboardStats(), c.fetchDashboardStats()]);
    expect(repo.requests, 1);
    final first = c.state as DashboardLoaded;
    expect(first.stats.pendingParking, 5);
    expect(first.stats.inProgress, 9);
    repo.offline = true;
    await c.fetchDashboardStats();
    final stale = c.state as DashboardLoaded;
    expect(stale.updated, first.updated);
    expect(stale.stats.unresolvedSos, 2);
    expect(stale.warning, isNotNull);
    repo.offline = false;
    await c.fetchDashboardStats();
    expect((c.state as DashboardLoaded).warning, isNull);
    await c.close();
  });
  for (final width in [320.0, 820.0, 1440.0]) {
    testWidgets('Dashboard at $width', (t) async {
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await t.binding.setSurfaceSize(Size(width, 900));
      addTearDown(() => t.binding.setSurfaceSize(null));
      final repo = SampleRepo();
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MultiBlocProvider(
              providers: [
                BlocProvider(create: (_) => DashboardCubit(repo: repo)),
                BlocProvider(create: (_) => DashboardInsightsCubit(repo: repo)),
              ],
              child: const DashboardScreen(),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('Emergency SOS'), findsOneWidget);
      await t.pump(const Duration(minutes: 1));
      await t.pumpAndSettle();
      expect(repo.requests, 2);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await t.pump(const Duration(minutes: 1));
      expect(repo.requests, 2);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await t.pumpAndSettle();
      expect(repo.requests, 3);
      await t.tap(find.byType(Switch));
      await t.pumpAndSettle();
      await t.pump(const Duration(minutes: 1));
      expect(repo.requests, 3);
      await t.scrollUntilVisible(
        find.text('Bookings'),
        350,
        scrollable: find.byType(Scrollable).first,
      );
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    });
  }
  testWidgets('Find festival settings by task', (t) async {
    await t.pumpWidget(const MaterialApp(home: Scaffold(body: AdminSearch())));
    await t.enterText(find.byType(TextField), 'festival');
    await t.pumpAndSettle();
    expect(find.text('Banners & themes'), findsOneWidget);
  });
}
