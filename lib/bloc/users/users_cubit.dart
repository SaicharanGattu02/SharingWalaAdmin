import 'package:flutter_bloc/flutter_bloc.dart';
import '../../models/admin_extra_models.dart';
import 'users_repo.dart';
import 'users_state.dart';

class UsersCubit extends Cubit<UsersState> {
  final UsersRepo repo;

  UsersCubit({required this.repo}) : super(UsersInitial());

  // Last filters, so refreshing after an action keeps what the admin chose.
  String? _search;
  String? _status;
  String? _role;

  Future<void> fetchUsers({String? search, String? status, String? role}) async {
    _search = search;
    _status = status;
    _role = role;
    await _load();
  }

  /// Reload with the current filters.
  Future<void> refresh() => _load();

  Future<void> _load() async {
    emit(UsersLoading());
    try {
      final users = await repo.getUsers(search: _search, status: _status, role: _role);
      emit(UsersLoaded(users: users));
    } catch (e) {
      emit(UsersError(ActionResult.fromError(e, 'Could not load data. Pull down or tap Retry.').message));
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
