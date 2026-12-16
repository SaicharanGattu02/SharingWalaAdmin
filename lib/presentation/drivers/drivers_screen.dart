import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../../bloc/drivers/drivers_cubit.dart';
import '../../bloc/drivers/drivers_state.dart';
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

class DriversScreen extends StatefulWidget {
  final String? initialStatus;
  const DriversScreen({super.key, this.initialStatus});

  @override
  State<DriversScreen> createState() => _DriversScreenState();
}

class _DriversScreenState extends State<DriversScreen> with SingleTickerProviderStateMixin {
  final _viewRevision = ViewRevision();

  static const _tabs = <(String, String)>[
    ('PENDING', 'Pending review'),
    ('APPROVED', 'Approved'),
    ('REJECTED', 'Rejected'),
    ('SUSPENDED', 'Suspended'),
    ('ALL', 'All drivers'),
  ];

  late final TabController _tabController;
  final _searchKey = GlobalKey<SearchFieldState>();
  String _search = '';

  /// Drivers with a decision being saved, so their buttons can't be hit twice.
  final Set<String> _saving = {};

  String get _status => _tabs[_tabController.index].$1;

  @override
  void initState() {
    super.initState();
    // Coming back to this page keeps the tab and search the admin had.
    final cubit = context.read<DriversCubit>();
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
    context.read<DriversCubit>().fetchDrivers(
          status: _status == 'ALL' ? null : _status,
          search: _search,
        );
  }

  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------

  static DateTime? _date(String? iso) => iso == null ? null : DateTime.tryParse(iso)?.toLocal();

  static String _fmtDate(String? iso) {
    final d = _date(iso);
    return d == null ? '—' : DateFormat('d MMM yyyy').format(d);
  }

  static bool _isExpired(String? iso) {
    final d = _date(iso);
    return d != null && d.isBefore(DateTime.now());
  }

  static bool _expiresSoon(String? iso) {
    final d = _date(iso);
    return d != null && !d.isBefore(DateTime.now()) && d.difference(DateTime.now()).inDays <= 30;
  }

