import '../../core/remote_data_source/admin_remote_data_source.dart';
import '../../models/admin_extra_models.dart';

class BookingsRepo {
  final AdminRemoteDataSource remoteDataSource;

  BookingsRepo({required this.remoteDataSource});

  Future<AdminBookingsPage> getBookings({String? status, String? search, int page = 1}) =>
      remoteDataSource.getBookings(status: status, search: search, page: page);

  Future<ActionResult> updateBookingStatus(String id, String status, {String? adminNotes}) =>
      remoteDataSource.updateBookingStatus(id, status, adminNotes: adminNotes);
}
