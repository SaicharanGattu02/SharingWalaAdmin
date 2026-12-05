import 'package:flutter_bloc/flutter_bloc.dart';
import '../../models/admin_extra_models.dart';
import 'bikers_admin_repo.dart';
import 'bikers_admin_state.dart';

class BikersAdminCubit extends Cubit<BikersAdminState> {
  final BikersAdminRepo repo;

  BikersAdminCubit({required this.repo}) : super(BikersAdminInitial());

  Future<void> fetchBikersData({String? search, String? status}) async {
    emit(BikersAdminLoading());
    try {
      final results = await Future.wait([
        repo.getStats(),
        repo.getTrips(search: search, status: status),
      ]);
      emit(BikersAdminLoaded(
        stats: results[0] as dynamic,
        trips: results[1] as dynamic,
      ));
    } catch (e) {
      emit(BikersAdminError(
        ActionResult.fromError(e, 'Could not load bikers data.').message,
      ));
    }
  }

  Future<ActionResult> updateTripStatus(
    String id,
    String status, {
    String? reason,
    String? currentSearch,
    String? currentStatus,
  }) async {
    final res = await repo.updateTripStatus(id, status, reason: reason);
    if (res.ok) {
      await fetchBikersData(search: currentSearch, status: currentStatus);
    }
    return res;
  }

  Future<ActionResult> deleteTrip(
    String id, {
    String? currentSearch,
    String? currentStatus,
  }) async {
    final res = await repo.deleteTrip(id);
    if (res.ok) {
      await fetchBikersData(search: currentSearch, status: currentStatus);
    }
    return res;
  }
}
