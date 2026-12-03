import 'package:flutter_bloc/flutter_bloc.dart';
import '../../models/admin_extra_models.dart';
import '../../models/admin_page.dart';
import '../paging.dart';
import 'users_repo.dart';
import 'users_state.dart';

class UsersCubit extends Cubit<UsersState> {
  final UsersRepo repo;

  UsersCubit({required this.repo}) : super(UsersInitial());

  // Last filters and page, so refreshing after an action keeps what the admin chose.
  String? _search;
  String? _status;
  String? _role;
  final _cursor = PageCursor();

  String? get search => _search;
  String? get status => _status;
  String? get role => _role;

  /// Applies new filters and goes back to page 1.
  Future<void> fetchUsers({String? search, String? status, String? role}) {
    _search = (search == null || search.trim().isEmpty) ? null : search.trim();
    _status = (status == null || status.isEmpty) ? null : status;
    _role = (role == null || role.isEmpty) ? null : role;
    _cursor.page = 1;
    return _load();
  }

  Future<void> goToPage(int page) {
    final s = state;
    _cursor.page = _cursor.clampTo(page, s is UsersLoaded ? s.pageInfo : null);
    return _load();
  }

  Future<void> setPageSize(int limit) {
    if (limit == _cursor.limit) return Future.value();
    _cursor.limit = limit;
    _cursor.page = 1;
    return _load();
  }

  /// Reload the current page with the current filters.
  Future<void> refresh() => _load();

  Future<void> _load() async {
    final seq = _cursor.begin();
    final current = state;
    emit(current is UsersLoaded ? current.copyWith(refreshing: true, clearError: true) : UsersLoading());
    try {
      var result = await repo.getUsers(
          search: _search, status: _status, role: _role, page: _cursor.page, limit: _cursor.limit);
      if (_cursor.isStale(seq) || isClosed) return;
      if (_cursor.overshot(result)) {
        _cursor.page = result.totalPages;
        result = await repo.getUsers(
            search: _search, status: _status, role: _role, page: _cursor.page, limit: _cursor.limit);
        if (_cursor.isStale(seq) || isClosed) return;
      }
      _cursor.page = result.page;
      emit(UsersLoaded(users: result.items, pageInfo: PageInfo.of(result)));
    } catch (e) {
      if (_cursor.isStale(seq) || isClosed) return;
      final message = ActionResult.fromError(e, 'Could not load users. Please try again.').message;
      final now = state;
      if (now is UsersLoaded) {
        _cursor.page = now.pageInfo.page;
        emit(now.copyWith(refreshing: false, refreshError: message));
      } else {
        emit(UsersError(message));
      }
    }
  }

  Future<bool> updateUserStatus(String userId, String status, {String? reason}) async {
    try {
      final ok = await repo.updateUserStatus(userId, status, reason: reason);
      if (ok) await _load();
      return ok;
    } catch (_) {
      return false;
    }
  }

  Future<AdminUserDetails> getUserDetails(String userId) => repo.getUserDetails(userId);

  Future<ActionResult> updateUserDetails(String userId, Map<String, dynamic> data) async {
    final result = await repo.updateUserDetails(userId, data);
    if (result.ok) await _load();
    return result;
  }

  Future<ActionResult> deleteUser(String userId) async {
    final result = await repo.deleteUser(userId);
    if (result.ok) await _load();
    return result;
  }
}
