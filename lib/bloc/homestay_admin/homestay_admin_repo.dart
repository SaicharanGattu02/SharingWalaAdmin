import '../../core/remote_data_source/admin_remote_data_source.dart';
import '../../models/admin_extra_models.dart';
import '../../models/admin_page.dart';
import '../../models/homestay_admin_models.dart';

class HomeStayAdminRepo {
  final AdminRemoteDataSource remote;

  HomeStayAdminRepo({required this.remote});

  Future<HomeStayAdminStats> getStats() => remote.getHomeStayStats();

  Future<AdminPage<HomeStayAdminItem>> getStays({int page = 1, int limit = 20, String? search, String? status}) =>
      remote.getHomeStays(page: page, limit: limit, search: search, status: status);

  Future<ActionResult> setSuspended(String id, bool isSuspended, {String? reason}) =>
      remote.setHomeStaySuspended(id, isSuspended, reason: reason);

  Future<AdminPage<HomeStayAdminBooking>> getBookings({
    int page = 1,
    int limit = 20,
    String? search,
    String? status,
    String? stayId,
  }) =>
      remote.getHomeStayBookings(page: page, limit: limit, search: search, status: status, stayId: stayId);

  Future<ActionResult> cancelBooking(String id, String reason) => remote.cancelHomeStayBooking(id, reason);
}
