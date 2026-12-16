import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../bloc/rewards/rewards_admin_repo.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../models/admin_extra_models.dart';
import '../../../models/admin_rewards_models.dart';
import '../../../widgets/confirmation_dialog.dart';
import '../../../widgets/status_badge.dart';
import 'package:sharingwalaadmin/widgets/view_revision.dart';

final _dateTime = DateFormat('d MMM yyyy, h:mm a');
final _date = DateFormat('d MMM yyyy');

void showActionSnack(BuildContext context, ActionResult r) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    content: Text(r.message),
    backgroundColor: r.ok ? AppColors.success : AppColors.error,
  ));
}

// ------------------------------------------------------------ Mark paid

/// Asks for the UTR / UPI reference, then marks the payout PAID.
Future<ActionResult?> showMarkPaidDialog(BuildContext context, AdminWalletTx tx) {
  final repo = context.read<RewardsAdminRepo>();
  return showDialog<ActionResult>(
    context: context,
    builder: (_) => _MarkPaidDialog(tx: tx, repo: repo),
  );
}

class _MarkPaidDialog extends StatefulWidget {
  final AdminWalletTx tx;
  final RewardsAdminRepo repo;
  const _MarkPaidDialog({required this.tx, required this.repo});

  @override
  State<_MarkPaidDialog> createState() => _MarkPaidDialogState();
}

class _MarkPaidDialogState extends State<_MarkPaidDialog> {
  final _viewRevision = ViewRevision();

  final _ref = TextEditingController();
  final _note = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _viewRevision.dispose();
    _ref.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_ref.text.trim().length < 4) {
      _viewRevision.update(() => _error = 'Enter the UTR / transaction reference (at least 4 characters).');
      return;
    }
    _viewRevision.update(() {
      _busy = true;
      _error = null;
    });
    final r = await widget.repo.markPayoutPaid(widget.tx.id, reference: _ref.text.trim(), note: _note.text.trim());
    if (!mounted) return;
    if (r.ok) {
      Navigator.of(context).pop(r);
    } else {
      _viewRevision.update(() {
        _busy = false;
        _error = r.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: _viewRevision,
    builder: (context, _, _) => _buildContent(context),
  );

  Widget _buildContent(BuildContext context) {
    final tx = widget.tx;
    return AlertDialog(
      title: const Text('Mark payout as paid'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _kv('Driver', tx.user?.displayName ?? tx.userId),
            _kv('UPI ID', tx.payoutUpiId ?? '-', copy: true),
            _kv('Amount', '${formatRupees(tx.rupeeEquivalent.abs())}  (${formatCoins(tx.coinsDelta.abs())} coins)'),
            const SizedBox(height: 12),
            _step(1, 'Send ${formatRupees(tx.rupeeEquivalent.abs())} to the UPI ID above from your payments app.'),
            _step(2, 'Paste the UTR / transaction ID from that payment below.'),
            const SizedBox(height: 12),
            TextField(
              controller: _ref,
              enabled: !_busy,
              decoration: const InputDecoration(labelText: 'UTR / transaction reference *'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _note,
              enabled: !_busy,
              maxLength: 500,
              decoration: const InputDecoration(labelText: 'Note (optional)'),
            ),
            if (_error != null) Text(_error!, style: const TextStyle(color: AppColors.error)),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: _busy ? null : () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.success),
          onPressed: _busy ? null : _submit,
          child: _busy
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('Mark paid'),
        ),
      ],
    );
  }
}

// ------------------------------------------------------------ Mark failed

/// Confirms with a reason, marks the payout FAILED and refunds the coins.
Future<ActionResult?> confirmMarkFailed(BuildContext context, AdminWalletTx tx) async {
  final repo = context.read<RewardsAdminRepo>();
  final res = await showDialog<Map<String, dynamic>>(
    context: context,
    builder: (_) => ConfirmationDialog(
      title: 'Mark payout as failed?',
      message: '${formatRupees(tx.rupeeEquivalent.abs())} to ${tx.payoutUpiId ?? '-'} will be marked failed and '
          '${formatCoins(tx.coinsDelta.abs())} coins refunded to ${tx.user?.displayName ?? 'the driver'}\'s wallet.',
      confirmText: 'Mark failed & refund',
      confirmColor: AppColors.error,
      requireReason: true,
      reasonHint: 'Why did the payout fail? (e.g. invalid UPI ID)',
    ),
  );
  if (res?['confirmed'] != true) return null;
  return repo.markPayoutFailed(tx.id, reason: '${res!['reason']}');
}

// ------------------------------------------------------------ Adjust coins

/// Manual +/- coin adjustment for one driver.
Future<ActionResult?> showAdjustCoinsDialog(BuildContext context, {String? userId, String? userName}) {
  final repo = context.read<RewardsAdminRepo>();
  return showDialog<ActionResult>(
    context: context,
    builder: (_) => _AdjustCoinsDialog(repo: repo, userId: userId, userName: userName),
  );
}

class _AdjustCoinsDialog extends StatefulWidget {
  final RewardsAdminRepo repo;
  final String? userId;
  final String? userName;
  const _AdjustCoinsDialog({required this.repo, this.userId, this.userName});

