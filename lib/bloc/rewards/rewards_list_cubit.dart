import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../models/admin_extra_models.dart';
import '../../models/admin_page.dart';
import '../paging.dart';

/// Fetches one page for the current [filter] and [search].
typedef RewardsPageFetcher<T> = Future<AdminPage<T>> Function({
  String? filter,
  String? search,
  required int page,
  required int limit,
});

class RewardsListState<T> extends Equatable {
  final List<T> items;
  final PageInfo pageInfo;
  final bool loading; // first load, nothing to show yet
  final bool refreshing; // reloading with rows on screen
  final String? error;
  final bool loaded;

  const RewardsListState({
    this.items = const [],
    this.pageInfo = const PageInfo(),
    this.loading = false,
    this.refreshing = false,
    this.error,
    this.loaded = false,
  });

  @override
  List<Object?> get props => [items, pageInfo, loading, refreshing, error, loaded];
}

/// Server-paginated list used by each tab of the Wala Rewards page
/// (payouts, streaks, scratch cards, ledger). Same paging rules as the
/// other admin lists: stale answers dropped, page clamped after removals.
class RewardsListCubit<T> extends Cubit<RewardsListState<T>> {
  final RewardsPageFetcher<T> fetch;

  RewardsListCubit({required this.fetch, String? initialFilter})
      : _filter = initialFilter,
        super(RewardsListState<T>());

  String? _filter;
  String? _search;
  final _cursor = PageCursor();

  String? get filter => _filter;
  String? get search => _search;

  Future<void> load({String? filter, String? search, bool keepFilter = false}) {
    if (!keepFilter) _filter = (filter == null || filter.isEmpty) ? null : filter;
    _search = (search == null || search.trim().isEmpty) ? null : search.trim();
    _cursor.page = 1;
    return _load();
  }

  Future<void> setFilter(String? filter) => load(filter: filter, search: _search);
  Future<void> setSearch(String search) => load(search: search, keepFilter: true);

  Future<void> goToPage(int page) {
    _cursor.page = _cursor.clampTo(page, state.pageInfo);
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
    emit(RewardsListState<T>(
      items: state.items,
      pageInfo: state.pageInfo,
      loading: !state.loaded,
      refreshing: state.loaded,
      loaded: state.loaded,
    ));
    try {
      var result = await fetch(filter: _filter, search: _search, page: _cursor.page, limit: _cursor.limit);
      if (_cursor.isStale(seq) || isClosed) return;
      if (_cursor.overshot(result)) {
        _cursor.page = result.totalPages;
        result = await fetch(filter: _filter, search: _search, page: _cursor.page, limit: _cursor.limit);
        if (_cursor.isStale(seq) || isClosed) return;
      }
      _cursor.page = result.page;
      emit(RewardsListState<T>(items: result.items, pageInfo: PageInfo.of(result), loaded: true));
    } catch (e) {
      if (_cursor.isStale(seq) || isClosed) return;
      emit(RewardsListState<T>(
        items: state.items,
        pageInfo: state.pageInfo,
        loaded: state.loaded,
        error: ActionResult.fromError(e, 'Could not load this list. Please try again.').message,
      ));
    }
  }
}
