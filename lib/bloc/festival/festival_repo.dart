import '../../core/remote_data_source/admin_remote_data_source.dart';

class FestivalRepo {
  final AdminRemoteDataSource remoteDataSource;
  FestivalRepo({required this.remoteDataSource});

  Future<Map<String, dynamic>> getFestival() => remoteDataSource.getFestival();
  Future<void> saveFestival(Map<String, dynamic> data) =>
      remoteDataSource.saveFestival(data);
}
