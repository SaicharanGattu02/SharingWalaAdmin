import 'package:flutter_bloc/flutter_bloc.dart';
import '../../models/admin_extra_models.dart';
import '../../models/admin_page.dart';
import '../paging.dart';
import 'vehicles_repo.dart';
import 'vehicles_state.dart';

class VehiclesCubit extends Cubit<VehiclesState> {
  final VehiclesRepo repo;

  VehiclesCubit({required this.repo}) : super(VehiclesInitial());

  // Last filters and page, so a refresh after approving / rejecting keeps the
  // admin on the same filtered page.
  String? _status;
  String? _vehicleType;
  final _cursor = PageCursor();

  String? get status => _status;
  String? get vehicleType => _vehicleType;

  /// Applies new filters and goes back to page 1.
  Future<void> fetchVehicles({String? status, String? vehicleType}) {
    _status = (status == null || status.isEmpty) ? null : status;
    _vehicleType = (vehicleType == null || vehicleType.isEmpty) ? null : vehicleType;
    _cursor.page = 1;
    return _load();
  }

  Future<void> goToPage(int page) {
    final s = state;
    _cursor.page = _cursor.clampTo(page, s is VehiclesLoaded ? s.pageInfo : null);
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
    emit(current is VehiclesLoaded ? current.copyWith(refreshing: true, clearError: true) : VehiclesLoading());
    try {
      var result = await repo.getVehicles(
          status: _status, vehicleType: _vehicleType, page: _cursor.page, limit: _cursor.limit);
      if (_cursor.isStale(seq) || isClosed) return;
      if (_cursor.overshot(result)) {
        _cursor.page = result.totalPages;
        result = await repo.getVehicles(
            status: _status, vehicleType: _vehicleType, page: _cursor.page, limit: _cursor.limit);
        if (_cursor.isStale(seq) || isClosed) return;
      }
      _cursor.page = result.page;
      emit(VehiclesLoaded(vehicles: result.items, pageInfo: PageInfo.of(result)));
    } catch (e) {
      if (_cursor.isStale(seq) || isClosed) return;
      final message = ActionResult.fromError(e, 'Could not load vehicles. Please try again.').message;
      final now = state;
      if (now is VehiclesLoaded) {
        _cursor.page = now.pageInfo.page;
        emit(now.copyWith(refreshing: false, refreshError: message));
      } else {
        emit(VehiclesError(message));
      }
    }
  }

  Future<bool> verifyVehicle(String vehicleId, String status, {String? reason}) async {
    try {
      final ok = await repo.verifyVehicle(vehicleId, status, reason: reason);
      if (ok) await _load();
      return ok;
    } catch (_) {
      return false;
    }
  }
}
