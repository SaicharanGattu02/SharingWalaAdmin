import 'package:flutter_bloc/flutter_bloc.dart';
import '../../models/admin_extra_models.dart';
import '../../models/admin_page.dart';
import '../paging.dart';
import 'communities_repo.dart';
import 'communities_state.dart';

class CommunitiesCubit extends Cubit<CommunitiesState> {
  final CommunitiesRepo repo;

  CommunitiesCubit({required this.repo}) : super(CommunitiesInitial());

  // Last search and page, so a refresh after create / edit / delete keeps
  // the admin where they were.
  String? _search;
  final _cursor = PageCursor();

  String? get search => _search;

  /// Applies a search (or none) and goes back to page 1.
  Future<void> fetchCommunities({String? search}) {
    _search = (search == null || search.trim().isEmpty) ? null : search.trim();
    _cursor.page = 1;
    return _load();
  }

  Future<void> goToPage(int page) {
    final s = state;
    _cursor.page = _cursor.clampTo(page, s is CommunitiesLoaded ? s.pageInfo : null);
    return _load();
  }

  Future<void> setPageSize(int limit) {
    if (limit == _cursor.limit) return Future.value();
    _cursor.limit = limit;
    _cursor.page = 1;
    return _load();
  }

  /// Reloads the current page with the current search.
  Future<void> refresh() => _load();

  Future<void> _load() async {
    final seq = _cursor.begin();
    final current = state;
    emit(current is CommunitiesLoaded ? current.copyWith(refreshing: true, clearError: true) : CommunitiesLoading());
    try {
      var result = await repo.getCommunities(search: _search, page: _cursor.page, limit: _cursor.limit);
      if (_cursor.isStale(seq) || isClosed) return;
      if (_cursor.overshot(result)) {
        _cursor.page = result.totalPages;
        result = await repo.getCommunities(search: _search, page: _cursor.page, limit: _cursor.limit);
        if (_cursor.isStale(seq) || isClosed) return;
      }
      _cursor.page = result.page;
      emit(CommunitiesLoaded(communities: result.items, pageInfo: PageInfo.of(result)));
    } catch (e) {
      if (_cursor.isStale(seq) || isClosed) return;
      final message = ActionResult.fromError(e, 'Could not load communities. Please try again.').message;
      final now = state;
      if (now is CommunitiesLoaded) {
        _cursor.page = now.pageInfo.page;
        emit(now.copyWith(refreshing: false, refreshError: message));
      } else {
        emit(CommunitiesError(message));
      }
    }
  }

  Future<bool> createCommunity(Map<String, dynamic> data) async {
    try {
      final ok = await repo.createCommunity(data);
      if (ok) await refresh();
      return ok;
    } catch (_) {
      return false;
    }
  }

  Future<ActionResult> updateCommunity(String id, Map<String, dynamic> data) async {
    final result = await repo.updateCommunity(id, data);
    if (result.ok) await refresh();
    return result;
  }

  Future<ActionResult> deleteCommunity(String id) async {
    final result = await repo.deleteCommunity(id);
    if (result.ok) await refresh();
    return result;
  }
}
