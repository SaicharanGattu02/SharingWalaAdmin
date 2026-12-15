import 'package:flutter_bloc/flutter_bloc.dart';
import 'festival_repo.dart';
import 'festival_state.dart';

class FestivalCubit extends Cubit<FestivalState> {
  final FestivalRepo repo;
  FestivalCubit({required this.repo})
    : super(const FestivalState(FestivalStatus.initial));

  Future<void> load() async {
    if (isClosed || state.busy) return;
    emit(const FestivalState(FestivalStatus.loading));
    try {
      final data = await repo.getFestival();
      if (!isClosed)
        emit(
          FestivalState(FestivalStatus.loaded, data: Map.unmodifiable(data)),
        );
    } catch (_) {
      if (!isClosed)
        emit(
          const FestivalState(
            FestivalStatus.failure,
            errorMessage: 'Could not load the festival settings.',
          ),
        );
    }
  }

  Future<void> save(Map<String, dynamic> data) async {
    if (isClosed || state.busy || state.data == null) return;
    final previous = state.data;
    emit(FestivalState(FestivalStatus.saving, data: previous));
    try {
      await repo.saveFestival(data);
      if (!isClosed)
        emit(FestivalState(FestivalStatus.saved, data: Map.unmodifiable(data)));
    } catch (_) {
      if (!isClosed)
        emit(
          FestivalState(
            FestivalStatus.failure,
            data: previous,
            errorMessage: 'Settings were not saved. Please retry.',
          ),
        );
    }
  }
}
