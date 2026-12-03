import 'package:equatable/equatable.dart';
import '../../models/admin_models.dart';

abstract class RidesState extends Equatable {
  const RidesState();

  @override
  List<Object?> get props => [];
}

class RidesInitial extends RidesState {}

/// First load (nothing to show yet).
class RidesLoading extends RidesState {}

class RidesLoaded extends RidesState {
  final List<AdminRideItem> rides;
  final int page;
  final int limit;
  final int total;
  final int totalPages;

  /// True while another page / filter is loading; the current rows stay
  /// visible (dimmed) so the table doesn't jump.
  final bool refreshing;

  /// Set when a page change / refresh failed; the old rows are still shown.
  final String? refreshError;

  const RidesLoaded({
    required this.rides,
    this.page = 1,
    this.limit = 20,
    this.total = 0,
    this.totalPages = 1,
    this.refreshing = false,
    this.refreshError,
  });

  RidesLoaded copyWith({bool? refreshing, String? refreshError, bool clearError = false}) => RidesLoaded(
        rides: rides,
        page: page,
        limit: limit,
        total: total,
        totalPages: totalPages,
        refreshing: refreshing ?? this.refreshing,
        refreshError: clearError ? null : (refreshError ?? this.refreshError),
      );

  @override
  List<Object?> get props => [rides, page, limit, total, totalPages, refreshing, refreshError];
}

class RidesError extends RidesState {
  final String message;
  const RidesError(this.message);

  @override
  List<Object?> get props => [message];
}
