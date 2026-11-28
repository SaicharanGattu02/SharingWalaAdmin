import '../../models/admin_extra_models.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'pricing_repo.dart';
import 'pricing_state.dart';

class PricingCubit extends Cubit<PricingState> {
  final PricingRepo repo;

  PricingCubit({required this.repo}) : super(PricingInitial());

  Future<void> fetchPricingRules() async {
    emit(PricingLoading());
    try {
      final list = await repo.getPricingRules();
      emit(PricingLoaded(rules: list));
    } catch (e) {
      emit(PricingError(ActionResult.fromError(e, 'Could not load data. Pull down or tap Retry.').message));
    }
  }

  Future<bool> updatePricingRule(String id, Map<String, dynamic> data) async {
    try {
      final ok = await repo.updatePricingRule(id, data);
      if (ok) {
        await fetchPricingRules();
      }
      return ok;
    } catch (_) {
      return false;
    }
  }

  Future<ActionResult> createPricingRule(Map<String, dynamic> data) async {
    final result = await repo.createPricingRule(data);
    if (result.ok) await fetchPricingRules();
    return result;
  }

  Future<ActionResult> deletePricingRule(String id) async {
    final result = await repo.deletePricingRule(id);
    if (result.ok) await fetchPricingRules();
    return result;
  }
}
