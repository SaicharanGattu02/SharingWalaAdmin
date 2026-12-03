import 'package:flutter_bloc/flutter_bloc.dart';
import '../../models/admin_extra_models.dart';
import '../../models/admin_page.dart';
import '../paging.dart';
import 'drivers_repo.dart';
import 'drivers_state.dart';

class DriversCubit extends Cubit<DriversState> {
  final DriversRepo repo;

  DriversCubit({required this.repo}) : super(DriversInitial());

  // Last filters and page, so a refresh after approving / rejecting keeps the
  // admin on the same filtered page.
  String? _status;
  String? _search;
  final _cursor = PageCursor();

  String? get status => _status;
  String? get search => _search;

  /// Applies new filters and goes back to page 1.
  Future<void> fetchDrivers({String? status, String? search}) {
    _status = (status == null || status.isEmpty) ? null : status;
    _search = (search == null || search.trim().isEmpty) ? null : search.trim();
    _cursor.page = 1;
    return _load();
  }

  Future<void> goToPage(int page) {
    final s = state;
    _cursor.page = _cursor.clampTo(page, s is DriversLoaded ? s.pageInfo : null);
    return _load();
  }

  Future<void> setPageSize(int limit) {
    if (limit == _cursor.limit) return Future.value();
    _cursor.limit = limit;
    _cursor.page = 1;
    return _load();
  }

  Future<void> refresh() => _load();

  Future<void> _load() async {
    final seq = _cursor.begin();
    final current = state;
    emit(current is DriversLoaded ? current.copyWith(refreshing: true, clearError: true) : DriversLoading());
    try {
      var result = await repo.getDrivers(status: _status, search: _search, page: _cursor.page, limit: _cursor.limit);
      if (_cursor.isStale(seq) || isClosed) return;
      if (_cursor.overshot(result)) {
        _cursor.page = result.totalPages;
        result = await repo.getDrivers(status: _status, search: _search, page: _cursor.page, limit: _cursor.limit);
        if (_cursor.isStale(seq) || isClosed) return;
      }
      _cursor.page = result.page;
      emit(DriversLoaded(drivers: result.items, pageInfo: PageInfo.of(result)));
    } catch (e) {
      if (_cursor.isStale(seq) || isClosed) return;
      final message = ActionResult.fromError(e, 'Could not load drivers. Please try again.').message;
      final now = state;
      if (now is DriversLoaded) {
        _cursor.page = now.pageInfo.page;
        emit(now.copyWith(refreshing: false, refreshError: message));
      } else {
        emit(DriversError(message));
      }
    }
  }

  Future<bool> verifyDriver(String driverId, String status, {String? reason}) async {
    try {
      final ok = await repo.verifyDriver(driverId, status, reason: reason);
      if (ok) await _load();
      return ok;
    } catch (_) {
      return false;
    }
  }
}
