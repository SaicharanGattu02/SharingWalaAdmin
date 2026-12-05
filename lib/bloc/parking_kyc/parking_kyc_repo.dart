import '../../core/remote_data_source/admin_remote_data_source.dart';
import '../../models/admin_models.dart';
import '../../models/admin_page.dart';

class ParkingKycRepo {
  final AdminRemoteDataSource remoteDataSource;

  ParkingKycRepo({required this.remoteDataSource});

  Future<AdminPage<AdminParkingKycItem>> getParkingKycs({
    String? status,
    String? search,
    int page = 1,
    int limit = 20,
  }) {
    return remoteDataSource.getParkingKycs(
      status: status,
      search: search,
      page: page,
      limit: limit,
    );
  }

  Future<bool> verifyParkingKyc(String kycId, String status, {String? reason}) {
    return remoteDataSource.verifyParkingKyc(kycId, status, reason: reason);
  }
}
