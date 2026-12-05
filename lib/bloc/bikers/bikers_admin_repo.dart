import '../../core/remote_data_source/admin_remote_data_source.dart';
import '../../models/admin_extra_models.dart';
import '../../models/admin_models.dart';

class BikersAdminRepo {
  final AdminRemoteDataSource remoteDataSource;
  BikersAdminRepo({required this.remoteDataSource});

  Future<AdminBikerStats> getStats() => remoteDataSource.getBikerStats();

  Future<List<AdminBikerTripItem>> getTrips({String? search, String? status}) =>
      remoteDataSource.getBikerTrips(search: search, status: status);

  Future<ActionResult> updateTripStatus(String id, String status, {String? reason}) =>
      remoteDataSource.updateBikerTripStatus(id, status, reason: reason);

  Future<ActionResult> deleteTrip(String id) => remoteDataSource.deleteBikerTrip(id);
}
