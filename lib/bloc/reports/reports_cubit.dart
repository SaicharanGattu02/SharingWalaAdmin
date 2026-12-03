import '../../models/admin_extra_models.dart';
import '../../models/admin_models.dart';
import '../../models/admin_page.dart';
import '../paging.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'reports_repo.dart';
import 'reports_state.dart';

class ReportsCubit extends Cubit<ReportsState> {
  final ReportsRepo repo;

  ReportsCubit({required this.repo}) : super(ReportsInitial());

  String? _status;
  final _cursor = PageCursor();

  String? get status => _status;

  /// Applies a status filter and goes back to page 1. The first load also
  /// brings in the SOS incidents and the app-update config.
  Future<void> fetchReports({String? status}) {
    _status = (status == null || status.isEmpty) ? null : status;
    _cursor.page = 1;
    return _load();
  }

  Future<void> goToPage(int page) {
    final s = state;
    _cursor.page = _cursor.clampTo(page, s is ReportsLoaded ? s.pageInfo : null);
    return _load();
  }

  Future<void> setPageSize(int limit) {
    if (limit == _cursor.limit) return Future.value();
    _cursor.limit = limit;
    _cursor.page = 1;
    return _load();
  }

  /// Reloads the current page of reports with the current filter.
  Future<void> refresh() => _load();

  Future<void> _load() async {
    final seq = _cursor.begin();
    final current = state;
    emit(current is ReportsLoaded ? current.copyWith(refreshing: true, clearError: true) : ReportsLoading());
    try {
      var result = await repo.getReports(status: _status, page: _cursor.page, limit: _cursor.limit);
      if (_cursor.isStale(seq) || isClosed) return;
      if (_cursor.overshot(result)) {
        _cursor.page = result.totalPages;
        result = await repo.getReports(status: _status, page: _cursor.page, limit: _cursor.limit);
        if (_cursor.isStale(seq) || isClosed) return;
      }
      _cursor.page = result.page;

      final now = state;
      if (now is ReportsLoaded) {
        emit(now.copyWith(
          reports: result.items,
          pageInfo: PageInfo.of(result),
          refreshing: false,
          clearError: true,
        ));
        return;
      }

      // First load: the other two tabs are optional, so their failure must
      // not hide the reports.
      List<AdminSosIncidentItem> sosList = const [];
      AppUpdateConfigModel? config;
      try {
        sosList = await repo.getSosIncidents();
      } catch (_) {}
      try {
        config = await repo.getAppUpdateConfig();
      } catch (_) {}
      if (_cursor.isStale(seq) || isClosed) return;

      emit(ReportsLoaded(
        reports: result.items,
        sosIncidents: sosList,
        appConfig: config,
        pageInfo: PageInfo.of(result),
      ));
    } catch (e) {
      if (_cursor.isStale(seq) || isClosed) return;
      final message = ActionResult.fromError(e, 'Could not load reports. Please try again.').message;
      final now = state;
      if (now is ReportsLoaded) {
        _cursor.page = now.pageInfo.page;
        emit(now.copyWith(refreshing: false, refreshError: message));
      } else {
        emit(ReportsError(message));
      }
    }
  }

  Future<void> fetchSosIncidents({String? status, String? search}) async {
    try {
      final sosList = await repo.getSosIncidents(status: status, search: search);
      if (state is ReportsLoaded) {
        emit((state as ReportsLoaded).copyWith(sosIncidents: sosList));
      }
    } catch (_) {}
  }

  Future<bool> updateSosStatus(String incidentId, String status, String adminNotes) async {
    try {
      final ok = await repo.updateSosStatus(incidentId, status, adminNotes);
      if (ok) {
        await fetchSosIncidents();
      }
      return ok;
    } catch (_) {
      return false;
    }
  }

  Future<bool> updateAppConfig(Map<String, dynamic> config) async {
    try {
      final ok = await repo.updateAppUpdateConfig(config);
      if (ok) {
        final newConfig = await repo.getAppUpdateConfig();
        if (state is ReportsLoaded) {
          emit((state as ReportsLoaded).copyWith(appConfig: newConfig));
        }
      }
      return ok;
    } catch (_) {
      return false;
    }
  }

  Future<bool> resolveReport(
    String reportId,
    String status,
    String adminNotes, {
    bool penalize = false,
    String penalty = 'NONE',
  }) async {
    try {
      final ok = await repo.resolveReport(reportId, status, adminNotes, penalize: penalize, penalty: penalty);
      if (ok) {
        await refresh();
      }
      return ok;
    } catch (_) {
      return false;
    }
  }
}

