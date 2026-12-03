import 'package:equatable/equatable.dart';
import '../../models/admin_models.dart';
import '../../models/admin_page.dart';

abstract class CommunitiesState extends Equatable {
  const CommunitiesState();

  @override
  List<Object?> get props => [];
}

class CommunitiesInitial extends CommunitiesState {}

class CommunitiesLoading extends CommunitiesState {}

class CommunitiesLoaded extends CommunitiesState {
  final List<AdminCommunityItem> communities;
  final PageInfo pageInfo;

  /// Another page / search is loading; the current cards stay visible.
  final bool refreshing;

  /// The last page change / refresh failed; the old cards are still shown.
  final String? refreshError;

  const CommunitiesLoaded({
    required this.communities,
    this.pageInfo = const PageInfo(),
    this.refreshing = false,
    this.refreshError,
  });

  CommunitiesLoaded copyWith({bool? refreshing, String? refreshError, bool clearError = false}) => CommunitiesLoaded(
        communities: communities,
        pageInfo: pageInfo,
        refreshing: refreshing ?? this.refreshing,
        refreshError: clearError ? null : (refreshError ?? this.refreshError),
      );

  @override
  List<Object?> get props => [communities, pageInfo, refreshing, refreshError];
}

class CommunitiesError extends CommunitiesState {
  final String message;
  const CommunitiesError(this.message);

  @override
  List<Object?> get props => [message];
}
