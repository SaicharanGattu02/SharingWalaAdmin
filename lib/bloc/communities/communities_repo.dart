import '../../core/remote_data_source/admin_remote_data_source.dart';
import '../../models/admin_extra_models.dart';
import '../../models/admin_models.dart';
import '../../models/admin_page.dart';

class CommunitiesRepo {
  final AdminRemoteDataSource remoteDataSource;

  CommunitiesRepo({required this.remoteDataSource});

  Future<AdminPage<AdminCommunityItem>> getCommunities({String? search, int page = 1, int limit = 20}) =>
      remoteDataSource.getCommunities(search: search, page: page, limit: limit);
  Future<bool> createCommunity(Map<String, dynamic> data) => remoteDataSource.createCommunity(data);
  Future<ActionResult> updateCommunity(String id, Map<String, dynamic> data) =>
      remoteDataSource.updateCommunity(id, data);
  Future<ActionResult> deleteCommunity(String id) => remoteDataSource.deleteCommunity(id);
}
