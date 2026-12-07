import 'package:flutter_bloc/flutter_bloc.dart';
import '../../models/admin_extra_models.dart';
import '../../models/admin_models.dart';
import '../../models/admin_page.dart';
import 'parking_admin_repo.dart';
import 'parking_admin_state.dart';

class ParkingAdminCubit extends Cubit<ParkingAdminState> {
  final ParkingAdminRepo repo;

  ParkingAdminCubit({required this.repo}) : super(ParkingAdminInitial());

  Future<void> fetchAll({
    int slotsPage = 1,
    int slotsLimit = 20,
    String? slotsSearch,
    String? slotsStatus,
    int bookingsPage = 1,
    int bookingsLimit = 20,
    String? bookingsSearch,
    String? bookingsStatus,
    String? slotId,
  }) async {
    emit(ParkingAdminLoading());
    try {
      final results = await Future.wait([
        repo.getStats(),
        repo.getSlots(
          page: slotsPage,
          limit: slotsLimit,
          search: slotsSearch,
          status: slotsStatus,
        ),
        repo.getBookings(
          page: bookingsPage,
          limit: bookingsLimit,
          search: bookingsSearch,
          status: bookingsStatus,
          slotId: slotId,
        ),
      ]);
      final stats = results[0] as AdminParkingStats;
      final slotsRes = results[1] as AdminPage<AdminParkingSlotItem>;
      final bookingsRes = results[2] as AdminPage<AdminParkingBookingItem>;
      emit(ParkingAdminLoaded(
        stats: stats,
        slotsPage: slotsRes,
        bookingsPage: bookingsRes,
      ));
    } catch (e) {
      emit(ParkingAdminError(
        ActionResult.fromError(e, 'Could not load parking monitoring data.').message,
      ));
    }
  }

  Future<ActionResult> toggleSlot(
    String id,
    bool isAvailable, {
    int slotsPage = 1,
    int slotsLimit = 20,
    String? slotsSearch,
    String? slotsStatus,
    int bookingsPage = 1,
    int bookingsLimit = 20,
    String? bookingsSearch,
    String? bookingsStatus,
    String? slotId,
  }) async {
    final res = await repo.toggleSlot(id, isAvailable);
    if (res.ok) {
      await fetchAll(
        slotsPage: slotsPage,
        slotsLimit: slotsLimit,
        slotsSearch: slotsSearch,
        slotsStatus: slotsStatus,
        bookingsPage: bookingsPage,
        bookingsLimit: bookingsLimit,
        bookingsSearch: bookingsSearch,
        bookingsStatus: bookingsStatus,
        slotId: slotId,
      );
    }
    return res;
  }

  Future<ActionResult> updateSlot(
    String id,
    Map<String, dynamic> data, {
    int slotsPage = 1,
    int slotsLimit = 20,
    String? slotsSearch,
    String? slotsStatus,
    int bookingsPage = 1,
    int bookingsLimit = 20,
    String? bookingsSearch,
    String? bookingsStatus,
    String? slotId,
  }) async {
    final res = await repo.updateSlot(id, data);
    if (res.ok) {
      await fetchAll(
        slotsPage: slotsPage,
        slotsLimit: slotsLimit,
        slotsSearch: slotsSearch,
        slotsStatus: slotsStatus,
        bookingsPage: bookingsPage,
        bookingsLimit: bookingsLimit,
        bookingsSearch: bookingsSearch,
        bookingsStatus: bookingsStatus,
        slotId: slotId,
      );
    }
    return res;
  }

  Future<ActionResult> deleteSlot(
    String id, {
    int slotsPage = 1,
    int slotsLimit = 20,
    String? slotsSearch,
    String? slotsStatus,
    int bookingsPage = 1,
    int bookingsLimit = 20,
    String? bookingsSearch,
    String? bookingsStatus,
    String? slotId,
  }) async {
    final res = await repo.deleteSlot(id);
    if (res.ok) {
      await fetchAll(
        slotsPage: slotsPage,
        slotsLimit: slotsLimit,
        slotsSearch: slotsSearch,
        slotsStatus: slotsStatus,
        bookingsPage: bookingsPage,
        bookingsLimit: bookingsLimit,
        bookingsSearch: bookingsSearch,
        bookingsStatus: bookingsStatus,
        slotId: slotId,
      );
    }
    return res;
  }

  Future<ActionResult> updateBookingStatus(
    String id,
    String status, {
    String? reason,
    int slotsPage = 1,
    int slotsLimit = 20,
    String? slotsSearch,
    String? slotsStatus,
    int bookingsPage = 1,
    int bookingsLimit = 20,
    String? bookingsSearch,
    String? bookingsStatus,
    String? slotId,
  }) async {
    final res = await repo.updateBookingStatus(id, status, reason: reason);
    if (res.ok) {
      await fetchAll(
        slotsPage: slotsPage,
        slotsLimit: slotsLimit,
        slotsSearch: slotsSearch,
        slotsStatus: slotsStatus,
        bookingsPage: bookingsPage,
        bookingsLimit: bookingsLimit,
        bookingsSearch: bookingsSearch,
        bookingsStatus: bookingsStatus,
        slotId: slotId,
      );
    }
    return res;
  }
}