  /// The decisions that make sense for a driver's current status.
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
        _ => (current == 'APPROVED' ? 'Revoke approval' : 'Reject', Icons.cancel_outlined, AppColors.error),
      };

  // ---------------------------------------------------------------------------
  // Actions
  // ---------------------------------------------------------------------------

  Future<void> _verify(AdminDriverItem driver, String status) async {
    if (_saving.contains(driver.id)) return;
    final (label, _, color) = _actionStyle(status, driver.verificationStatus);
    final needsReason = status != 'APPROVED';

    final message = switch (status) {
      'APPROVED' => '${driver.driverName} will be able to publish rides. Make sure the selfie matches the licence photo and the licence is valid.',
      'SUSPENDED' => '${driver.driverName} will not be able to publish new rides until reinstated.',
      _ => '${driver.driverName} will be told why, and won\'t be able to publish rides.',
    };

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => ConfirmationDialog(
        title: '$label ${driver.driverName}?',
        message: message,
        confirmText: label,
        confirmColor: color,
        requireReason: needsReason,
        reasonHint: status == 'SUSPENDED'
            ? 'Why is this driver being suspended?'
            : 'Tell the driver what to fix (e.g. licence photo is blurry)',
      ),
    );
    if (result == null || !mounted) return;

    final cubit = context.read<DriversCubit>();
    final messenger = ScaffoldMessenger.of(context);
    _viewRevision.update(() => _saving.add(driver.id));
    final ok = await cubit.verifyDriver(driver.id, status, reason: result['reason'] as String?);
    if (!mounted) return;
    _viewRevision.update(() => _saving.remove(driver.id));
    messenger.showSnackBar(
      SnackBar(
        content: Text(ok
            ? switch (status) {
                'APPROVED' => '${driver.driverName} is approved.',
                'SUSPENDED' => '${driver.driverName} is suspended.',
                _ => '${driver.driverName} was rejected.',
              }
            : 'Could not save the decision. Please try again.'),
        backgroundColor: ok ? AppColors.success : AppColors.error,
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------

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
            BlocBuilder<DriversCubit, DriversState>(
              builder: (context, state) {
                final total = state is DriversLoaded ? state.pageInfo.total : null;
                final busy = state is DriversLoading || (state is DriversLoaded && state.refreshing);
                final tabLabel = _tabs[_tabController.index].$2.toLowerCase();
                return ListToolbar(
                  title: 'Driver verification',
                  subtitle: total == null
                      ? 'Review licences and approve drivers'
                      : '$total ${_status == 'ALL' ? 'driver' : tabLabel}${total == 1 || _status != 'ALL' ? '' : 's'}${_search.isNotEmpty ? ' matching "$_search"' : ''} • click a driver to review documents',
                  search: SearchField(
                    key: _searchKey,
                    initialValue: _search,
                    hintText: 'Search name, phone, email or licence no.',
                    onSearch: (q) {
                      _viewRevision.update(() => _search = q);
                      _fetch();
                    },
                  ),
                  actions: [RefreshAction(busy: busy, onPressed: () => context.read<DriversCubit>().refresh())],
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
              child: BlocBuilder<DriversCubit, DriversState>(
                builder: (context, state) {
                  if (state is DriversLoading || state is DriversInitial) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (state is DriversError) {
                    return EmptyState(
                      title: 'Couldn\'t load drivers',
                      message: state.message,
                      icon: Icons.cloud_off_rounded,
                      onRetry: () => context.read<DriversCubit>().refresh(),
                    );
                  }
                  if (state is! DriversLoaded) return const SizedBox.shrink();

                  final drivers = state.drivers;
                  if (drivers.isEmpty) return _emptyState();

                  final list = isMobile ? _mobileList(drivers) : _table(drivers);
                  return AnimatedOpacity(
                    duration: const Duration(milliseconds: 150),
                    opacity: state.refreshing ? 0.55 : 1,
                    child: IgnorePointer(ignoring: state.refreshing, child: list),
                  );
                },
              ),
            ),
            BlocBuilder<DriversCubit, DriversState>(
              builder: (context, state) {
                if (state is! DriversLoaded) return const SizedBox.shrink();
                final cubit = context.read<DriversCubit>();
                return PagedFooter(
                  info: state.pageInfo,
                  refreshing: state.refreshing,
                  error: state.refreshError,
                  itemLabel: 'drivers',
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
              title: 'No matching drivers',
              message: 'No driver in "${_tabs[_tabController.index].$2}" matches "$_search".',
              icon: Icons.person_search_outlined,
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
    return switch (_status) {
      'PENDING' => const EmptyState(
          title: 'All caught up',
          message: 'There are no driver applications waiting for review.',
          icon: Icons.task_alt_rounded,
        ),
      'SUSPENDED' => const EmptyState(
          title: 'No suspended drivers',
          message: 'Drivers you suspend will be listed here.',
          icon: Icons.pause_circle_outline_rounded,
        ),
      _ => const EmptyState(
          title: 'No drivers here',
          message: 'No driver has this status right now.',
          icon: Icons.badge_outlined,
        ),
    };
  }

  Widget _expiryCell(String? iso) {
    final expired = _isExpired(iso);
    final soon = _expiresSoon(iso);
    final color = expired ? AppColors.error : (soon ? AppColors.warning : AppColors.textDark);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (expired || soon) ...[
          Icon(expired ? Icons.error_outline_rounded : Icons.schedule_rounded, size: 15, color: color),
          const SizedBox(width: 4),
        ],
        Text(
          expired ? '${_fmtDate(iso)} (expired)' : _fmtDate(iso),
          style: TextStyle(fontSize: 13, color: color, fontWeight: expired || soon ? FontWeight.w600 : FontWeight.w400),
        ),
      ],
    );
  }

  Widget _avatar(AdminDriverItem d, {double radius = 16}) {
    final url = d.userAvatarUrl ?? '';
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.primarySoft,
      backgroundImage: url.isNotEmpty ? NetworkImage(url) : null,
      child: url.isNotEmpty
          ? null
          : Text(
              d.driverName.isNotEmpty ? d.driverName[0].toUpperCase() : 'D',
              style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.primaryDark, fontSize: radius * 0.8),
            ),
    );
  }

  Widget _decisionButtons(AdminDriverItem d, {bool compact = true}) {
    if (_saving.contains(d.id)) {
      return const Padding(
        padding: EdgeInsets.all(10),
        child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final a in _actionsFor(d.verificationStatus))
          Builder(builder: (context) {
            final (label, icon, color) = _actionStyle(a, d.verificationStatus);
            return compact
                ? IconButton(
                    tooltip: label,
                    icon: Icon(icon, color: color, size: 20),
                    onPressed: () => _verify(d, a),
                  )
                : Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(foregroundColor: color, side: BorderSide(color: color.withValues(alpha: 0.4))),
                      icon: Icon(icon, size: 16),
                      label: Text(label),
                      onPressed: () => _verify(d, a),
                    ),
                  );
          }),
      ],
    );
  }

  Widget _table(List<AdminDriverItem> drivers) {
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
                  DataColumn(label: Text('DRIVER')),
                  DataColumn(label: Text('PHONE')),
                  DataColumn(label: Text('LICENCE NO.')),
                  DataColumn(label: Text('LICENCE EXPIRY')),
                  DataColumn(label: Text('VEHICLES'), numeric: true),
                  DataColumn(label: Text('STATUS')),
                  DataColumn(label: Text('')),
                ],
                rows: drivers.map((d) {
                  return DataRow(
                    onSelectChanged: (_) => _showReviewDialog(d),
                    cells: [
                      DataCell(Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _avatar(d),
                          const SizedBox(width: 10),
                          Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(d.driverName, style: AppTextStyles.bodyBold),
                              if (d.driverEmail != null && d.driverEmail!.isNotEmpty)
                                Text(d.driverEmail!, style: AppTextStyles.caption),
                            ],
                          ),
                        ],
                      )),
                      DataCell(Text(d.driverPhone.isEmpty ? '—' : d.driverPhone)),
                      DataCell(Text(d.licenseNumber.isEmpty ? '—' : d.licenseNumber,
                          style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.w600))),
                      DataCell(_expiryCell(d.licenseExpiryDate)),
                      DataCell(Text('${d.vehiclesCount}')),
                      DataCell(StatusBadge(status: d.verificationStatus)),
                      DataCell(Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'Review documents',
                            icon: const Icon(Icons.visibility_outlined, size: 20),
                            onPressed: () => _showReviewDialog(d),
                          ),
                          _decisionButtons(d),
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

  Widget _mobileList(List<AdminDriverItem> drivers) {
    return ListView.separated(
      itemCount: drivers.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        final d = drivers[i];
        return Card(
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => _showReviewDialog(d),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _avatar(d, radius: 20),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(d.driverName, style: AppTextStyles.bodyBold),
                            Text(d.driverPhone, style: AppTextStyles.caption),
                          ],
                        ),
                      ),
                      StatusBadge(status: d.verificationStatus),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 14,
                    runSpacing: 6,
                    children: [
                      Text('Licence ${d.licenseNumber}', style: AppTextStyles.caption),
                      _expiryCell(d.licenseExpiryDate),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Text('Tap to review documents', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                      const Spacer(),
                      _decisionButtons(d),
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

  // ---------------------------------------------------------------------------
  // Review dialog
  // ---------------------------------------------------------------------------

  void _showReviewDialog(AdminDriverItem driver) {
    showDialog(
      context: context,
      builder: (dialogCtx) {
        final narrow = MediaQuery.sizeOf(dialogCtx).width < 720;
        final docs = <(String, String?, IconData)>[
          ('Live selfie', driver.selfieUrl, Icons.camera_alt_outlined),
          ('Licence (front)', driver.licenseFrontUrl, Icons.badge_outlined),
          ('Licence (back)', driver.licenseBackUrl, Icons.credit_card_outlined),
        ];
        final expired = _isExpired(driver.licenseExpiryDate);

        Widget docTile((String, String?, IconData) doc) {
          final (label, url, icon) = doc;
          final has = url != null && url.isNotEmpty;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.w700, color: AppColors.textDark)),
              const SizedBox(height: 6),
              Material(
                color: AppColors.lightBg,
                borderRadius: BorderRadius.circular(12),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: has ? () => _openImage(dialogCtx, label, url) : null,
                  child: Container(
                    height: narrow ? 200 : 180,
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
                                errorBuilder: (_, _, _) => _placeholder(Icons.broken_image_outlined, 'Image could not be loaded'),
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
            constraints: const BoxConstraints(maxWidth: 860),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Header
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 8, 12),
                  child: Row(
                    children: [
                      _avatar(driver, radius: 22),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(driver.driverName, style: AppTextStyles.h3),
                            Text(
                              [driver.driverPhone, if (driver.driverEmail?.isNotEmpty == true) driver.driverEmail!]
                                  .where((s) => s.isNotEmpty)
                                  .join(' • '),
                              style: AppTextStyles.caption,
                            ),
                          ],
                        ),
                      ),
                      StatusBadge(status: driver.verificationStatus),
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
                        // Key facts
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            _fact('Licence number', driver.licenseNumber.isEmpty ? '—' : driver.licenseNumber),
                            _fact(
                              'Licence expiry',
                              expired ? '${_fmtDate(driver.licenseExpiryDate)} (expired)' : _fmtDate(driver.licenseExpiryDate),
                              color: expired ? AppColors.error : null,
                            ),
                            _fact('Vehicles added', '${driver.vehiclesCount}'),
                          ],
                        ),
                        if (expired) ...[
                          const SizedBox(height: 12),
                          _note(Icons.error_outline_rounded, AppColors.error, AppColors.errorBg,
                              'This licence has expired. Ask the driver to upload a valid licence before approving.'),
                        ],
                        if (driver.rejectedReason != null && driver.rejectedReason!.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          _note(Icons.history_rounded, AppColors.textMuted, AppColors.lightBg,
                              'Last decision note: ${driver.rejectedReason}'),
                        ],
                        const SizedBox(height: 18),
                        Text('Documents', style: AppTextStyles.bodyBold.copyWith(fontSize: 15)),
                        const SizedBox(height: 4),
                        Text('Check that the selfie matches the licence photo and the details are readable. Click an image to enlarge it.',
                            style: AppTextStyles.caption),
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
                      for (final a in _actionsFor(driver.verificationStatus))
                        Builder(builder: (context) {
                          final (label, icon, color) = _actionStyle(a, driver.verificationStatus);
                          final primary = a == 'APPROVED';
                          void go() {
                            Navigator.of(dialogCtx).pop();
                            _verify(driver, a);
                          }

                          return primary
                              ? ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(backgroundColor: color, foregroundColor: Colors.white),
                                  icon: Icon(icon, size: 18),
                                  label: Text(label),
                                  onPressed: go,
                                )
                              : OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                      foregroundColor: color, side: BorderSide(color: color.withValues(alpha: 0.4))),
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
