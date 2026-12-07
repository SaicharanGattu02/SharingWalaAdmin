import '../../core/remote_data_source/admin_remote_data_source.dart';
import '../../models/admin_extra_models.dart';
import '../../models/admin_models.dart';
import '../../models/admin_page.dart';

class ParkingAdminRepo {
  final AdminRemoteDataSource remote;

  ParkingAdminRepo({required this.remote});

  Future<AdminParkingStats> getStats() => remote.getParkingStats();

  Future<AdminPage<AdminParkingSlotItem>> getSlots({
    int page = 1,
    int limit = 20,
    String? search,
    String? status,
  }) =>
      remote.getParkingSlots(
        page: page,
        limit: limit,
        search: search,
        status: status,
      );

  Future<ActionResult> toggleSlot(String id, bool isAvailable) =>
      remote.toggleParkingSlot(id, isAvailable);

  Future<ActionResult> updateSlot(String id, Map<String, dynamic> data) =>
      remote.updateParkingSlot(id, data);

  Future<ActionResult> deleteSlot(String id) =>
      remote.deleteParkingSlot(id);

  Future<AdminPage<AdminParkingBookingItem>> getBookings({
    int page = 1,
    int limit = 20,
    String? search,
    String? status,
    String? slotId,
  }) =>
      remote.getParkingBookings(
        page: page,
        limit: limit,
        search: search,
        status: status,
        slotId: slotId,
      );

  Future<ActionResult> updateBookingStatus(String id, String status, {String? reason}) =>
      remote.updateParkingBookingStatus(id, status, reason: reason);
}
