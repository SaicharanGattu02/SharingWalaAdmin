import '../../models/admin_extra_models.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'staff_repo.dart';
import 'staff_state.dart';

class StaffCubit extends Cubit<StaffState> {
  final StaffRepo repo;

  StaffCubit({required this.repo}) : super(StaffInitial());

  Future<void> fetchStaffAndLogs() async {
    emit(StaffLoading());
    try {
      final staffList = await repo.getStaff();
      final logs = await repo.getAuditLogs();
      emit(StaffLoaded(staff: staffList, auditLogs: logs));
    } catch (e) {
      emit(StaffError(ActionResult.fromError(e, 'Could not load data. Pull down or tap Retry.').message));
    }
  }

  Future<List<AdminRoleItem>> getRoles() => repo.getRoles();

  Future<ActionResult> createStaff(Map<String, dynamic> data) async {
    final result = await repo.createStaff(data);
    if (result.ok) await fetchStaffAndLogs();
    return result;
  }

  Future<ActionResult> updateStaff(String id, Map<String, dynamic> data) async {
    final result = await repo.updateStaff(id, data);
    if (result.ok) await fetchStaffAndLogs();
    return result;
  }
}
