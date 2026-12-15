import '../../models/admin_extra_models.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'dashboard_repo.dart';
import 'dashboard_state.dart';

class DashboardCubit extends Cubit<DashboardState> {
  final DashboardRepo repo;

  DashboardCubit({required this.repo}) : super(DashboardInitial());

  Future<void> fetchDashboardStats() async {
    final previous = state;
    if (isClosed ||
        previous is DashboardLoading ||
        (previous is DashboardLoaded && previous.refreshing)) {
      return;
    }
    emit(
      previous is DashboardLoaded
          ? DashboardLoaded(
              stats: previous.stats,
              updated: previous.updated,
              refreshing: true,
              warning: previous.warning,
            )
          : DashboardLoading(),
    );
    try {
      final stats = await repo.getStats();
      if (!isClosed) emit(DashboardLoaded(stats: stats));
    } catch (e) {
      if (isClosed) return;
      if (previous is DashboardLoaded) {
        emit(
          DashboardLoaded(
            stats: previous.stats,
            updated: previous.updated,
            warning: 'Refresh failed. Showing the last available counts.',
          ),
        );
        return;
      }
      emit(
        DashboardError(
          ActionResult.fromError(
            e,
            'Could not load data. Pull down or tap Retry.',
          ).message,
        ),
      );
    }
  }
}
