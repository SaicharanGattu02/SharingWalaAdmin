import 'package:equatable/equatable.dart';
import '../../models/admin_models.dart';
import '../../models/admin_page.dart';

abstract class StaffState extends Equatable {
  const StaffState();

  @override
  List<Object?> get props => [];
}

class StaffInitial extends StaffState {}

class StaffLoading extends StaffState {}

class StaffLoaded extends StaffState {
  final List<AdminStaffItem> staff;

  /// The current page of the audit log, paged separately from the staff list.
  final List<AdminAuditLogItem> auditLogs;
  final PageInfo logsPage;

  /// Another audit-log page is loading; the current rows stay visible.
  final bool logsRefreshing;

  /// The last audit-log page change failed; the old rows are still shown.
  final String? logsError;

  const StaffLoaded({
    required this.staff,
    required this.auditLogs,
    this.logsPage = const PageInfo(limit: 30),
    this.logsRefreshing = false,
    this.logsError,
  });

  StaffLoaded copyWith({
    List<AdminStaffItem>? staff,
    List<AdminAuditLogItem>? auditLogs,
    PageInfo? logsPage,
    bool? logsRefreshing,
    String? logsError,
    bool clearLogsError = false,
  }) =>
      StaffLoaded(
        staff: staff ?? this.staff,
        auditLogs: auditLogs ?? this.auditLogs,
        logsPage: logsPage ?? this.logsPage,
        logsRefreshing: logsRefreshing ?? this.logsRefreshing,
        logsError: clearLogsError ? null : (logsError ?? this.logsError),
      );

  @override
  List<Object?> get props => [staff, auditLogs, logsPage, logsRefreshing, logsError];
}

class StaffError extends StaffState {
  final String message;
  const StaffError(this.message);

  @override
  List<Object?> get props => [message];
}
