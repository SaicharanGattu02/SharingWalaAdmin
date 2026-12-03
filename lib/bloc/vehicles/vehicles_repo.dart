import '../../core/remote_data_source/admin_remote_data_source.dart';
import '../../models/admin_models.dart';
import '../../models/admin_page.dart';

class VehiclesRepo {
  final AdminRemoteDataSource remoteDataSource;

  VehiclesRepo({required this.remoteDataSource});

  Future<AdminPage<AdminVehicleItem>> getVehicles({String? status, String? vehicleType, int page = 1, int limit = 20}) {
    return remoteDataSource.getVehicles(status: status, vehicleType: vehicleType, page: page, limit: limit);
  }

  Future<bool> verifyVehicle(String vehicleId, String status, {String? reason}) {
    return remoteDataSource.verifyVehicle(vehicleId, status, reason: reason);
  }
}

