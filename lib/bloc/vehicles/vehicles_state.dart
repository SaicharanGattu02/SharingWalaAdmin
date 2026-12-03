import 'package:equatable/equatable.dart';
import '../../models/admin_models.dart';
import '../../models/admin_page.dart';

abstract class VehiclesState extends Equatable {
  const VehiclesState();

  @override
  List<Object?> get props => [];
}

class VehiclesInitial extends VehiclesState {}

class VehiclesLoading extends VehiclesState {}

class VehiclesLoaded extends VehiclesState {
  final List<AdminVehicleItem> vehicles;
  final PageInfo pageInfo;

  /// Another page / filter is loading; the current rows stay visible.
  final bool refreshing;

  /// The last page change / refresh failed; the old rows are still shown.
  final String? refreshError;

  const VehiclesLoaded({
    required this.vehicles,
    this.pageInfo = const PageInfo(),
    this.refreshing = false,
    this.refreshError,
  });

  VehiclesLoaded copyWith({bool? refreshing, String? refreshError, bool clearError = false}) => VehiclesLoaded(
        vehicles: vehicles,
        pageInfo: pageInfo,
        refreshing: refreshing ?? this.refreshing,
        refreshError: clearError ? null : (refreshError ?? this.refreshError),
      );

  @override
  List<Object?> get props => [vehicles, pageInfo, refreshing, refreshError];
}

class VehiclesError extends VehiclesState {
  final String message;
  const VehiclesError(this.message);

  @override
  List<Object?> get props => [message];
}

