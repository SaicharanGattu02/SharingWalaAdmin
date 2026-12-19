import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../bloc/homestay_admin/homestay_admin_cubit.dart';
import '../../bloc/homestay_admin/homestay_admin_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../models/admin_extra_models.dart';
import '../../models/homestay_admin_models.dart';
import '../../widgets/confirmation_dialog.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/list_toolbar.dart';
import '../../widgets/pagination_bar.dart';
import '../../widgets/responsive_layout.dart';
import '../../widgets/stat_card.dart';
import '../../widgets/status_badge.dart';

/// HomelyStay moderation: listings (suspend/restore) and bookings (inspect/cancel).
/// Guests pay hosts directly, so there is no payment handling here.
class HomeStayAdminScreen extends StatefulWidget {
  const HomeStayAdminScreen({super.key});

  @override
  State<HomeStayAdminScreen> createState() => _HomeStayAdminScreenState();
}

class _HomeStayAdminScreenState extends State<HomeStayAdminScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 2, vsync: this)..addListener(() => setState(() {}));
  final Set<String> _busy = {};
  final _money = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);

  static const _stayFilters = <(String, String)>[
    ('ALL', 'All stays'),
    ('ACTIVE', 'Live'),
    ('INACTIVE', 'Paused by host'),
    ('SUSPENDED', 'Suspended'),
  ];

  static const _bookingFilters = <(String, String)>[
    ('ALL', 'All bookings'),
    ('PENDING', 'Pending'),
    ('UPCOMING', 'Upcoming'),
    ('CHECKED_IN', 'Checked in'),
    ('COMPLETED', 'Completed'),
    ('CANCELLED', 'Cancelled'),
    ('REJECTED', 'Declined'),
  ];

  HomeStayAdminCubit get _cubit => context.read<HomeStayAdminCubit>();

  @override
  void initState() {
    super.initState();
    _cubit.fetchAll();
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  void _apply(HomeStayAdminFilters f, {int? tab}) {
    if (tab != null) _tabs.index = tab;
    _cubit.fetchAll(f);
  }

  void _toast(ActionResult res) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(res.message),
      backgroundColor: res.ok ? AppColors.success : AppColors.error,
    ));
  }

  String _date(String ymdOrIso, {bool withTime = false}) {
    final d = DateTime.tryParse(ymdOrIso);
    if (d == null) return ymdOrIso.isEmpty ? '-' : ymdOrIso;
    return DateFormat(withTime ? 'dd MMM yyyy, hh:mm a' : 'dd MMM yyyy').format(withTime ? d.toLocal() : d);
  }

  // ------------------------------------------------------------ actions

  Future<void> _toggleSuspend(HomeStayAdminItem stay) async {
    if (_busy.contains(stay.id)) return;
    final suspend = !stay.isSuspended;
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => ConfirmationDialog(
        title: suspend ? 'Suspend this stay?' : 'Restore this stay?',
        message: suspend
            ? '"${stay.title}" will be hidden from guests, and the host cannot re-activate it. Existing confirmed bookings are not cancelled. Cancel them from the Bookings tab if needed. The host is notified with your reason.'
            : '"${stay.title}" becomes visible to guests again (unless the host has paused it). The host is notified.',
        confirmText: suspend ? 'Suspend' : 'Restore',
        confirmColor: suspend ? AppColors.error : AppColors.success,
        requireReason: suspend,
        reasonHint: suspend ? 'Reason shown to the host (e.g. misleading photos)' : null,
      ),
    );
    if (result == null || !mounted) return;
    setState(() => _busy.add(stay.id));
    final res = await _cubit.setSuspended(stay.id, suspend, reason: result['reason']?.toString());
    if (mounted) setState(() => _busy.remove(stay.id));
    _toast(res);
  }

  Future<void> _cancelBooking(HomeStayAdminBooking b) async {
    if (_busy.contains(b.id)) return;
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => ConfirmationDialog(
        title: 'Cancel this booking?',
        message:
            '${b.guest.name}\'s stay at "${b.stayTitle}" (${_date(b.checkIn)} → ${_date(b.checkOut)}) will be cancelled. Both guest and host get a notification with your reason.',
        confirmText: 'Cancel booking',
        confirmColor: AppColors.error,
        requireReason: true,
        reasonHint: 'Reason shown to guest and host',
      ),
    );
    final reason = result?['reason']?.toString().trim() ?? '';
    if (result == null || !mounted) return;
    if (reason.length < 5) {
      _toast(const ActionResult(false, 'Please give a reason of at least 5 characters.'));
      return;
    }
    setState(() => _busy.add(b.id));
    final res = await _cubit.cancelBooking(b.id, reason);
    if (mounted) setState(() => _busy.remove(b.id));
    _toast(res);
  }

  void _showBookingsFor(HomeStayAdminItem stay) => _apply(
        _cubit.filters.copyWith(stayId: stay.id, stayTitle: stay.title, bookingsPage: 1, bookingsStatus: 'ALL'),
        tab: 1,
      );

  // ------------------------------------------------------------ build

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveLayout.isMobile(context);
    return Scaffold(
      backgroundColor: AppColors.lightBg,
      body: BlocBuilder<HomeStayAdminCubit, HomeStayAdminState>(
        builder: (context, state) {
          final loaded = state is HomeStayAdminLoaded ? state : null;
          final stats = loaded?.stats ?? const HomeStayAdminStats();
          return RefreshIndicator(
            onRefresh: () => _cubit.fetchAll(),
            child: ListView(
              padding: EdgeInsets.all(isMobile ? 12 : 24),
              children: [
                ListToolbar(
                  title: 'HomelyStay moderation',
                  subtitle: loaded != null
                      ? '${stats.liveStays} live stays from ${stats.totalHosts} hosts • ${stats.pendingRequests} requests waiting for hosts • ${stats.suspendedStays} suspended'
                      : 'Review homestay listings and guest bookings. Guests pay hosts directly.',
                  actions: [RefreshAction(busy: state is HomeStayAdminLoading, onPressed: () => _cubit.fetchAll())],
                ),
                const SizedBox(height: 18),
                _statsGrid(stats, state.filters, isMobile),
                const SizedBox(height: 20),
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.lightSurface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.lightBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: TabBar(
                          controller: _tabs,
                          labelColor: AppColors.textDark,
                          unselectedLabelColor: AppColors.textMuted,
                          indicatorColor: AppColors.primary,
                          indicatorWeight: 3,
                          labelStyle: AppTextStyles.bodyBold,
                          tabs: [
                            Tab(text: loaded != null ? 'Stays (${loaded.staysPage.total})' : 'Stays'),
                            Tab(text: loaded != null ? 'Bookings (${loaded.bookingsPage.total})' : 'Bookings'),
                          ],
                        ),
                      ),
                      const Divider(height: 1, color: AppColors.lightBorder),
                      if (state is HomeStayAdminLoading || state is HomeStayAdminInitial)
                        const Padding(padding: EdgeInsets.all(48), child: Center(child: CircularProgressIndicator()))
                      else if (state is HomeStayAdminError)
                        Padding(
                          padding: const EdgeInsets.all(32),
                          child: EmptyState(
                            icon: Icons.error_outline_rounded,
                            title: 'Could not load HomelyStay data',
                            message: state.message,
                            onRetry: () => _cubit.fetchAll(),
                          ),
                        )
                      else if (loaded != null)
                        _tabs.index == 0 ? _staysTab(loaded, isMobile) : _bookingsTab(loaded, isMobile),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _statsGrid(HomeStayAdminStats s, HomeStayAdminFilters f, bool isMobile) {
    final cards = [
      StatCard(
        title: 'Listed Stays',
        value: '${s.totalStays}',
        subtitle: '${s.liveStays} live • ${s.pausedStays} paused by host',
        icon: Icons.cottage_rounded,
        iconColor: AppColors.primaryDark,
        iconBgColor: AppColors.primaryLight,
        isSelected: _tabs.index == 0 && f.staysStatus == 'ALL',
        onTap: () => _apply(f.copyWith(staysStatus: 'ALL', staysPage: 1), tab: 0),
      ),
      StatCard(
        title: 'Suspended',
        value: '${s.suspendedStays}',
        subtitle: 'Hidden by moderation',
        icon: Icons.block_rounded,
        iconColor: AppColors.error,
        iconBgColor: AppColors.errorBg,
        isSelected: _tabs.index == 0 && f.staysStatus == 'SUSPENDED',
        onTap: () => _apply(f.copyWith(staysStatus: 'SUSPENDED', staysPage: 1), tab: 0),
      ),
      StatCard(
        title: 'Waiting for Host',
        value: '${s.pendingRequests}',
        subtitle: '${s.totalBookings} bookings in total',
        icon: Icons.pending_actions_rounded,
        iconColor: AppColors.warning,
        iconBgColor: AppColors.warningBg,
        isSelected: _tabs.index == 1 && f.bookingsStatus == 'PENDING',
        onTap: () => _apply(f.copyWith(bookingsStatus: 'PENDING', bookingsPage: 1), tab: 1),
      ),
      StatCard(
        title: 'Upcoming & Ongoing',
        value: '${s.upcomingStays}',
        subtitle: 'Confirmed or checked in',
        icon: Icons.event_available_rounded,
        iconColor: AppColors.info,
        iconBgColor: AppColors.infoBg,
        isSelected: _tabs.index == 1 && f.bookingsStatus == 'UPCOMING',
        onTap: () => _apply(f.copyWith(bookingsStatus: 'UPCOMING', bookingsPage: 1), tab: 1),
      ),
      StatCard(
        title: 'Completed Stays',
        value: '${s.completedStays}',
        subtitle: '${_money.format(s.completedStayValue)} paid to hosts directly',
        icon: Icons.task_alt_rounded,
        iconColor: AppColors.success,
        iconBgColor: AppColors.successBg,
        isSelected: _tabs.index == 1 && f.bookingsStatus == 'COMPLETED',
        onTap: () => _apply(f.copyWith(bookingsStatus: 'COMPLETED', bookingsPage: 1), tab: 1),
      ),
      StatCard(
        title: 'Guest Rating',
        value: s.averageRating == null ? '–' : '${s.averageRating!.toStringAsFixed(1)} ★',
        subtitle: '${s.totalReviews} reviews • ${s.cancelledOrRejected} cancelled/declined',
        icon: Icons.star_rounded,
        iconColor: AppColors.purple,
        iconBgColor: AppColors.purpleBg,
      ),
    ];

    if (isMobile) {
      return Column(children: [
        for (var i = 0; i < cards.length; i++) ...[cards[i], if (i < cards.length - 1) const SizedBox(height: 12)],
      ]);
    }
    return LayoutBuilder(builder: (context, c) {
      final cols = c.maxWidth > 1180 ? 6 : (c.maxWidth > 760 ? 3 : 2);
      const gap = 14.0;
      final w = (c.maxWidth - gap * (cols - 1)) / cols;
      return Wrap(spacing: gap, runSpacing: gap, children: cards.map((x) => SizedBox(width: w, child: x)).toList());
    });
  }

  Widget _filterBar({
    required List<(String, String)> options,
    required String selected,
    required ValueChanged<String> onSelect,
    required String searchValue,
    required String searchHint,
    required ValueChanged<String> onSearch,
    required bool isMobile,
  }) =>
      Wrap(
        spacing: 12,
        runSpacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        alignment: WrapAlignment.spaceBetween,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: options.map((o) {
              final on = selected == o.$1;
              return ChoiceChip(
                label: Text(o.$2),
                selected: on,
                onSelected: (_) => onSelect(o.$1),
                selectedColor: AppColors.primarySoft,
                labelStyle: AppTextStyles.caption.copyWith(
                  fontWeight: FontWeight.w600,
                  color: on ? AppColors.primaryDark : AppColors.textMuted,
                ),
              );
            }).toList(),
          ),
          SizedBox(
            width: isMobile ? double.infinity : 320,
            child: SearchField(initialValue: searchValue, hintText: searchHint, onSearch: onSearch),
          ),
        ],
      );

  // ------------------------------------------------------------ stays tab

  Widget _staysTab(HomeStayAdminLoaded st, bool isMobile) {
    final f = st.filters;
    final page = st.staysPage;
    return Padding(
      padding: EdgeInsets.all(isMobile ? 12 : 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _filterBar(
            options: _stayFilters,
            selected: f.staysStatus,
            onSelect: (v) => _apply(f.copyWith(staysStatus: v, staysPage: 1)),
            searchValue: f.staysSearch,
            searchHint: 'Search title, city, area, host or phone',
            onSearch: (q) => _apply(f.copyWith(staysSearch: q, staysPage: 1)),
            isMobile: isMobile,
          ),
          const SizedBox(height: 16),
          if (page.items.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: EmptyState(
                icon: Icons.cottage_outlined,
                title: 'No stays found',
                message: 'Try clearing the search or switching filters.',
              ),
            )
          else if (isMobile)
            Column(children: page.items.map(_stayCard).toList())
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 980),
                child: DataTable(
                  headingRowColor: WidgetStateProperty.all(AppColors.lightBg),
                  columnSpacing: 22,
                  dataRowMinHeight: 64,
                  dataRowMaxHeight: 72,
                  columns: const [
                    DataColumn(label: Text('STAY')),
                    DataColumn(label: Text('HOST')),
                    DataColumn(label: Text('TYPE & PRICE')),
                    DataColumn(label: Text('BOOKINGS')),
                    DataColumn(label: Text('STATUS')),
                    DataColumn(label: Text('ACTIONS')),
                  ],
                  rows: page.items.map(_stayRow).toList(),
                ),
              ),
            ),
          const SizedBox(height: 14),
          PaginationBar(
            page: page.page,
            totalPages: page.totalPages,
            total: page.total,
            limit: f.staysLimit,
            itemLabel: 'stays',
            onPageChanged: (p) => _apply(f.copyWith(staysPage: p)),
            onLimitChanged: (l) => _apply(f.copyWith(staysLimit: l, staysPage: 1)),
          ),
        ],
      ),
    );
  }

  DataRow _stayRow(HomeStayAdminItem s) => DataRow(cells: [
        DataCell(InkWell(
          onTap: () => _showStay(s),
          child: Row(children: [
            _thumb(s.images.isNotEmpty ? s.images.first : null),
            const SizedBox(width: 10),
            SizedBox(
              width: 230,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(s.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTextStyles.bodyBold),
                  Text(s.locationLabel, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTextStyles.caption),
                ],
              ),
            ),
          ]),
        )),
        DataCell(_person(s.host)),
        DataCell(Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('${_money.format(s.pricePerNight)}/night', style: AppTextStyles.bodyBold),
            Text('${s.stayTypeLabel} • ${s.maxGuests} guests', style: AppTextStyles.caption),
          ],
        )),
        DataCell(Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('${s.totalBookings} total', style: AppTextStyles.bodyBold),
            Text(s.rating == null ? 'No reviews' : '${s.rating!.toStringAsFixed(1)} ★ (${s.ratingCount})',
                style: AppTextStyles.caption),
          ],
        )),
        DataCell(StatusBadge(status: s.statusKey)),
        DataCell(Row(mainAxisSize: MainAxisSize.min, children: [
          IconButton(
            tooltip: 'Inspect stay',
            icon: const Icon(Icons.visibility_outlined, size: 19),
            onPressed: () => _showStay(s),
          ),
          IconButton(
            tooltip: 'View bookings',
            icon: const Icon(Icons.receipt_long_outlined, size: 19, color: AppColors.primary),
            onPressed: () => _showBookingsFor(s),
          ),
          IconButton(
            tooltip: s.isSuspended ? 'Restore stay' : 'Suspend stay',
            icon: Icon(
              s.isSuspended ? Icons.settings_backup_restore_rounded : Icons.block_rounded,
              size: 19,
              color: s.isSuspended ? AppColors.success : AppColors.error,
            ),
            onPressed: _busy.contains(s.id) ? null : () => _toggleSuspend(s),
          ),
        ])),
      ]);

  Widget _stayCard(HomeStayAdminItem s) => Card(
        margin: const EdgeInsets.only(bottom: 12),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppColors.lightBorder),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => _showStay(s),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  _thumb(s.images.isNotEmpty ? s.images.first : null),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(s.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                      Text(s.locationLabel, style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                    ]),
                  ),
                ]),
                const SizedBox(height: 10),
                Wrap(spacing: 8, runSpacing: 6, children: [
                  StatusBadge(status: s.statusKey),
                  Chip(label: Text('${_money.format(s.pricePerNight)}/night'), visualDensity: VisualDensity.compact),
                  Chip(label: Text('${s.totalBookings} bookings'), visualDensity: VisualDensity.compact),
                ]),
                Row(children: [
                  Expanded(
                    child: Text('Host: ${s.host.name}',
                        overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                  ),
                  TextButton(onPressed: () => _showBookingsFor(s), child: const Text('Bookings')),
                  TextButton(
                    onPressed: _busy.contains(s.id) ? null : () => _toggleSuspend(s),
                    child: Text(s.isSuspended ? 'Restore' : 'Suspend',
                        style: TextStyle(color: s.isSuspended ? AppColors.success : AppColors.error)),
                  ),
                ]),
              ],
            ),
          ),
        ),
      );

  // ------------------------------------------------------------ bookings tab

  Widget _bookingsTab(HomeStayAdminLoaded st, bool isMobile) {
    final f = st.filters;
    final page = st.bookingsPage;
    return Padding(
      padding: EdgeInsets.all(isMobile ? 12 : 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (f.stayId != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: InputChip(
                avatar: const Icon(Icons.cottage_rounded, size: 16),
                label: Text('Stay: ${f.stayTitle ?? f.stayId}'),
                onDeleted: () => _apply(f.copyWith(clearStay: true, bookingsPage: 1)),
              ),
            ),
          _filterBar(
            options: _bookingFilters,
            selected: f.bookingsStatus,
            onSelect: (v) => _apply(f.copyWith(bookingsStatus: v, bookingsPage: 1)),
            searchValue: f.bookingsSearch,
            searchHint: 'Search guest, host, phone, stay or booking ID',
            onSearch: (q) => _apply(f.copyWith(bookingsSearch: q, bookingsPage: 1)),
            isMobile: isMobile,
          ),
          const SizedBox(height: 16),
          if (page.items.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: EmptyState(
                icon: Icons.receipt_long_outlined,
                title: 'No bookings found',
                message: 'Try clearing the search or switching filters.',
              ),
            )
          else if (isMobile)
            Column(children: page.items.map(_bookingCard).toList())
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 1040),
                child: DataTable(
                  headingRowColor: WidgetStateProperty.all(AppColors.lightBg),
                  columnSpacing: 22,
                  dataRowMinHeight: 64,
                  dataRowMaxHeight: 72,
                  columns: const [
                    DataColumn(label: Text('STAY')),
                    DataColumn(label: Text('GUEST')),
                    DataColumn(label: Text('HOST')),
                    DataColumn(label: Text('DATES')),
                    DataColumn(label: Text('AMOUNT')),
                    DataColumn(label: Text('STATUS')),
                    DataColumn(label: Text('ACTIONS')),
                  ],
                  rows: page.items.map(_bookingRow).toList(),
                ),
              ),
            ),
          const SizedBox(height: 14),
          PaginationBar(
            page: page.page,
            totalPages: page.totalPages,
            total: page.total,
            limit: f.bookingsLimit,
            itemLabel: 'bookings',
            onPageChanged: (p) => _apply(f.copyWith(bookingsPage: p)),
            onLimitChanged: (l) => _apply(f.copyWith(bookingsLimit: l, bookingsPage: 1)),
          ),
        ],
      ),
    );
  }

  DataRow _bookingRow(HomeStayAdminBooking b) => DataRow(cells: [
        DataCell(InkWell(
          onTap: () => _showBooking(b),
          child: Row(children: [
            _thumb(b.stayImage),
            const SizedBox(width: 10),
            SizedBox(
              width: 200,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(b.stayTitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTextStyles.bodyBold),
                  Text(b.stayLocation, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTextStyles.caption),
                ],
              ),
            ),
          ]),
        )),
        DataCell(_person(b.guest)),
        DataCell(_person(b.host)),
        DataCell(Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('${_date(b.checkIn)} → ${_date(b.checkOut)}', style: AppTextStyles.bodyBold),
            Text('${b.nights} night${b.nights == 1 ? '' : 's'} • ${b.guests} guest${b.guests == 1 ? '' : 's'}',
                style: AppTextStyles.caption),
          ],
        )),
        DataCell(Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(_money.format(b.totalAmount), style: AppTextStyles.bodyBold),
            Text('Pay at stay', style: AppTextStyles.caption),
          ],
        )),
        DataCell(StatusBadge(status: b.status)),
        DataCell(Row(mainAxisSize: MainAxisSize.min, children: [
          IconButton(
            tooltip: 'Inspect booking',
            icon: const Icon(Icons.visibility_outlined, size: 19),
            onPressed: () => _showBooking(b),
          ),
          if (b.canAdminCancel)
            IconButton(
              tooltip: 'Cancel booking',
              icon: const Icon(Icons.cancel_outlined, size: 19, color: AppColors.error),
              onPressed: _busy.contains(b.id) ? null : () => _cancelBooking(b),
            ),
        ])),
      ]);

  Widget _bookingCard(HomeStayAdminBooking b) => Card(
        margin: const EdgeInsets.only(bottom: 12),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppColors.lightBorder),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => _showBooking(b),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                  child: Text(b.stayTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                ),
                StatusBadge(status: b.status),
              ]),
              const SizedBox(height: 4),
              Text('${_date(b.checkIn)} → ${_date(b.checkOut)} • ${_money.format(b.totalAmount)}',
                  style: const TextStyle(fontSize: 13)),
              Text('Guest: ${b.guest.name} • Host: ${b.host.name}',
                  style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
              if (b.canAdminCancel)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: _busy.contains(b.id) ? null : () => _cancelBooking(b),
                    child: const Text('Cancel booking', style: TextStyle(color: AppColors.error)),
                  ),
                ),
            ]),
          ),
        ),
      );

  // ------------------------------------------------------------ helpers & dialogs

  Widget _person(HomeStayAdminPerson p) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(p.name, style: AppTextStyles.bodyBold),
          Text(p.phone.isEmpty ? '-' : p.phone, style: AppTextStyles.caption),
        ],
      );

  Widget _thumb(String? url, {double size = 48}) => ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Container(
          width: size,
          height: size,
          color: AppColors.lightBg,
          child: url != null && url.isNotEmpty
              ? Image.network(url,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const Icon(Icons.cottage_rounded, color: AppColors.textMuted))
              : const Icon(Icons.cottage_rounded, color: AppColors.textMuted),
        ),
      );

  Widget _kv(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(width: 140, child: Text(label, style: AppTextStyles.caption)),
          Expanded(child: SelectableText(value.isEmpty ? '-' : value, style: AppTextStyles.bodyBold)),
        ]),
      );

  Future<void> _dialog({required String title, required Widget status, required List<Widget> children, List<Widget> actions = const []}) =>
      showDialog<void>(
        context: context,
        builder: (ctx) => Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(children: [
                    Expanded(child: Text(title, style: AppTextStyles.h3)),
                    status,
                    IconButton(onPressed: () => Navigator.pop(ctx), icon: const Icon(Icons.close_rounded)),
                  ]),
                  const SizedBox(height: 12),
                  ...children,
                  if (actions.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    Wrap(spacing: 10, runSpacing: 10, alignment: WrapAlignment.end, children: actions),
                  ],
                ],
              ),
            ),
          ),
        ),
      );

  void _showStay(HomeStayAdminItem s) {
    _dialog(
      title: s.title,
      status: StatusBadge(status: s.statusKey),
      children: [
        if (s.images.isNotEmpty)
          SizedBox(
            height: 120,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: s.images.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) => InkWell(
                onTap: () => launchUrl(Uri.parse(s.images[i]), mode: LaunchMode.externalApplication),
                child: _thumb(s.images[i], size: 120),
              ),
            ),
          ),
        const SizedBox(height: 12),
        if (s.isSuspended && s.suspendedReason != null)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: AppColors.errorBg, borderRadius: BorderRadius.circular(10)),
            child: Text('Suspended: ${s.suspendedReason}', style: const TextStyle(color: AppColors.error)),
          ),
        _kv('Host', '${s.host.name} • ${s.host.phone}'),
        _kv('Type', '${s.stayTypeLabel} • ${s.maxGuests} guests • ${s.bedrooms} bedrooms • ${s.beds} beds • ${s.bathrooms} baths'),
        _kv('Price', '${_money.format(s.pricePerNight)} per night (paid to host at stay)'),
        _kv('Address', s.address),
        _kv('Public area', s.locationLabel),
        _kv('Amenities', s.amenities.map((a) => a.replaceAll('_', ' ')).join(', ')),
        _kv('Description', s.description),
        _kv('House rules', s.houseRules),
        _kv('Rating', s.rating == null ? 'No reviews yet' : '${s.rating!.toStringAsFixed(1)} ★ from ${s.ratingCount} reviews'),
        _kv('Bookings', '${s.totalBookings}'),
        _kv('Listed on', _date(s.createdAt, withTime: true)),
      ],
      actions: [
        OutlinedButton.icon(
          onPressed: () => launchUrl(
            Uri.parse('https://www.google.com/maps/search/?api=1&query=${s.latitude},${s.longitude}'),
            mode: LaunchMode.externalApplication,
          ),
          icon: const Icon(Icons.map_outlined, size: 18),
          label: const Text('Open in Maps'),
        ),
        OutlinedButton.icon(
          onPressed: () {
            Navigator.of(context).pop();
            _showBookingsFor(s);
          },
          icon: const Icon(Icons.receipt_long_outlined, size: 18),
          label: const Text('View bookings'),
        ),
        FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: s.isSuspended ? AppColors.success : AppColors.error),
          onPressed: () {
            Navigator.of(context).pop();
            _toggleSuspend(s);
          },
          icon: Icon(s.isSuspended ? Icons.settings_backup_restore_rounded : Icons.block_rounded, size: 18),
          label: Text(s.isSuspended ? 'Restore stay' : 'Suspend stay'),
        ),
      ],
    );
  }

  void _showBooking(HomeStayAdminBooking b) {
    _dialog(
      title: 'Booking at ${b.stayTitle}',
      status: StatusBadge(status: b.status),
      children: [
        _kv('Booking ID', b.id),
        _kv('Guest', '${b.guest.name} • ${b.guest.phone}'),
        _kv('Host', '${b.host.name} • ${b.host.phone}'),
        _kv('Stay', '${b.stayTitle} • ${b.stayLocation}'),
        _kv('Dates', '${_date(b.checkIn)} → ${_date(b.checkOut)} (${b.nights} nights)'),
        _kv('Guests', '${b.guests}'),
        _kv('Amount', '${_money.format(b.totalAmount)} (guest pays host at check-in)'),
        _kv('Status', b.statusLabel),
        if (b.messageToHost.isNotEmpty) _kv('Guest message', b.messageToHost),
        if (b.reason != null) _kv(b.status == 'REJECTED' ? 'Decline reason' : 'Cancel reason', b.reason!),
        if (b.cancelledBy != null) _kv('Cancelled by', b.cancelledBy!),
        if (b.reviewRating != null) _kv('Guest review', '${b.reviewRating} ★'),
        _kv('Requested on', _date(b.createdAt, withTime: true)),
      ],
      actions: [
        if (b.canAdminCancel)
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () {
              Navigator.of(context).pop();
              _cancelBooking(b);
            },
            icon: const Icon(Icons.cancel_outlined, size: 18),
            label: const Text('Cancel booking'),
          ),
      ],
    );
  }
}
