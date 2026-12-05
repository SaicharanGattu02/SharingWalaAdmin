import 'package:flutter_bloc/flutter_bloc.dart';
import '../../models/admin_extra_models.dart';
import '../../models/admin_page.dart';
import '../paging.dart';
import 'parking_kyc_repo.dart';
import 'parking_kyc_state.dart';

class ParkingKycCubit extends Cubit<ParkingKycState> {
  final ParkingKycRepo repo;

  ParkingKycCubit({required this.repo}) : super(ParkingKycInitial());

  String? _status;
  String? _search;
  final _cursor = PageCursor();

  String? get status => _status;
  String? get search => _search;

  Future<void> fetchParkingKycs({String? status, String? search}) {
    _status = (status == null || status.isEmpty) ? null : status;
    _search = (search == null || search.trim().isEmpty) ? null : search.trim();
    _cursor.page = 1;
    return _load();
  }

  Future<void> goToPage(int page) {
    final s = state;
    _cursor.page = _cursor.clampTo(page, s is ParkingKycLoaded ? s.pageInfo : null);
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
    emit(current is ParkingKycLoaded
        ? current.copyWith(refreshing: true, clearError: true)
        : ParkingKycLoading());
    try {
      var result = await repo.getParkingKycs(
        status: _status,
        search: _search,
        page: _cursor.page,
        limit: _cursor.limit,
      );
      if (_cursor.isStale(seq) || isClosed) return;
      if (_cursor.overshot(result)) {
        _cursor.page = result.totalPages;
        result = await repo.getParkingKycs(
          status: _status,
          search: _search,
          page: _cursor.page,
          limit: _cursor.limit,
        );
        if (_cursor.isStale(seq) || isClosed) return;
      }
      _cursor.page = result.page;
      emit(ParkingKycLoaded(kycs: result.items, pageInfo: PageInfo.of(result)));
    } catch (e) {
      if (_cursor.isStale(seq) || isClosed) return;
      final message =
          ActionResult.fromError(e, 'Could not load parking KYC records. Please try again.').message;
      final now = state;
      if (now is ParkingKycLoaded) {
        _cursor.page = now.pageInfo.page;
        emit(now.copyWith(refreshing: false, refreshError: message));
      } else {
        emit(ParkingKycError(message));
      }
    }
  }

  Future<bool> verifyParkingKyc(String kycId, String status, {String? reason}) async {
    try {
      final ok = await repo.verifyParkingKyc(kycId, status, reason: reason);
      if (ok) await _load();
      return ok;
    } catch (_) {
      return false;
    }
  }
}
