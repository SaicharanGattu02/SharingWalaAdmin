import 'package:equatable/equatable.dart';
import '../../models/admin_models.dart';

abstract class DashboardState extends Equatable {
  const DashboardState();

  @override
  List<Object?> get props => [];
}

class DashboardInitial extends DashboardState {}

class DashboardLoading extends DashboardState {}

class DashboardLoaded extends DashboardState {
  final DashboardStats stats;
  final DateTime updated;
  final bool refreshing;
  final String? warning;
  DashboardLoaded({
    required this.stats,
    DateTime? updated,
    this.refreshing = false,
    this.warning,
  }) : updated = updated ?? DateTime.now();

  @override
  List<Object?> get props => [stats, updated, refreshing, warning];
}

class DashboardError extends DashboardState {
  final String message;
  const DashboardError(this.message);

  @override
  List<Object?> get props => [message];
}
