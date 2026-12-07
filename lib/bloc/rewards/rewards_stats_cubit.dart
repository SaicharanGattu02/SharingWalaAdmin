import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../models/admin_extra_models.dart';
import '../../models/admin_rewards_models.dart';
import 'rewards_admin_repo.dart';

class RewardsStatsState extends Equatable {
  final RewardsStats? stats;
  final bool loading;
  final String? error;

  const RewardsStatsState({this.stats, this.loading = false, this.error});

  @override
  List<Object?> get props => [stats, loading, error];
}

/// KPIs for the Wala Rewards page header.
class RewardsStatsCubit extends Cubit<RewardsStatsState> {
  final RewardsAdminRepo repo;

  RewardsStatsCubit({required this.repo}) : super(const RewardsStatsState());

  Future<void> load() async {
    emit(RewardsStatsState(stats: state.stats, loading: true));
    try {
      final stats = await repo.getStats();
      if (!isClosed) emit(RewardsStatsState(stats: stats));
    } catch (e) {
      if (!isClosed) {
        emit(RewardsStatsState(
          stats: state.stats,
          error: ActionResult.fromError(e, 'Could not load rewards stats.').message,
        ));
      }
    }
  }
}
