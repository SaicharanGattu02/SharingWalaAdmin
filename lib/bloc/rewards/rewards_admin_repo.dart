import '../../core/remote_data_source/admin_remote_data_source.dart';
import '../../models/admin_extra_models.dart';
import '../../models/admin_page.dart';
import '../../models/admin_rewards_models.dart';

class RewardsAdminRepo {
  final AdminRemoteDataSource remoteDataSource;

  RewardsAdminRepo({required this.remoteDataSource});

  Future<RewardsStats> getStats() => remoteDataSource.getRewardsStats();

  Future<AdminPage<AdminWalletTx>> getRedemptions({String? status, String? search, int page = 1, int limit = 20}) =>
      remoteDataSource.getRewardsRedemptions(status: status, search: search, page: page, limit: limit);

  Future<ActionResult> markPayoutPaid(String id, {required String reference, String? note}) =>
      remoteDataSource.processRewardsRedemption(id, 'PAID', reference: reference, note: note);

  Future<ActionResult> markPayoutFailed(String id, {required String reason}) =>
      remoteDataSource.processRewardsRedemption(id, 'FAILED', note: reason);

  Future<AdminPage<AdminDriverStreak>> getStreaks({String? search, int? minStreak, int page = 1, int limit = 20}) =>
      remoteDataSource.getRewardsStreaks(search: search, minStreak: minStreak, page: page, limit: limit);

  Future<AdminPage<AdminScratchCard>> getScratchCards({String? status, String? search, int page = 1, int limit = 20}) =>
      remoteDataSource.getRewardsScratchCards(status: status, search: search, page: page, limit: limit);

  Future<AdminPage<AdminWalletTx>> getTransactions({String? type, String? search, int page = 1, int limit = 20}) =>
      remoteDataSource.getRewardsTransactions(type: type, search: search, page: page, limit: limit);

  Future<AdminUserRewards> getUserRewards(String userId) => remoteDataSource.getUserRewards(userId);

  Future<ActionResult> adjustCoins({required String userId, required int coins, required String reason}) =>
      remoteDataSource.adjustRewardsCoins(userId: userId, coins: coins, reason: reason);
}
