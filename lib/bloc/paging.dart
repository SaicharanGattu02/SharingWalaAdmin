import '../models/admin_page.dart';

/// Page, page size and request ordering for a server-paginated list cubit.
///
/// Each load calls [begin] and checks [isStale] when the answer arrives, so a
/// slow answer to an older request (an earlier page or filter the admin has
/// already moved away from) is dropped instead of overwriting newer rows.
class PageCursor {
  int page = 1;
  int limit = 20;
  int _seq = 0;

  int begin() => ++_seq;
  bool isStale(int seq) => seq != _seq;

  /// Clamps [target] to the pages that exist in [info].
  int clampTo(int target, PageInfo? info) {
    final max = (info?.totalPages ?? target) < 1 ? 1 : (info?.totalPages ?? target);
    return target.clamp(1, max);
  }

  /// True when [result] came back empty because the requested page is past
  /// the last one (e.g. rows were removed or filtered away).
  bool overshot(AdminPage<dynamic> result) =>
      result.items.isEmpty && page > 1 && result.totalPages < page;
}
