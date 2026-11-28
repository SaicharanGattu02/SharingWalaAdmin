import 'package:equatable/equatable.dart';
import '../../models/admin_extra_models.dart';

abstract class BookingsState extends Equatable {
  const BookingsState();

  @override
  List<Object?> get props => [];
}

class BookingsInitial extends BookingsState {}

class BookingsLoading extends BookingsState {}

class BookingsLoaded extends BookingsState {
  final List<AdminBookingItem> bookings;
  final int total;
  final int page;
  final int totalPages;

  /// True while the next page is being fetched (list stays visible).
  final bool loadingMore;

  const BookingsLoaded({
    required this.bookings,
    required this.total,
    required this.page,
    required this.totalPages,
    this.loadingMore = false,
  });

  bool get hasMore => page < totalPages;

  BookingsLoaded copyWith({List<AdminBookingItem>? bookings, int? page, bool? loadingMore}) =>
      BookingsLoaded(
        bookings: bookings ?? this.bookings,
        total: total,
        page: page ?? this.page,
        totalPages: totalPages,
        loadingMore: loadingMore ?? this.loadingMore,
      );

  @override
  List<Object?> get props => [bookings, total, page, totalPages, loadingMore];
}

class BookingsError extends BookingsState {
  final String message;
  const BookingsError(this.message);

  @override
  List<Object?> get props => [message];
}