  @override
  State<_AdjustCoinsDialog> createState() => _AdjustCoinsDialogState();
}

class _AdjustCoinsDialogState extends State<_AdjustCoinsDialog> {
  final _viewRevision = ViewRevision();

  late final _user = TextEditingController(text: widget.userId ?? '');
  final _coins = TextEditingController();
  final _reason = TextEditingController();
  bool _deduct = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _viewRevision.dispose();
    _user.dispose();
    _coins.dispose();
    _reason.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final amount = int.tryParse(_coins.text.trim()) ?? 0;
    if (_user.text.trim().isEmpty) return _viewRevision.update(() => _error = 'Enter the driver\'s user ID.');
    if (amount <= 0) return _viewRevision.update(() => _error = 'Enter a coin amount greater than 0.');
    if (_reason.text.trim().length < 5) return _viewRevision.update(() => _error = 'Give a reason (at least 5 characters).');
    _viewRevision.update(() {
      _busy = true;
      _error = null;
    });
    final r = await widget.repo.adjustCoins(
      userId: _user.text.trim(),
      coins: _deduct ? -amount : amount,
      reason: _reason.text.trim(),
    );
    if (!mounted) return;
    if (r.ok) {
      Navigator.of(context).pop(r);
    } else {
      _viewRevision.update(() {
        _busy = false;
        _error = r.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: _viewRevision,
    builder: (context, _, _) => _buildContent(context),
  );

  Widget _buildContent(BuildContext context) {
    final amount = int.tryParse(_coins.text.trim()) ?? 0;
    return AlertDialog(
      title: Text(widget.userName == null ? 'Adjust Wala Coins' : 'Adjust coins: ${widget.userName}'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.userId == null) ...[
              TextField(
                controller: _user,
                enabled: !_busy,
                decoration: const InputDecoration(labelText: 'Driver user ID *'),
              ),
              const SizedBox(height: 12),
            ],
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('Add coins'), icon: Icon(Icons.add)),
                ButtonSegment(value: true, label: Text('Deduct coins'), icon: Icon(Icons.remove)),
              ],
              selected: {_deduct},
              onSelectionChanged: _busy ? null : (s) => _viewRevision.update(() => _deduct = s.first),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _coins,
              enabled: !_busy,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              onChanged: (_) => _viewRevision.refresh(),
              decoration: InputDecoration(
                labelText: 'Coins *',
                helperText: amount > 0 ? '= ${formatRupees(coinsToRupees(amount))}' : '1,000 coins = ₹100',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _reason,
              enabled: !_busy,
              maxLength: 500,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Reason (recorded in the audit log) *'),
            ),
            if (_error != null) Text(_error!, style: const TextStyle(color: AppColors.error)),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: _busy ? null : () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: _deduct ? AppColors.error : AppColors.primary),
          onPressed: _busy ? null : _submit,
          child: _busy
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : Text(_deduct ? 'Deduct' : 'Add'),
        ),
      ],
    );
  }
}

// ------------------------------------------------------------ Driver detail

/// Full rewards picture for one driver: balance, streak, cards and ledger.
Future<void> showDriverRewardsDialog(BuildContext context, String userId, {VoidCallback? onChanged}) {
  final repo = context.read<RewardsAdminRepo>();
  return showDialog<void>(
    context: context,
    builder: (_) => RepositoryProvider.value(
      value: repo,
      child: _DriverRewardsDialog(userId: userId, onChanged: onChanged),
    ),
  );
}

class _DriverRewardsDialog extends StatefulWidget {
  final String userId;
  final VoidCallback? onChanged;
  const _DriverRewardsDialog({required this.userId, this.onChanged});

  @override
  State<_DriverRewardsDialog> createState() => _DriverRewardsDialogState();
}

class _DriverRewardsDialogState extends State<_DriverRewardsDialog> {
  final _viewRevision = ViewRevision();

  late Future<AdminUserRewards> _future = context.read<RewardsAdminRepo>().getUserRewards(widget.userId);

