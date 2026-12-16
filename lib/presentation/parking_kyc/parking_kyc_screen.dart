import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../../bloc/parking_kyc/parking_kyc_cubit.dart';
import '../../bloc/parking_kyc/parking_kyc_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../models/admin_models.dart';
import '../../widgets/confirmation_dialog.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/list_toolbar.dart';
import '../../widgets/pagination_bar.dart';
import '../../widgets/responsive_layout.dart';
import '../../widgets/status_badge.dart';
import 'package:sharingwalaadmin/widgets/view_revision.dart';

class ParkingKycScreen extends StatefulWidget {
  final String? initialStatus;
  const ParkingKycScreen({super.key, this.initialStatus});

  @override
  State<ParkingKycScreen> createState() => _ParkingKycScreenState();
}

class _ParkingKycScreenState extends State<ParkingKycScreen> with SingleTickerProviderStateMixin {
  final _viewRevision = ViewRevision();

  static const _tabs = <(String, String)>[
    ('ALL', 'All submissions'),
    ('PENDING', 'Pending review'),
    ('APPROVED', 'Approved'),
    ('REJECTED', 'Rejected'),
    ('SUSPENDED', 'Suspended'),
  ];

  late final TabController _tabController;
  final _searchKey = GlobalKey<SearchFieldState>();
  String _search = '';
  final Set<String> _saving = {};

  String get _status => _tabs[_tabController.index].$1;

