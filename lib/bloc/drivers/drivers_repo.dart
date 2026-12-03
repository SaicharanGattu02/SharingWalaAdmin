import '../../core/remote_data_source/admin_remote_data_source.dart';
import '../../models/admin_models.dart';
import '../../models/admin_page.dart';

class DriversRepo {
  final AdminRemoteDataSource remoteDataSource;

  DriversRepo({required this.remoteDataSource});

  Future<AdminPage<AdminDriverItem>> getDrivers({String? status, String? search, int page = 1, int limit = 20}) {
    return remoteDataSource.getDrivers(status: status, search: search, page: page, limit: limit);
  }

  Future<bool> verifyDriver(String driverId, String status, {String? reason}) {
    return remoteDataSource.verifyDriver(driverId, status, reason: reason);
  }
}