  void _reload() => _viewRevision.update(() => _future = context.read<RewardsAdminRepo>().getUserRewards(widget.userId));

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: _viewRevision,
    builder: (context, _, _) => _buildContent(context),
  );

  Widget _buildContent(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720, maxHeight: 720),
        child: FutureBuilder<AdminUserRewards>(
          future: _future,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const SizedBox(height: 240, child: Center(child: CircularProgressIndicator()));
            }
            if (snap.hasError) {
              return SizedBox(
                height: 240,
                child: Center(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(ActionResult.fromError(snap.error!, 'Could not load this driver.').message),
                    const SizedBox(height: 12),
                    OutlinedButton(onPressed: _reload, child: const Text('Retry')),
                  ]),
                ),
              );
            }
            final d = snap.data!;
            final s = d.streak;
            return Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(d.user.displayName, style: AppTextStyles.h3),
                          Text('@${d.user.username} · ${d.user.phone}', style: AppTextStyles.caption),
                        ]),
                      ),
                      IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Wrap(spacing: 12, runSpacing: 12, children: [
                    _miniStat('Balance', '${formatCoins(d.balanceCoins)} coins',
                        formatRupees(coinsToRupees(d.balanceCoins))),
                    _miniStat('Streak', s == null ? '0/5' : '${s.currentStreak}/${s.target}',
                        s == null ? 'Not started' : 'Last active ${s.lastUpdatedDate ?? '-'}'),
                    _miniStat('Today', s == null ? '-' : '${s.todayUpCompleted ? 'Up ✓' : 'Up ✗'}  ${s.todayDownCompleted ? 'Down ✓' : 'Down ✗'}',
                        'Up & Down cycle'),
                    _miniStat('Scratch cards', '${d.scratchCards.length}',
                        '${d.scratchCards.where((c) => !c.isScratched).length} unscratched'),
                  ]),
                  const SizedBox(height: 16),
                  Row(children: [
                    Text('Ledger', style: AppTextStyles.bodyBold),
                    const Spacer(),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.tune, size: 16),
                      label: const Text('Adjust coins'),
                      onPressed: () async {
                        final r = await showAdjustCoinsDialog(context,
                            userId: d.user.id, userName: d.user.displayName);
                        if (r != null && context.mounted) {
                          showActionSnack(context, r);
                          _reload();
                          widget.onChanged?.call();
                        }
                      },
                    ),
                  ]),
                  const SizedBox(height: 8),
                  Expanded(
                    child: d.transactions.isEmpty
                        ? Center(child: Text('No transactions yet.', style: AppTextStyles.caption))
                        : ListView.separated(
                            itemCount: d.transactions.length,
                            separatorBuilder: (_, _) => const Divider(height: 1),
                            itemBuilder: (_, i) => LedgerRow(tx: d.transactions[i], showUser: false),
                          ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  @override
  void dispose() {
    _viewRevision.dispose();
    super.dispose();
  }
}

Widget _step(int n, String text) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        CircleAvatar(
          radius: 11,
          backgroundColor: AppColors.primarySoft,
          child: Text('$n',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.primary)),
        ),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: AppTextStyles.body)),
      ]),
    );

Widget _kv(String k, String v, {bool copy = false}) => Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(children: [
        SizedBox(width: 80, child: Text(k, style: AppTextStyles.caption)),
        Expanded(child: SelectableText(v, style: AppTextStyles.bodyBold)),
        if (copy)
          Builder(
            builder: (context) => IconButton(
              tooltip: 'Copy',
              iconSize: 16,
              icon: const Icon(Icons.copy),
              onPressed: () {
                Clipboard.setData(ClipboardData(text: v));
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Copied')));
              },
            ),
          ),
      ]),
    );

Widget _miniStat(String label, String value, String sub) => Container(
      width: 155,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.lightBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.lightBorder),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: AppTextStyles.caption),
        const SizedBox(height: 4),
        Text(value, style: AppTextStyles.bodyBold),
        Text(sub, style: AppTextStyles.caption, maxLines: 1, overflow: TextOverflow.ellipsis),
      ]),
    );

/// One ledger line, shared by the Ledger tab and the driver dialog.
class LedgerRow extends StatelessWidget {
  final AdminWalletTx tx;
  final bool showUser;
  final ValueChanged<String>? onUserTap;
  const LedgerRow({super.key, required this.tx, this.showUser = true, this.onUserTap});

  @override
  Widget build(BuildContext context) {
    final credit = tx.coinsDelta >= 0;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      leading: CircleAvatar(
        backgroundColor: (credit ? AppColors.success : AppColors.error).withValues(alpha: .12),
        child: Icon(
          switch (tx.type) {
            'REDEMPTION' => Icons.currency_rupee,
            'REDEMPTION_REFUND' => Icons.undo,
            'ADMIN_ADJUSTMENT' => Icons.tune,
            _ => Icons.local_fire_department,
          },
          color: credit ? AppColors.success : AppColors.error,
          size: 20,
        ),
      ),
      title: Row(children: [
        Flexible(child: Text(tx.description, overflow: TextOverflow.ellipsis)),
        if (tx.payoutStatus != null) ...[const SizedBox(width: 8), StatusBadge(status: tx.payoutStatus!)],
      ]),
      subtitle: Text.rich(TextSpan(children: [
        if (showUser && tx.user != null)
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: InkWell(
              onTap: onUserTap == null ? null : () => onUserTap!(tx.userId),
              child: Text('${tx.user!.displayName} · ',
                  style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600)),
            ),
          ),
        TextSpan(text: '${tx.typeLabel} · ${_dateTime.format(tx.timestamp)}'),
        if (tx.adminNote != null) TextSpan(text: '\nNote: ${tx.adminNote}'),
      ])),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text('${credit ? '+' : ''}${formatCoins(tx.coinsDelta)}',
              style: TextStyle(color: credit ? AppColors.success : AppColors.error, fontWeight: FontWeight.w800)),
          Text(formatRupees(tx.rupeeEquivalent.abs()), style: AppTextStyles.caption),
        ],
      ),
    );
  }
}

String formatShortDate(DateTime? d) => d == null ? '-' : _date.format(d);
String formatDateTime(DateTime? d) => d == null ? '-' : _dateTime.format(d);
