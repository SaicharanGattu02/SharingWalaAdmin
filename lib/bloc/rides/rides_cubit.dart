import 'package:flutter_bloc/flutter_bloc.dart';
import '../../models/admin_extra_models.dart';
import '../../models/admin_models.dart';
import '../../models/admin_page.dart';
import 'rides_repo.dart';
import 'rides_state.dart';

/// Server-paginated rides list. The cubit remembers the current filters and
/// page, so refreshing (e.g. after a cancellation) keeps the admin where they
/// were instead of jumping back to an unfiltered first page.
class RidesCubit extends Cubit<RidesState> {
  final RidesRepo repo;

  RidesCubit({required this.repo}) : super(RidesInitial());

  String? _status;
  String? _search;
  int _page = 1;
  int _limit = 20;

  /// Increases on every request; an answer from an older request is dropped,
  /// so quick filter / page clicks can never show stale rows.
  int _seq = 0;

  String? get status => _status;
  String? get search => _search;
  int get limit => _limit;

  /// Applies new filters and goes back to page 1.
  Future<void> fetchRides({String? status, String? search}) {
    _status = (status == null || status.isEmpty) ? null : status;
    final s = search?.trim() ?? '';
    _search = s.isEmpty ? null : s;
    _page = 1;
    return _load();
  }

  Future<void> goToPage(int page) {
    final current = state;
    final maxPage = current is RidesLoaded ? current.totalPages : page;
    final target = page.clamp(1, maxPage < 1 ? 1 : maxPage);
    if (current is RidesLoaded && target == current.page && !current.refreshing) return Future.value();
    _page = target;
    return _load();
  }

  Future<void> setPageSize(int limit) {
    if (limit == _limit) return Future.value();
    _limit = limit;
    _page = 1;
    return _load();
  }

  /// Reloads the current page with the current filters.
  Future<void> refresh() => _load();

  Future<void> _load() async {
    final seq = ++_seq;
    final current = state;
    if (current is RidesLoaded) {
      emit(current.copyWith(refreshing: true, clearError: true));
    } else {
      emit(RidesLoading());
    }

    try {
      var result = await repo.getRides(status: _status, search: _search, page: _page, limit: _limit);
      if (seq != _seq || isClosed) return;

      // The last page can become empty (e.g. rides cancelled/filtered away):
      // step back to the real last page instead of showing an empty table.
      if (result.items.isEmpty && _page > 1 && result.totalPages < _page) {
        _page = result.totalPages;
        result = await repo.getRides(status: _status, search: _search, page: _page, limit: _limit);
        if (seq != _seq || isClosed) return;
      }

      _emitPage(result);
    } catch (e) {
      if (seq != _seq || isClosed) return;
      final message = ActionResult.fromError(e, 'Could not load rides. Please try again.').message;
      final now = state;
      if (now is RidesLoaded) {
        // Keep the rows the admin was looking at; just report the failure.
        _page = now.page;
        emit(now.copyWith(refreshing: false, refreshError: message));
      } else {
        emit(RidesError(message));
      }
    }
  }

  void _emitPage(AdminPage<AdminRideItem> result) {
    _page = result.page;
    emit(RidesLoaded(
      rides: result.items,
      page: result.page,
      limit: result.limit,
      total: result.total,
      totalPages: result.totalPages,
    ));
  }

  Future<bool> cancelRide(String rideId, String reason) async {
    try {
      final ok = await repo.cancelRide(rideId, reason);
      if (ok) await refresh();
      return ok;
    } catch (_) {
      return false;
    }
  }
}
