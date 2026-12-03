import 'package:equatable/equatable.dart';
import '../../models/admin_models.dart';
import '../../models/admin_page.dart';

abstract class DriversState extends Equatable {
  const DriversState();

  @override
  List<Object?> get props => [];
}

class DriversInitial extends DriversState {}

class DriversLoading extends DriversState {}

class DriversLoaded extends DriversState {
  final List<AdminDriverItem> drivers;
  final PageInfo pageInfo;

  /// Another page / filter is loading; the current rows stay visible.
  final bool refreshing;

  /// The last page change / refresh failed; the old rows are still shown.
  final String? refreshError;

  const DriversLoaded({
    required this.drivers,
    this.pageInfo = const PageInfo(),
    this.refreshing = false,
    this.refreshError,
  });

  DriversLoaded copyWith({bool? refreshing, String? refreshError, bool clearError = false}) => DriversLoaded(
        drivers: drivers,
        pageInfo: pageInfo,
        refreshing: refreshing ?? this.refreshing,
        refreshError: clearError ? null : (refreshError ?? this.refreshError),
      );

  @override
  List<Object?> get props => [drivers, pageInfo, refreshing, refreshError];
}

class DriversError extends DriversState {
  final String message;
  const DriversError(this.message);

  @override
  List<Object?> get props => [message];
}

