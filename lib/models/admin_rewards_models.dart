// Driver Rewards (5-day streak, scratch cards, Wala Wallet) admin models.
// 1,000 Wala Coins = ₹100.

int _int(dynamic v, [int d = 0]) => v is num ? v.toInt() : int.tryParse('${v ?? ''}') ?? d;
double _double(dynamic v) => v is num ? v.toDouble() : double.tryParse('${v ?? ''}') ?? 0;
Map<String, dynamic> _map(dynamic v) => v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};
DateTime? _date(dynamic v) => v == null ? null : DateTime.tryParse('$v')?.toLocal();
String? _str(dynamic v) => (v == null || '$v'.isEmpty) ? null : '$v';

double coinsToRupees(int coins) => coins / 10;

String formatCoins(int coins) {
  final s = coins.abs().toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
    buf.write(s[i]);
  }
  return '${coins < 0 ? '-' : ''}$buf';
}

String formatRupees(num v) => '₹${v.toStringAsFixed(2)}';

class RewardsUser {
  final String id;
  final String displayName;
  final String username;
  final String phone;
  final String? avatarUrl;

  const RewardsUser({
    required this.id,
    required this.displayName,
    required this.username,
    required this.phone,
    this.avatarUrl,
  });

  factory RewardsUser.fromJson(Map<String, dynamic> j) => RewardsUser(
        id: '${j['id'] ?? ''}',
        displayName: '${j['displayName'] ?? j['username'] ?? 'Unknown'}',
        username: '${j['username'] ?? ''}',
        phone: '${j['phone'] ?? ''}',
        avatarUrl: _str(j['avatarUrl']),
      );

  static RewardsUser? maybe(dynamic v) => v is Map ? RewardsUser.fromJson(Map<String, dynamic>.from(v)) : null;
}

class RewardsDailyPoint {
  final String date;
  final int cardsIssued;
  final int coinsIssued;
  final int coinsRedeemed;

  const RewardsDailyPoint(this.date, this.cardsIssued, this.coinsIssued, this.coinsRedeemed);

  factory RewardsDailyPoint.fromJson(Map<String, dynamic> j) => RewardsDailyPoint(
        '${j['date']}',
        _int(j['cardsIssued']),
        _int(j['coinsIssued']),
        _int(j['coinsRedeemed']),
      );
}

class RewardsStats {
  final int coinsIssued;
  final int coinsRedeemed;
  final int coinsRefunded;
  final int coinsAdjusted;
  final int coinsOutstanding;
  final double outstandingRupees;
  final int lockedInUnscratchedCards;
  final int pendingPayoutCount;
  final double pendingPayoutRupees;
  final int paidPayoutCount;
  final double paidPayoutRupees;
  final int failedPayoutCount;
  final int cardsTotal;
  final int cardsScratched;
  final int cardsUnscratched;
  final Map<String, int> tierDistribution;
  final int activeStreakDrivers;
  final int cyclesCompletedToday;
  final int driversOnFinalDay;
  final List<RewardsDailyPoint> daily;

  const RewardsStats({
    required this.coinsIssued,
    required this.coinsRedeemed,
    required this.coinsRefunded,
    required this.coinsAdjusted,
    required this.coinsOutstanding,
    required this.outstandingRupees,
    required this.lockedInUnscratchedCards,
    required this.pendingPayoutCount,
    required this.pendingPayoutRupees,
    required this.paidPayoutCount,
    required this.paidPayoutRupees,
    required this.failedPayoutCount,
    required this.cardsTotal,
    required this.cardsScratched,
    required this.cardsUnscratched,
    required this.tierDistribution,
    required this.activeStreakDrivers,
    required this.cyclesCompletedToday,
    required this.driversOnFinalDay,
    required this.daily,
  });

  factory RewardsStats.fromJson(Map<String, dynamic> j) {
    final coins = _map(j['coins']);
    final payouts = _map(j['payouts']);
    final cards = _map(j['cards']);
    final streaks = _map(j['streaks']);
    final tiers = _map(cards['tierDistribution']);
    return RewardsStats(
      coinsIssued: _int(coins['issued']),
      coinsRedeemed: _int(coins['redeemed']),
      coinsRefunded: _int(coins['refunded']),
      coinsAdjusted: _int(coins['adjusted']),
      coinsOutstanding: _int(coins['outstanding']),
      outstandingRupees: _double(coins['outstandingRupees']),
      lockedInUnscratchedCards: _int(coins['lockedInUnscratchedCards']),
      pendingPayoutCount: _int(payouts['pendingCount']),
      pendingPayoutRupees: _double(payouts['pendingRupees']),
      paidPayoutCount: _int(payouts['paidCount']),
      paidPayoutRupees: _double(payouts['paidRupees']),
      failedPayoutCount: _int(payouts['failedCount']),
      cardsTotal: _int(cards['total']),
      cardsScratched: _int(cards['scratched']),
      cardsUnscratched: _int(cards['unscratched']),
      tierDistribution: tiers.map((k, v) => MapEntry(k, _int(v))),
      activeStreakDrivers: _int(streaks['activeDrivers']),
      cyclesCompletedToday: _int(streaks['cyclesCompletedToday']),
      driversOnFinalDay: _int(streaks['driversOnFinalDay']),
      daily: ((j['daily'] as List?) ?? const []).map((e) => RewardsDailyPoint.fromJson(_map(e))).toList(),
    );
  }
}

