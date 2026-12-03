import '../../core/remote_data_source/admin_remote_data_source.dart';
import '../../models/admin_extra_models.dart';
import '../../models/admin_models.dart';
import '../../models/admin_page.dart';

class StaffRepo {
  final AdminRemoteDataSource remoteDataSource;

  StaffRepo({required this.remoteDataSource});

  Future<List<AdminStaffItem>> getStaff() => remoteDataSource.getStaff();
  Future<AdminPage<AdminAuditLogItem>> getAuditLogs({int page = 1, int limit = 30}) =>
      remoteDataSource.getAuditLogs(page: page, limit: limit);
  Future<List<AdminRoleItem>> getRoles() => remoteDataSource.getRoles();
  Future<ActionResult> createStaff(Map<String, dynamic> data) => remoteDataSource.createStaff(data);
  Future<ActionResult> updateStaff(String id, Map<String, dynamic> data) =>
      remoteDataSource.updateStaff(id, data);
}
