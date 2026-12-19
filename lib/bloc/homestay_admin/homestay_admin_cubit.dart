import 'package:flutter_bloc/flutter_bloc.dart';

import '../../models/admin_extra_models.dart';
import '../../models/admin_page.dart';
import '../../models/homestay_admin_models.dart';
import 'homestay_admin_repo.dart';
import 'homestay_admin_state.dart';

/// HomelyStay moderation: stats, listings (suspend/restore) and bookings (cancel).
class HomeStayAdminCubit extends Cubit<HomeStayAdminState> {
  final HomeStayAdminRepo repo;

  HomeStayAdminCubit({required this.repo}) : super(const HomeStayAdminInitial());

  HomeStayAdminFilters get filters => state.filters;

  /// Reloads everything with [next] filters (or the current ones).
  Future<void> fetchAll([HomeStayAdminFilters? next]) async {
    final f = next ?? filters;
    emit(HomeStayAdminLoading(f));
    try {
      final results = await Future.wait([
        repo.getStats(),
        repo.getStays(page: f.staysPage, limit: f.staysLimit, search: f.staysSearch, status: f.staysStatus),
        repo.getBookings(
          page: f.bookingsPage,
          limit: f.bookingsLimit,
          search: f.bookingsSearch,
          status: f.bookingsStatus,
          stayId: f.stayId,
        ),
      ]);
      emit(HomeStayAdminLoaded(
        f,
        stats: results[0] as HomeStayAdminStats,
        staysPage: results[1] as AdminPage<HomeStayAdminItem>,
        bookingsPage: results[2] as AdminPage<HomeStayAdminBooking>,
      ));
    } catch (e) {
      emit(HomeStayAdminError(f, ActionResult.fromError(e, 'Could not load HomelyStay data.').message));
    }
  }

  Future<ActionResult> setSuspended(String id, bool isSuspended, {String? reason}) async {
    final res = await repo.setSuspended(id, isSuspended, reason: reason);
    if (res.ok) await fetchAll();
    return res;
  }

  Future<ActionResult> cancelBooking(String id, String reason) async {
    final res = await repo.cancelBooking(id, reason);
    if (res.ok) await fetchAll();
    return res;
  }
}
