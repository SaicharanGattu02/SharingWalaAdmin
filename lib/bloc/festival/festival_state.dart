import 'package:equatable/equatable.dart';

enum FestivalStatus { initial, loading, loaded, saving, saved, failure }

class FestivalState extends Equatable {
  final FestivalStatus status;
  final Map<String, dynamic>? data;
  final String? errorMessage;
  const FestivalState(this.status, {this.data, this.errorMessage});
  bool get busy =>
      status == FestivalStatus.loading || status == FestivalStatus.saving;

  @override
  List<Object?> get props => [status, data, errorMessage];
}
