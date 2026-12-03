import 'package:flutter_bloc/flutter_bloc.dart';
import '../../models/admin_extra_models.dart';
import '../../models/admin_page.dart';
import '../paging.dart';
import 'staff_repo.dart';
import 'staff_state.dart';

class StaffCubit extends Cubit<StaffState> {
  final StaffRepo repo;

  StaffCubit({required this.repo}) : super(StaffInitial());

  /// Paging of the audit log (the staff list itself is small and unpaged).
  final _logs = PageCursor()..limit = 30;

  /// Loads the staff list and the first page of the audit log.
  Future<void> fetchStaffAndLogs() async {
    final seq = _logs.begin();
    _logs.page = 1;
    final current = state;
    if (current is! StaffLoaded) emit(StaffLoading());
    try {
      final staffList = await repo.getStaff();
      final logs = await repo.getAuditLogs(page: 1, limit: _logs.limit);
      if (_logs.isStale(seq) || isClosed) return;
      emit(StaffLoaded(staff: staffList, auditLogs: logs.items, logsPage: PageInfo.of(logs)));
    } catch (e) {
      if (_logs.isStale(seq) || isClosed) return;
      final message = ActionResult.fromError(e, 'Could not load staff data. Please try again.').message;
      final now = state;
      if (now is StaffLoaded) {
        emit(now.copyWith(logsRefreshing: false, logsError: message));
      } else {
        emit(StaffError(message));
      }
    }
  }

  Future<void> goToLogsPage(int page) {
    final s = state;
    _logs.page = _logs.clampTo(page, s is StaffLoaded ? s.logsPage : null);
    return _loadLogs();
  }

  Future<void> setLogsPageSize(int limit) {
    if (limit == _logs.limit) return Future.value();
    _logs.limit = limit;
    _logs.page = 1;
    return _loadLogs();
  }

  /// Reloads the current audit-log page.
  Future<void> refreshLogs() => _loadLogs();

  Future<void> _loadLogs() async {
    final current = state;
    if (current is! StaffLoaded) return fetchStaffAndLogs();
    final seq = _logs.begin();
    emit(current.copyWith(logsRefreshing: true, clearLogsError: true));
    try {
      var result = await repo.getAuditLogs(page: _logs.page, limit: _logs.limit);
      if (_logs.isStale(seq) || isClosed) return;
      if (_logs.overshot(result)) {
        _logs.page = result.totalPages;
        result = await repo.getAuditLogs(page: _logs.page, limit: _logs.limit);
        if (_logs.isStale(seq) || isClosed) return;
      }
      _logs.page = result.page;
      final now = state;
      if (now is StaffLoaded) {
        emit(now.copyWith(auditLogs: result.items, logsPage: PageInfo.of(result), logsRefreshing: false));
      }
    } catch (e) {
      if (_logs.isStale(seq) || isClosed) return;
      final now = state;
      if (now is StaffLoaded) {
        _logs.page = now.logsPage.page;
        emit(now.copyWith(
          logsRefreshing: false,
          logsError: ActionResult.fromError(e, 'Could not load the audit log. Please try again.').message,
        ));
      }
    }
  }

  /// After a staff change: reload the staff list, and the audit log's
  /// current page (the change itself adds a new log entry).
  Future<void> _afterStaffChange() async {
    try {
      final staffList = await repo.getStaff();
      final now = state;
      if (!isClosed && now is StaffLoaded) emit(now.copyWith(staff: staffList));
    } catch (_) {
      // The change itself succeeded; a failed list refresh shouldn't hide that.
    }
    await _loadLogs();
  }

  Future<List<AdminRoleItem>> getRoles() => repo.getRoles();

  Future<ActionResult> createStaff(Map<String, dynamic> data) async {
    final result = await repo.createStaff(data);
    if (result.ok) await _afterStaffChange();
    return result;
  }

  Future<ActionResult> updateStaff(String id, Map<String, dynamic> data) async {
    final result = await repo.updateStaff(id, data);
    if (result.ok) await _afterStaffChange();
    return result;
  }
}
