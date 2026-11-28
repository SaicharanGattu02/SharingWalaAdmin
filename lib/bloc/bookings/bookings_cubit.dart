import 'package:flutter_bloc/flutter_bloc.dart';
import '../../models/admin_extra_models.dart';
import 'bookings_repo.dart';
import 'bookings_state.dart';

class BookingsCubit extends Cubit<BookingsState> {
  final BookingsRepo repo;

  BookingsCubit({required this.repo}) : super(BookingsInitial());

  String? _status;
  String? _search;

  Future<void> fetchBookings({String? status, String? search}) async {
    _status = status;
    _search = search;
    emit(BookingsLoading());
    try {
      final page = await repo.getBookings(status: _status, search: _search);
      emit(BookingsLoaded(
        bookings: page.bookings,
        total: page.total,
        page: page.page,
        totalPages: page.totalPages,
      ));
    } catch (e) {
      emit(BookingsError(ActionResult.fromError(e, 'Could not load bookings.').message));
    }
  }

  Future<void> refresh() => fetchBookings(status: _status, search: _search);

  Future<void> loadMore() async {
    final current = state;
    if (current is! BookingsLoaded || !current.hasMore || current.loadingMore) return;
    emit(current.copyWith(loadingMore: true));
    try {
      final next = await repo.getBookings(status: _status, search: _search, page: current.page + 1);
      emit(current.copyWith(
        bookings: [...current.bookings, ...next.bookings],
        page: next.page,
        loadingMore: false,
      ));
    } catch (_) {
      emit(current.copyWith(loadingMore: false));
    }
  }

  Future<ActionResult> updateStatus(String id, String status, {String? adminNotes}) async {
    final result = await repo.updateBookingStatus(id, status, adminNotes: adminNotes);
    if (result.ok) await refresh();
    return result;
  }
}
