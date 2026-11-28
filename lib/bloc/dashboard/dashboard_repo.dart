import '../../core/remote_data_source/admin_remote_data_source.dart';
import '../../models/admin_extra_models.dart';
import '../../models/admin_models.dart';

class DashboardRepo {
  final AdminRemoteDataSource remoteDataSource;

  DashboardRepo({required this.remoteDataSource});

  Future<DashboardStats> getStats() => remoteDataSource.getDashboardStats();
  Future<DashboardCharts> getCharts() => remoteDataSource.getDashboardCharts();
  Future<DashboardActivity> getActivity() => remoteDataSource.getDashboardActivity();
}
