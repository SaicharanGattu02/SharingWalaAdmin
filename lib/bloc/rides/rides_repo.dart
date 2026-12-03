import '../../core/remote_data_source/admin_remote_data_source.dart';
import '../../models/admin_models.dart';
import '../../models/admin_page.dart';

class RidesRepo {
  final AdminRemoteDataSource remoteDataSource;

  RidesRepo({required this.remoteDataSource});

  Future<AdminPage<AdminRideItem>> getRides({String? status, String? search, int page = 1, int limit = 20}) {
    return remoteDataSource.getRides(status: status, search: search, page: page, limit: limit);
  }

  Future<AdminRideDetails> getRideDetails(String rideId) {
    return remoteDataSource.getRideDetails(rideId);
  }

  Future<bool> cancelRide(String rideId, String reason) {
    return remoteDataSource.cancelRide(rideId, reason);
  }
}
