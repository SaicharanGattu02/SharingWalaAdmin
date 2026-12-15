import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../models/admin_extra_models.dart';
import 'dashboard_repo.dart';

/// Charts + recent activity for the dashboard. Separate from DashboardCubit
/// so the KPI cards still show if these fail (and vice versa).
class DashboardInsightsState extends Equatable {
  final bool loading;
  final DashboardCharts? charts;
  final DashboardActivity? activity;
  final String? error;

  const DashboardInsightsState({
    this.loading = false,
    this.charts,
    this.activity,
    this.error,
  });

  @override
  List<Object?> get props => [loading, charts, activity, error];
}

class DashboardInsightsCubit extends Cubit<DashboardInsightsState> {
  final DashboardRepo repo;

  DashboardInsightsCubit({required this.repo})
    : super(const DashboardInsightsState());

  Future<void> load() async {
    if (isClosed || state.loading) return;
    emit(
      DashboardInsightsState(
        loading: true,
        charts: state.charts,
        activity: state.activity,
      ),
    );
    DashboardCharts? charts;
    DashboardActivity? activity;
    String? error;
    await Future.wait([
      repo.getCharts().then((c) => charts = c).catchError((e) {
        error = ActionResult.fromError(e, 'Could not load charts.').message;
        return DashboardCharts(
          rideTrends: const [],
          userGrowth: const [],
          modeDistribution: const [],
        );
      }),
      repo.getActivity().then((a) => activity = a).catchError((e) {
        error ??= ActionResult.fromError(
          e,
          'Could not load recent activity.',
        ).message;
        return DashboardActivity(
          recentLogs: const [],
          pendingDrivers: const [],
          openReports: const [],
        );
      }),
    ]);
    if (!isClosed) {
      emit(
        DashboardInsightsState(
          charts: charts,
          activity: activity,
          error: error,
        ),
      );
    }
  }
}