  @override
  void initState() {
    super.initState();
    final cubit = context.read<ParkingKycCubit>();
    final preset = _tabs.indexWhere((entry) => entry.$1 == widget.initialStatus);
    final savedIndex = _tabs.indexWhere((t) => t.$1 == (cubit.status ?? 'ALL'));
    _search = preset < 0 ? cubit.search ?? '' : '';
    _tabController = TabController(
      length: _tabs.length,
      vsync: this,
      initialIndex: preset >= 0 ? preset : cubit.status == null && cubit.search == null ? 0 : (savedIndex < 0 ? 0 : savedIndex),
    );
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        _viewRevision.refresh();
        _fetch();
      }
    });
    _fetch();
  }

  @override
  void dispose() {
    _viewRevision.dispose();
    _tabController.dispose();
    super.dispose();
  }

  void _fetch() {
    context.read<ParkingKycCubit>().fetchParkingKycs(
          status: _status == 'ALL' ? null : _status,
          search: _search,
        );
  }

  static String _fmtDate(String? iso) {
    if (iso == null || iso.isEmpty) return '—';
    final d = DateTime.tryParse(iso)?.toLocal();
    return d == null ? '—' : DateFormat('d MMM yyyy').format(d);
  }

  static String _formatDocLabel(AdminParkingKycItem item) {
    final digits = item.aadhaarNumber.replaceAll(RegExp(r'\D'), '');
    if (digits.length == 12) {
      return '${digits.substring(0, 4)} ${digits.substring(4, 8)} ${digits.substring(8, 12)}';
    }
    if (item.aadhaarNumber.isNotEmpty) return item.aadhaarNumber;
    if ((item.drivingLicenseNumber ?? '').isNotEmpty &&
        !item.drivingLicenseNumber!.startsWith('DL_')) {
      return 'DL: ${item.drivingLicenseNumber}';
    }
    return '—';
  }

  static List<String> _actionsFor(String status) => switch (status) {
        'PENDING' => ['APPROVED', 'REJECTED'],
        'APPROVED' => ['SUSPENDED', 'REJECTED'],
        'REJECTED' => ['APPROVED'],
        'SUSPENDED' => ['APPROVED', 'REJECTED'],
        _ => ['APPROVED', 'REJECTED'],
      };

  static (String, IconData, Color) _actionStyle(String status, String current) => switch (status) {
        'APPROVED' => (current == 'SUSPENDED' ? 'Reinstate' : 'Approve', Icons.check_circle_outline_rounded, AppColors.success),
        'SUSPENDED' => ('Suspend', Icons.pause_circle_outline_rounded, AppColors.warning),
        _ => (current == 'APPROVED' ? 'Revoke' : 'Reject', Icons.cancel_outlined, AppColors.error),
      };

  Future<void> _verify(AdminParkingKycItem item, String status) async {
    if (_saving.contains(item.id)) return;
    final (label, _, color) = _actionStyle(status, item.status);
    final needsReason = status != 'APPROVED';

    final message = switch (status) {
      'APPROVED' => '${item.userName} will be allowed to book vehicle parking spaces. Verify that the live selfie matches the Aadhaar photo.',
      'SUSPENDED' => '${item.userName} will not be able to book parking spaces until reinstated.',
      _ => '${item.userName} will be notified with the reason and asked to re-submit Aadhaar & selfie.',
    };

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => ConfirmationDialog(
        title: '$label ${item.userName}?',
        message: message,
        confirmText: label,
        confirmColor: color,
        requireReason: needsReason,
        reasonHint: status == 'SUSPENDED'
            ? 'Why is this Parking KYC being suspended?'
            : 'Tell the user what to fix (e.g. Aadhaar photo is blurry)',
      ),
    );
    if (result == null || !mounted) return;

    _viewRevision.update(() => _saving.add(item.id));
    final ok = await context.read<ParkingKycCubit>().verifyParkingKyc(
          item.id,
          status,
          reason: result['reason'],
        );
    if (!mounted) return;
    _viewRevision.update(() => _saving.remove(item.id));

    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(ok ? 'Parking KYC updated to $status' : 'Failed to update Parking KYC'),
      backgroundColor: ok ? AppColors.success : AppColors.error,
    ));
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: _viewRevision,
    builder: (context, _, _) => _buildContent(context),
  );

  Widget _buildContent(BuildContext context) {
    final isMobile = ResponsiveLayout.isMobile(context);

    return Scaffold(
      backgroundColor: AppColors.lightBg,
      body: Padding(
        padding: EdgeInsets.all(isMobile ? 12 : 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            BlocBuilder<ParkingKycCubit, ParkingKycState>(
              builder: (context, state) {
                final total = state is ParkingKycLoaded ? state.pageInfo.total : null;
                final busy = state is ParkingKycLoading || (state is ParkingKycLoaded && state.refreshing);
                final tabLabel = _tabs[_tabController.index].$2.toLowerCase();
                return ListToolbar(
                  title: 'Parking KYC verification',
                  subtitle: total == null
                      ? 'Review Aadhaar photos and live selfies before parking bookings'
                      : '$total ${_status == 'ALL' ? 'submission' : tabLabel}${total == 1 || _status != 'ALL' ? '' : 's'}${_search.isNotEmpty ? ' matching "$_search"' : ''} • click a row to inspect documents',
                  search: SearchField(
                    key: _searchKey,
                    initialValue: _search,
                    hintText: 'Search name, phone, email or Aadhaar',
                    onSearch: (q) {
                      _viewRevision.update(() => _search = q);
                      _fetch();
                    },
                  ),
                  actions: [
                    RefreshAction(busy: busy, onPressed: () => context.read<ParkingKycCubit>().refresh()),
                  ],
                );
              },
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: TabBar(
                controller: _tabController,
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                tabs: [for (final t in _tabs) Tab(text: t.$2)],
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: BlocBuilder<ParkingKycCubit, ParkingKycState>(
                builder: (context, state) {
                  if (state is ParkingKycInitial || state is ParkingKycLoading) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (state is ParkingKycError) {
                    return EmptyState(
                      icon: Icons.cloud_off_rounded,
                      title: 'Could not load Parking KYC records',
                      message: state.message,
                      onRetry: () => context.read<ParkingKycCubit>().refresh(),
                    );
                  }
                  if (state is! ParkingKycLoaded) return const SizedBox.shrink();

                  final kycs = state.kycs;
                  if (kycs.isEmpty) {
                    return _emptyState();
                  }
                  final list = isMobile ? _mobileList(kycs) : _table(kycs);
                  return AnimatedOpacity(
                    duration: const Duration(milliseconds: 150),
                    opacity: state.refreshing ? 0.55 : 1,
                    child: IgnorePointer(ignoring: state.refreshing, child: list),
                  );
                },
              ),
            ),
            BlocBuilder<ParkingKycCubit, ParkingKycState>(
              builder: (context, state) {
                if (state is! ParkingKycLoaded) return const SizedBox.shrink();
                final cubit = context.read<ParkingKycCubit>();
                return PagedFooter(
                  info: state.pageInfo,
                  refreshing: state.refreshing,
                  error: state.refreshError,
                  itemLabel: 'submissions',
                  onPageChanged: cubit.goToPage,
                  onLimitChanged: cubit.setPageSize,
                  onRetry: cubit.refresh,
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _emptyState() {
    if (_search.isNotEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            EmptyState(
              icon: Icons.person_search_outlined,
              title: 'No matching Parking KYC records',
              message: 'No record in "${_tabs[_tabController.index].$2}" matches "$_search".',
            ),
            OutlinedButton.icon(
              onPressed: () {
                _searchKey.currentState?.clear();
                _viewRevision.update(() => _search = '');
                _fetch();
              },
              icon: const Icon(Icons.close_rounded, size: 16),
              label: const Text('Clear search'),
            ),
          ],
        ),
      );
    }
    return EmptyState(
      icon: _status == 'PENDING' ? Icons.task_alt_rounded : Icons.badge_outlined,
      title: _status == 'PENDING' ? 'No pending Parking KYC reviews' : 'No Parking KYC records',
      message: 'Submissions from vehicle parkers appear here.',
    );
  }

  Widget _avatar(AdminParkingKycItem item, {double radius = 18}) {
    final pic = item.selfieUrl.isNotEmpty ? item.selfieUrl : item.userAvatarUrl;
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.primary.withValues(alpha: 0.1),
      backgroundImage: pic != null && pic.isNotEmpty ? NetworkImage(pic) : null,
      child: (pic != null && pic.isNotEmpty)
          ? null
          : Text(
              item.userName.isNotEmpty ? item.userName[0].toUpperCase() : 'U',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.primaryDark,
                fontSize: radius * 0.8,
              ),
            ),
    );
  }

  Widget _decisionButtons(AdminParkingKycItem item) {
    if (_saving.contains(item.id)) {
      return const Padding(
        padding: EdgeInsets.all(10),
        child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final a in _actionsFor(item.status))
          Builder(builder: (context) {
            final (label, icon, color) = _actionStyle(a, item.status);
            return IconButton(
              tooltip: label,
              icon: Icon(icon, color: color, size: 20),
              onPressed: () => _verify(item, a),
            );
          }),
      ],
    );
  }

  Widget _table(List<AdminParkingKycItem> kycs) {
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: constraints.maxWidth),
              child: DataTable(
                showCheckboxColumn: false,
                dataRowMinHeight: 56,
                dataRowMaxHeight: 64,
                columns: const [
                  DataColumn(label: Text('USER')),
                  DataColumn(label: Text('PHONE')),
                  DataColumn(label: Text('AADHAAR NO.')),
                  DataColumn(label: Text('SUBMITTED')),
                  DataColumn(label: Text('STATUS')),
                  DataColumn(label: Text('')),
                ],
                rows: kycs.map((k) {
                  return DataRow(
                    onSelectChanged: (_) => _showReviewDialog(k),
                    cells: [
                      DataCell(Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _avatar(k),
                          const SizedBox(width: 10),
                          Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(k.userName, style: AppTextStyles.bodyBold),
                              if (k.userUsername.isNotEmpty)
                                Text('@${k.userUsername}', style: AppTextStyles.caption),
                            ],
                          ),
                        ],
                      )),
                      DataCell(Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(k.userPhone.isEmpty ? '—' : k.userPhone),
                          if (k.phoneVerified) ...[
                            const SizedBox(width: 6),
                            const Icon(Icons.verified_rounded, size: 15, color: AppColors.success),
                          ],
                        ],
                      )),
                      DataCell(Text(
                        _formatDocLabel(k),
                        style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.w600),
                      )),
                      DataCell(Text(_fmtDate(k.createdAt))),
                      DataCell(StatusBadge(status: k.status)),
                      DataCell(Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'Review documents',
                            icon: const Icon(Icons.visibility_outlined, size: 20),
                            onPressed: () => _showReviewDialog(k),
                          ),
                          _decisionButtons(k),
                        ],
                      )),
                    ],
                  );
                }).toList(),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _mobileList(List<AdminParkingKycItem> kycs) {
    return ListView.separated(
      itemCount: kycs.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        final k = kycs[i];
        return Card(
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => _showReviewDialog(k),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _avatar(k, radius: 20),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(k.userName, style: AppTextStyles.bodyBold),
                            Text(k.userPhone, style: AppTextStyles.caption),
                          ],
                        ),
                      ),
                      StatusBadge(status: k.status),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text('Doc: ${_formatDocLabel(k)}', style: AppTextStyles.caption),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Text('Tap to review Aadhaar & selfie',
                          style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                      const Spacer(),
                      _decisionButtons(k),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _showReviewDialog(AdminParkingKycItem item) {
    showDialog(
      context: context,
      builder: (dialogCtx) {
        final narrow = MediaQuery.sizeOf(dialogCtx).width < 720;
        final docs = <(String, String, IconData)>[
          ('Live Profile Selfie', item.selfieUrl, Icons.camera_alt_outlined),
          ('Aadhaar Card Photo', item.aadhaarPhotoUrl, Icons.credit_card_outlined),
        ];

        Widget docTile((String, String, IconData) doc) {
          final (label, url, icon) = doc;
          final has = url.isNotEmpty;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.w700, color: AppColors.textDark)),
              const SizedBox(height: 6),
              Material(
                color: AppColors.lightBg,
                borderRadius: BorderRadius.circular(12),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: has ? () => _openImage(dialogCtx, label, url) : null,
                  child: Container(
                    height: narrow ? 200 : 210,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.lightBorder),
                    ),
                    child: has
                        ? Stack(
                            fit: StackFit.expand,
                            children: [
                              Image.network(
                                url,
                                fit: BoxFit.cover,
                                loadingBuilder: (c, child, p) =>
                                    p == null ? child : const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                                errorBuilder: (_, _, _) =>
                                    _placeholder(Icons.broken_image_outlined, 'Image could not be loaded'),
                              ),
                              Positioned(
                                right: 8,
                                bottom: 8,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.55),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.zoom_in_rounded, size: 14, color: Colors.white),
                                      SizedBox(width: 4),
                                      Text('View', style: TextStyle(color: Colors.white, fontSize: 11)),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          )
                        : _placeholder(icon, 'Not uploaded'),
                  ),
                ),
              ),
            ],
          );
        }

        return Dialog(
          insetPadding: EdgeInsets.all(narrow ? 12 : 32),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 8, 12),
                  child: Row(
                    children: [
                      _avatar(item, radius: 22),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(item.userName, style: AppTextStyles.h3),
                            Text(
                              [
                                item.userPhone,
                                if (item.userEmail?.isNotEmpty == true) item.userEmail!,
                              ].where((s) => s.isNotEmpty).join(' • '),
                              style: AppTextStyles.caption,
                            ),
                          ],
                        ),
                      ),
                      StatusBadge(status: item.status),
                      IconButton(
                        tooltip: 'Close',
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => Navigator.of(dialogCtx).pop(),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            _fact('Document / Aadhaar', _formatDocLabel(item)),
                            _fact(
                              'Mobile Verified',
                              item.phoneVerified ? 'Verified (${item.userPhone})' : 'Not verified',
                              color: item.phoneVerified ? AppColors.success : AppColors.error,
                            ),
                            _fact('Submitted On', _fmtDate(item.createdAt)),
                          ],
                        ),
                        if (item.rejectedReason != null && item.rejectedReason!.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          _note(
                            Icons.history_rounded,
                            AppColors.textMuted,
                            AppColors.lightBg,
                            'Last decision note: ${item.rejectedReason}',
                          ),
                        ],
                        const SizedBox(height: 18),
                        Text('KYC Documents', style: AppTextStyles.bodyBold.copyWith(fontSize: 15)),
                        const SizedBox(height: 4),
                        Text(
                          'Confirm the live profile selfie matches the Aadhaar photo and the Aadhaar number is legible. Click an image to zoom.',
                          style: AppTextStyles.caption,
                        ),
                        const SizedBox(height: 12),
                        if (narrow)
                          Column(children: [
                            for (final d in docs) ...[docTile(d), const SizedBox(height: 14)],
                          ])
                        else
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (var i = 0; i < docs.length; i++) ...[
                                if (i > 0) const SizedBox(width: 12),
                                Expanded(child: docTile(docs[i])),
                              ],
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  child: Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton(
                        onPressed: () => Navigator.of(dialogCtx).pop(),
                        child: const Text('Close'),
                      ),
                      for (final a in _actionsFor(item.status))
                        Builder(builder: (context) {
                          final (label, icon, color) = _actionStyle(a, item.status);
                          final primary = a == 'APPROVED';
                          void go() {
                            Navigator.of(dialogCtx).pop();
                            _verify(item, a);
                          }

                          return primary
                              ? ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: color,
                                    foregroundColor: Colors.white,
                                  ),
                                  icon: Icon(icon, size: 18),
                                  label: Text(label),
                                  onPressed: go,
                                )
                              : OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: color,
                                    side: BorderSide(color: color.withValues(alpha: 0.4)),
                                  ),
                                  icon: Icon(icon, size: 18),
                                  label: Text(label),
                                  onPressed: go,
                                );
                        }),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _openImage(BuildContext ctx, String title, String url) {
    showDialog(
      context: ctx,
      builder: (c) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(16),
        child: Stack(
          children: [
            InteractiveViewer(
              maxScale: 5,
              child: Center(
                child: Image.network(
                  url,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => const Padding(
                    padding: EdgeInsets.all(40),
                    child: Text('Image could not be loaded', style: TextStyle(color: Colors.white70)),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 16,
              top: 12,
              child: Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
            ),
            Positioned(
              right: 4,
              top: 4,
              child: IconButton(
                tooltip: 'Close',
                icon: const Icon(Icons.close_rounded, color: Colors.white),
                onPressed: () => Navigator.of(c).pop(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _fact(String label, String value, {Color? color}) => Container(
        constraints: const BoxConstraints(minWidth: 160),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.lightBg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.lightBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label, style: AppTextStyles.caption),
            const SizedBox(height: 2),
            Text(value, style: AppTextStyles.bodyBold.copyWith(color: color)),
          ],
        ),
      );

  Widget _note(IconData icon, Color fg, Color bg, String text) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: fg.withValues(alpha: 0.25)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18, color: fg),
            const SizedBox(width: 10),
            Expanded(child: Text(text, style: AppTextStyles.body.copyWith(fontSize: 13))),
          ],
        ),
      );

  Widget _placeholder(IconData icon, String label) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 34, color: AppColors.textLightMuted),
            const SizedBox(height: 6),
            Text(label, style: AppTextStyles.caption),
          ],
        ),
      );
}
