import '../../models/admin_models.dart';
import '../../models/admin_page.dart';

abstract class ParkingAdminState {}

class ParkingAdminInitial extends ParkingAdminState {}

class ParkingAdminLoading extends ParkingAdminState {}

class ParkingAdminLoaded extends ParkingAdminState {
  final AdminParkingStats stats;
  final AdminPage<AdminParkingSlotItem> slotsPage;
  final AdminPage<AdminParkingBookingItem> bookingsPage;

  ParkingAdminLoaded({
    required this.stats,
    required this.slotsPage,
    required this.bookingsPage,
  });
}

class ParkingAdminError extends ParkingAdminState {
  final String message;

  ParkingAdminError(this.message);
}
