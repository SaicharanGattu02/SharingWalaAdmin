import '../../models/admin_extra_models.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'communities_repo.dart';
import 'communities_state.dart';

class CommunitiesCubit extends Cubit<CommunitiesState> {
  final CommunitiesRepo repo;

  CommunitiesCubit({required this.repo}) : super(CommunitiesInitial());

  Future<void> fetchCommunities() async {
    emit(CommunitiesLoading());
    try {
      final list = await repo.getCommunities();
      emit(CommunitiesLoaded(communities: list));
    } catch (e) {
      emit(CommunitiesError(ActionResult.fromError(e, 'Could not load data. Pull down or tap Retry.').message));
    }
  }

  Future<bool> createCommunity(Map<String, dynamic> data) async {
    try {
      final ok = await repo.createCommunity(data);
      if (ok) {
        await fetchCommunities();
      }
      return ok;
    } catch (_) {
      return false;
    }
  }

  Future<ActionResult> updateCommunity(String id, Map<String, dynamic> data) async {
    final result = await repo.updateCommunity(id, data);
    if (result.ok) await fetchCommunities();
    return result;
  }

  Future<ActionResult> deleteCommunity(String id) async {
    final result = await repo.deleteCommunity(id);
    if (result.ok) await fetchCommunities();
    return result;
  }
}
