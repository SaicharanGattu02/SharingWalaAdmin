import 'package:equatable/equatable.dart';
import '../../models/admin_models.dart';
import '../../models/admin_page.dart';

abstract class ParkingKycState extends Equatable {
  const ParkingKycState();

  @override
  List<Object?> get props => [];
}

class ParkingKycInitial extends ParkingKycState {}

class ParkingKycLoading extends ParkingKycState {}

class ParkingKycLoaded extends ParkingKycState {
  final List<AdminParkingKycItem> kycs;
  final PageInfo pageInfo;
  final bool refreshing;
  final String? refreshError;

  const ParkingKycLoaded({
    required this.kycs,
    this.pageInfo = const PageInfo(),
    this.refreshing = false,
    this.refreshError,
  });

  ParkingKycLoaded copyWith({
    bool? refreshing,
    String? refreshError,
    bool clearError = false,
  }) =>
      ParkingKycLoaded(
        kycs: kycs,
        pageInfo: pageInfo,
        refreshing: refreshing ?? this.refreshing,
        refreshError: clearError ? null : (refreshError ?? this.refreshError),
      );

  @override
  List<Object?> get props => [kycs, pageInfo, refreshing, refreshError];
}

class ParkingKycError extends ParkingKycState {
  final String message;
  const ParkingKycError(this.message);

  @override
  List<Object?> get props => [message];
}
