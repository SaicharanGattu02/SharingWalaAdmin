import 'package:equatable/equatable.dart';
import '../../models/admin_models.dart';
import '../../models/admin_page.dart';

abstract class ReportsState extends Equatable {
  const ReportsState();

  @override
  List<Object?> get props => [];
}

class ReportsInitial extends ReportsState {}

class ReportsLoading extends ReportsState {}

class ReportsLoaded extends ReportsState {
  final List<AdminReportItem> reports;
  final List<AdminSosIncidentItem> sosIncidents;
  final AppUpdateConfigModel? appConfig;
  final PageInfo pageInfo;

  /// Another page / filter of reports is loading; current rows stay visible.
  final bool refreshing;

  /// The last page change / refresh failed; the old rows are still shown.
  final String? refreshError;

  const ReportsLoaded({
    required this.reports,
    this.sosIncidents = const [],
    this.appConfig,
    this.pageInfo = const PageInfo(),
    this.refreshing = false,
    this.refreshError,
  });

  ReportsLoaded copyWith({
    List<AdminReportItem>? reports,
    List<AdminSosIncidentItem>? sosIncidents,
    AppUpdateConfigModel? appConfig,
    PageInfo? pageInfo,
    bool? refreshing,
    String? refreshError,
    bool clearError = false,
  }) {
    return ReportsLoaded(
      reports: reports ?? this.reports,
      sosIncidents: sosIncidents ?? this.sosIncidents,
      appConfig: appConfig ?? this.appConfig,
      pageInfo: pageInfo ?? this.pageInfo,
      refreshing: refreshing ?? this.refreshing,
      refreshError: clearError ? null : (refreshError ?? this.refreshError),
    );
  }

  @override
  List<Object?> get props => [reports, sosIncidents, appConfig, pageInfo, refreshing, refreshError];
}

class ReportsError extends ReportsState {
  final String message;
  const ReportsError(this.message);

  @override
  List<Object?> get props => [message];
}