/// A wallet ledger row (also used for redemptions / payouts).
class AdminWalletTx {
  final String id;
  final String userId;
  final RewardsUser? user;
  final int coinsDelta;
  final double rupeeEquivalent;
  final String type; // STREAK_REWARD | REDEMPTION | REDEMPTION_REFUND | ADMIN_ADJUSTMENT
  final String description;
  final String? payoutUpiId;
  final String? payoutStatus; // PENDING | PAID | FAILED
  final String? payoutReference;
  final DateTime? payoutProcessedAt;
  final String? adminNote;
  final DateTime timestamp;

  const AdminWalletTx({
    required this.id,
    required this.userId,
    this.user,
    required this.coinsDelta,
    required this.rupeeEquivalent,
    required this.type,
    required this.description,
    this.payoutUpiId,
    this.payoutStatus,
    this.payoutReference,
    this.payoutProcessedAt,
    this.adminNote,
    required this.timestamp,
  });

  bool get isPendingPayout => type == 'REDEMPTION' && payoutStatus == 'PENDING';

  String get typeLabel => switch (type) {
        'REDEMPTION' => 'Redemption',
        'REDEMPTION_REFUND' => 'Refund',
        'ADMIN_ADJUSTMENT' => 'Adjustment',
        _ => 'Streak reward',
      };

  factory AdminWalletTx.fromJson(Map<String, dynamic> j) => AdminWalletTx(
        id: '${j['id']}',
        userId: '${j['userId'] ?? ''}',
        user: RewardsUser.maybe(j['user']),
        coinsDelta: _int(j['coinsDelta']),
        rupeeEquivalent: _double(j['rupeeEquivalent']),
        type: '${j['type'] ?? ''}',
        description: '${j['description'] ?? ''}',
        payoutUpiId: _str(j['payoutUpiId']),
        payoutStatus: _str(j['payoutStatus']),
        payoutReference: _str(j['payoutReference']),
        payoutProcessedAt: _date(j['payoutProcessedAt']),
        adminNote: _str(j['adminNote']),
        timestamp: _date(j['timestamp']) ?? DateTime.now(),
      );
}

class AdminScratchCard {
  final String id;
  final String userId;
  final RewardsUser? user;
  final int coinAmount;
  final bool isScratched;
  final String? sourceRideId;
  final DateTime? createdAt;
  final DateTime? scratchedAt;

  const AdminScratchCard({
    required this.id,
    required this.userId,
    this.user,
    required this.coinAmount,
    required this.isScratched,
    this.sourceRideId,
    this.createdAt,
    this.scratchedAt,
  });

  factory AdminScratchCard.fromJson(Map<String, dynamic> j) => AdminScratchCard(
        id: '${j['id']}',
        userId: '${j['userId'] ?? ''}',
        user: RewardsUser.maybe(j['user']),
        coinAmount: _int(j['coinAmount']),
        isScratched: j['isScratched'] == true,
        sourceRideId: _str(j['sourceRideId']),
        createdAt: _date(j['createdAt']),
        scratchedAt: _date(j['scratchedAt']),
      );
}

class AdminDriverStreak {
  final String userId;
  final RewardsUser? user;
  final int currentStreak;
  final int target;
  final bool todayUpCompleted;
  final bool todayDownCompleted;
  final String? lastUpdatedDate;

  const AdminDriverStreak({
    required this.userId,
    this.user,
    required this.currentStreak,
    required this.target,
    required this.todayUpCompleted,
    required this.todayDownCompleted,
    this.lastUpdatedDate,
  });

  factory AdminDriverStreak.fromJson(Map<String, dynamic> j) => AdminDriverStreak(
        userId: '${j['userId'] ?? ''}',
        user: RewardsUser.maybe(j['user']),
        currentStreak: _int(j['currentStreak']),
        target: _int(j['target'], 5),
        todayUpCompleted: j['todayUpCompleted'] == true,
        todayDownCompleted: j['todayDownCompleted'] == true,
        lastUpdatedDate: _str(j['lastUpdatedDate']),
      );
}

class AdminUserRewards {
  final RewardsUser user;
  final int balanceCoins;
  final AdminDriverStreak? streak;
  final List<AdminScratchCard> scratchCards;
  final List<AdminWalletTx> transactions;

  const AdminUserRewards({
    required this.user,
    required this.balanceCoins,
    this.streak,
    required this.scratchCards,
    required this.transactions,
  });

  factory AdminUserRewards.fromJson(Map<String, dynamic> j) {
    final user = RewardsUser.fromJson(_map(j['user']));
    return AdminUserRewards(
      user: user,
      balanceCoins: _int(_map(j['balance'])['coins']),
      streak: j['streak'] is Map ? AdminDriverStreak.fromJson({..._map(j['streak']), 'userId': user.id}) : null,
      scratchCards: ((j['scratchCards'] as List?) ?? const []).map((e) => AdminScratchCard.fromJson(_map(e))).toList(),
      transactions: ((j['transactions'] as List?) ?? const []).map((e) => AdminWalletTx.fromJson(_map(e))).toList(),
    );
  }
}
