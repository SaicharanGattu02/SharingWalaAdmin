import '../../models/admin_page.dart';
import '../../models/homestay_admin_models.dart';

/// Current list filters, kept by the cubit so every refresh reuses them.
class HomeStayAdminFilters {
  final String staysStatus; // ALL | ACTIVE | INACTIVE | SUSPENDED
  final String staysSearch;
  final int staysPage;
  final int staysLimit;
  final String bookingsStatus; // ALL | PENDING | UPCOMING | CONFIRMED | CHECKED_IN | COMPLETED | CANCELLED | REJECTED
  final String bookingsSearch;
  final int bookingsPage;
  final int bookingsLimit;
  final String? stayId;
  final String? stayTitle;

  const HomeStayAdminFilters({
    this.staysStatus = 'ALL',
    this.staysSearch = '',
    this.staysPage = 1,
    this.staysLimit = 20,
    this.bookingsStatus = 'ALL',
    this.bookingsSearch = '',
    this.bookingsPage = 1,
    this.bookingsLimit = 20,
    this.stayId,
    this.stayTitle,
  });

  HomeStayAdminFilters copyWith({
    String? staysStatus,
    String? staysSearch,
    int? staysPage,
    int? staysLimit,
    String? bookingsStatus,
    String? bookingsSearch,
    int? bookingsPage,
    int? bookingsLimit,
    String? stayId,
    String? stayTitle,
    bool clearStay = false,
  }) =>
      HomeStayAdminFilters(
        staysStatus: staysStatus ?? this.staysStatus,
        staysSearch: staysSearch ?? this.staysSearch,
        staysPage: staysPage ?? this.staysPage,
        staysLimit: staysLimit ?? this.staysLimit,
        bookingsStatus: bookingsStatus ?? this.bookingsStatus,
        bookingsSearch: bookingsSearch ?? this.bookingsSearch,
        bookingsPage: bookingsPage ?? this.bookingsPage,
        bookingsLimit: bookingsLimit ?? this.bookingsLimit,
        stayId: clearStay ? null : (stayId ?? this.stayId),
        stayTitle: clearStay ? null : (stayTitle ?? this.stayTitle),
      );
}

abstract class HomeStayAdminState {
  final HomeStayAdminFilters filters;
  const HomeStayAdminState(this.filters);
}

class HomeStayAdminInitial extends HomeStayAdminState {
  const HomeStayAdminInitial() : super(const HomeStayAdminFilters());
}

class HomeStayAdminLoading extends HomeStayAdminState {
  const HomeStayAdminLoading(super.filters);
}

class HomeStayAdminLoaded extends HomeStayAdminState {
  final HomeStayAdminStats stats;
  final AdminPage<HomeStayAdminItem> staysPage;
  final AdminPage<HomeStayAdminBooking> bookingsPage;

  const HomeStayAdminLoaded(
    super.filters, {
    required this.stats,
    required this.staysPage,
    required this.bookingsPage,
  });
}

class HomeStayAdminError extends HomeStayAdminState {
  final String message;
  const HomeStayAdminError(super.filters, this.message);
}
