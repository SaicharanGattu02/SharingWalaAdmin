import 'package:equatable/equatable.dart';
import '../../models/admin_models.dart';
import '../../models/admin_page.dart';

abstract class UsersState extends Equatable {
  const UsersState();

  @override
  List<Object?> get props => [];
}

class UsersInitial extends UsersState {}

class UsersLoading extends UsersState {}

class UsersLoaded extends UsersState {
  final List<AdminUserItem> users;
  final PageInfo pageInfo;

  /// Another page / filter is loading; the current rows stay visible.
  final bool refreshing;

  /// The last page change / refresh failed; the old rows are still shown.
  final String? refreshError;

  const UsersLoaded({
    required this.users,
    this.pageInfo = const PageInfo(),
    this.refreshing = false,
    this.refreshError,
  });

  UsersLoaded copyWith({bool? refreshing, String? refreshError, bool clearError = false}) => UsersLoaded(
        users: users,
        pageInfo: pageInfo,
        refreshing: refreshing ?? this.refreshing,
        refreshError: clearError ? null : (refreshError ?? this.refreshError),
      );

  @override
  List<Object?> get props => [users, pageInfo, refreshing, refreshError];
}

class UsersError extends UsersState {
  final String message;
  const UsersError(this.message);

  @override
  List<Object?> get props => [message];
}

