import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../bloc/parking_admin/parking_admin_cubit.dart';
import '../../bloc/parking_admin/parking_admin_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../models/admin_extra_models.dart';
import '../../models/admin_models.dart';
import '../../widgets/confirmation_dialog.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/list_toolbar.dart';
import '../../widgets/pagination_bar.dart';
import '../../widgets/responsive_layout.dart';
import '../../widgets/stat_card.dart';
import '../../widgets/status_badge.dart';
import 'package:sharingwalaadmin/widgets/view_revision.dart';

class ParkingAdminScreen extends StatefulWidget {
  const ParkingAdminScreen({super.key});

  @override
  State<ParkingAdminScreen> createState() => _ParkingAdminScreenState();
}

class _ParkingAdminScreenState extends State<ParkingAdminScreen>
    with SingleTickerProviderStateMixin {
  final _viewRevision = ViewRevision();

  late final TabController _tabController;

  String _slotsStatus = 'ALL';
  String _slotsSearch = '';
  int _slotsPage = 1;
  int _slotsLimit = 20;

  String _bookingsStatus = 'ALL';
  String _bookingsSearch = '';
  int _bookingsPage = 1;
  int _bookingsLimit = 20;
  String? _filterSlotId;
  String? _filterSlotTitle;

  final Set<String> _toggling = {};

  static const _slotFilters = <(String, String)>[
    ('ALL', 'All Spaces'),
    ('AVAILABLE', 'Available'),
    ('OCCUPIED', 'Occupied Now'),
    ('UNAVAILABLE', 'Paused'),
  ];

  static const _bookingFilters = <(String, String)>[
    ('ALL', 'All Bookings'),
    ('PENDING', 'Pending'),
    ('CONFIRMED', 'Confirmed'),
    ('COMPLETED', 'Completed'),
    ('CANCELLED', 'Cancelled'),
    ('REJECTED', 'Rejected'),
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _fetch();
  }

  @override
  void dispose() {
    _viewRevision.dispose();
    _tabController.dispose();
    super.dispose();
  }

  void _fetch() {
    context.read<ParkingAdminCubit>().fetchAll(
          slotsPage: _slotsPage,
          slotsLimit: _slotsLimit,
          slotsSearch: _slotsSearch,
          slotsStatus: _slotsStatus,
          bookingsPage: _bookingsPage,
          bookingsLimit: _bookingsLimit,
          bookingsSearch: _bookingsSearch,
          bookingsStatus: _bookingsStatus,
          slotId: _filterSlotId,
        );
  }

  Future<void> _toggleSlot(AdminParkingSlotItem slot) async {
    if (_toggling.contains(slot.id)) return;
    final next = !slot.isAvailable;
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => ConfirmationDialog(
        title: next ? 'Enable parking space?' : 'Pause parking space?',
        message: next
            ? '"${slot.title}" will become visible to drivers for new parking bookings.'
            : '"${slot.title}" will be hidden from search until re-enabled. Existing confirmed bookings remain unaffected.',
        confirmText: next ? 'Enable' : 'Pause',
        confirmColor: next ? AppColors.success : AppColors.warning,
      ),
    );
    if (result == null || !mounted) return;

    _viewRevision.update(() => _toggling.add(slot.id));
    final res = await context.read<ParkingAdminCubit>().toggleSlot(
          slot.id,
          next,
          slotsPage: _slotsPage,
          slotsLimit: _slotsLimit,
          slotsSearch: _slotsSearch,
          slotsStatus: _slotsStatus,
          bookingsPage: _bookingsPage,
          bookingsLimit: _bookingsLimit,
          bookingsSearch: _bookingsSearch,
          bookingsStatus: _bookingsStatus,
          slotId: _filterSlotId,
        );
    if (!mounted) return;
    _viewRevision.update(() => _toggling.remove(slot.id));
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(res.message),
      backgroundColor: res.ok ? AppColors.success : AppColors.error,
    ));
  }

  Future<void> _editSlot(AdminParkingSlotItem slot) async {
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _EditParkingSlotDialog(
        slot: slot,
        onSave: (payload) => context.read<ParkingAdminCubit>().updateSlot(
              slot.id,
              payload,
              slotsPage: _slotsPage,
              slotsLimit: _slotsLimit,
              slotsSearch: _slotsSearch,
              slotsStatus: _slotsStatus,
              bookingsPage: _bookingsPage,
              bookingsLimit: _bookingsLimit,
              bookingsSearch: _bookingsSearch,
              bookingsStatus: _bookingsStatus,
              slotId: _filterSlotId,
            ),
      ),
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Parking space updated successfully'),
        backgroundColor: AppColors.success,
      ));
    }
  }

  Future<void> _deleteSlot(AdminParkingSlotItem slot) async {
    if (_toggling.contains(slot.id)) return;
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => ConfirmationDialog(
        title: 'Delete parking space?',
        message:
            'Are you sure you want to permanently remove "${slot.title}"? This will also remove its booking history.',
        confirmText: 'Delete',
        confirmColor: AppColors.error,
      ),
    );
    if (result == null || !mounted) return;

    _viewRevision.update(() => _toggling.add(slot.id));
    final res = await context.read<ParkingAdminCubit>().deleteSlot(
          slot.id,
          slotsPage: _slotsPage,
          slotsLimit: _slotsLimit,
          slotsSearch: _slotsSearch,
          slotsStatus: _slotsStatus,
          bookingsPage: _bookingsPage,
          bookingsLimit: _bookingsLimit,
          bookingsSearch: _bookingsSearch,
          bookingsStatus: _bookingsStatus,
          slotId: _filterSlotId,
        );
    if (!mounted) return;
    _viewRevision.update(() => _toggling.remove(slot.id));
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(res.message),
      backgroundColor: res.ok ? AppColors.success : AppColors.error,
    ));
  }

  Future<void> _updateBookingStatus(
    AdminParkingBookingItem b,
    String nextStatus,
  ) async {
    if (_toggling.contains(b.id)) return;
    final needsReason = nextStatus == 'REJECTED' || nextStatus == 'CANCELLED';
    final label = switch (nextStatus) {
      'CONFIRMED' => 'Confirm booking?',
      'COMPLETED' => 'Mark booking completed?',
      'REJECTED' => 'Reject booking?',
      'CANCELLED' => 'Cancel booking?',
      _ => 'Update booking?',
    };
    final color = switch (nextStatus) {
      'CONFIRMED' => AppColors.success,
      'COMPLETED' => AppColors.primary,
      'REJECTED' || 'CANCELLED' => AppColors.error,
      _ => AppColors.primary,
    };

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => ConfirmationDialog(
        title: label,
        message:
            'Update booking for "${b.slotTitle}" (${b.customerName}) to $nextStatus.',
        confirmText: nextStatus == 'CONFIRMED'
            ? 'Confirm'
            : (nextStatus == 'COMPLETED'
                ? 'Complete'
                : (nextStatus == 'REJECTED' ? 'Reject' : 'Cancel')),
        confirmColor: color,
        requireReason: needsReason,
        reasonHint: needsReason ? 'Enter reason for driver/host' : null,
      ),
    );
    if (result == null || !mounted) return;

    _viewRevision.update(() => _toggling.add(b.id));
    final res = await context.read<ParkingAdminCubit>().updateBookingStatus(
          b.id,
          nextStatus,
          reason: result['reason']?.toString(),
          slotsPage: _slotsPage,
          slotsLimit: _slotsLimit,
          slotsSearch: _slotsSearch,
          slotsStatus: _slotsStatus,
          bookingsPage: _bookingsPage,
          bookingsLimit: _bookingsLimit,
          bookingsSearch: _bookingsSearch,
          bookingsStatus: _bookingsStatus,
          slotId: _filterSlotId,
        );
    if (!mounted) return;
    _viewRevision.update(() => _toggling.remove(b.id));
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(res.message),
      backgroundColor: res.ok ? AppColors.success : AppColors.error,
    ));
  }

  String _formatDateTime(String raw) {
    if (raw.isEmpty) return '-';
    final dt = DateTime.tryParse(raw)?.toLocal();
    if (dt == null) return raw;
    return DateFormat('dd MMM yyyy, hh:mm a').format(dt);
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
      body: BlocBuilder<ParkingAdminCubit, ParkingAdminState>(
        builder: (context, state) {
          final isLoading = state is ParkingAdminLoading;
          final stats =
              state is ParkingAdminLoaded ? state.stats : const AdminParkingStats();

          return RefreshIndicator(
            onRefresh: () async => _fetch(),
            child: ListView(
              padding: EdgeInsets.all(isMobile ? 12 : 24),
              children: [
                ListToolbar(
                  title: 'Parking spaces & bookings monitoring',
                  subtitle: state is ParkingAdminLoaded
                      ? '${stats.totalSpaces} listed spaces • ${stats.occupiedNow} occupied right now • ${stats.pendingRequests} pending requests'
                      : 'Monitor host parking spaces, live occupancy, and driver bookings',
                  actions: [
                    OutlinedButton.icon(
                      onPressed: () => context.go('/parking-kyc'),
                      icon: const Icon(Icons.badge_outlined, size: 17),
                      label: const Text('Parking KYC'),
                    ),
                    RefreshAction(busy: isLoading, onPressed: _fetch),
                  ],
                ),
                const SizedBox(height: 18),
                _buildStatsGrid(stats, isMobile),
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
                          controller: _tabController,
                          labelColor: AppColors.textDark,
                          unselectedLabelColor: AppColors.textMuted,
                          indicatorColor: AppColors.primary,
                          indicatorWeight: 3,
                          labelStyle: AppTextStyles.bodyBold,
                          onTap: (_) => _viewRevision.refresh(),
                          tabs: [
                            Tab(
                              text: state is ParkingAdminLoaded
                                  ? 'Parking Spaces (${state.slotsPage.total})'
                                  : 'Parking Spaces',
                            ),
                            Tab(
                              text: state is ParkingAdminLoaded
                                  ? 'Bookings (${state.bookingsPage.total})'
                                  : 'Bookings',
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 1, color: AppColors.lightBorder),
                      if (state is ParkingAdminLoading)
                        const Padding(
                          padding: EdgeInsets.all(48),
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else if (state is ParkingAdminError)
                        Padding(
                          padding: const EdgeInsets.all(32),
                          child: EmptyState(
                            icon: Icons.error_outline_rounded,
                            title: 'Could not load parking data',
                            message: state.message,
                            onRetry: _fetch,
                          ),
                        )
                      else if (state is ParkingAdminLoaded)
                        _tabController.index == 0
                            ? _buildSpacesTab(state, isMobile)
                            : _buildBookingsTab(state, isMobile),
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

  Widget _buildStatsGrid(AdminParkingStats stats, bool isMobile) {
    final currency = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);
    final cards = [
      StatCard(
        title: 'Total Spaces',
        value: '${stats.totalSpaces}',
        subtitle: '${stats.activeSpaces} active • ${stats.inactiveSpaces} paused',
        icon: Icons.local_parking_rounded,
        iconColor: AppColors.primaryDark,
        iconBgColor: AppColors.primaryLight,
        isSelected: _tabController.index == 0 && _slotsStatus == 'ALL',
        onTap: () {
          _viewRevision.update(() {
            _tabController.index = 0;
            _slotsStatus = 'ALL';
            _slotsPage = 1;
          });
          _fetch();
        },
      ),
      StatCard(
        title: 'Occupied Now',
        value: '${stats.occupiedNow}',
        subtitle: 'Live active parking',
        icon: Icons.directions_car_filled_rounded,
        iconColor: AppColors.info,
        iconBgColor: AppColors.infoBg,
        isSelected: _tabController.index == 0 && _slotsStatus == 'OCCUPIED',
        onTap: () {
          _viewRevision.update(() {
            _tabController.index = 0;
            _slotsStatus = 'OCCUPIED';
            _slotsPage = 1;
          });
          _fetch();
        },
      ),
      StatCard(
        title: 'Pending Requests',
        value: '${stats.pendingRequests}',
        subtitle: '${stats.totalBookings} total bookings',
        icon: Icons.pending_actions_rounded,
        iconColor: AppColors.warning,
        iconBgColor: AppColors.warningBg,
        isSelected: _tabController.index == 1 && _bookingsStatus == 'PENDING',
        onTap: () {
          _viewRevision.update(() {
            _tabController.index = 1;
            _bookingsStatus = 'PENDING';
            _bookingsPage = 1;
          });
          _fetch();
        },
      ),
      StatCard(
        title: 'Confirmed & Done',
        value: '${stats.confirmedBookings + stats.completedBookings}',
        subtitle:
            '${stats.confirmedBookings} confirmed • ${stats.completedBookings} completed',
        icon: Icons.verified_rounded,
        iconColor: AppColors.success,
        iconBgColor: AppColors.successBg,
        isSelected: _tabController.index == 1 && _bookingsStatus == 'CONFIRMED',
        onTap: () {
          _viewRevision.update(() {
            _tabController.index = 1;
            _bookingsStatus = 'CONFIRMED';
            _bookingsPage = 1;
          });
          _fetch();
        },
      ),
      StatCard(
        title: 'Parking Revenue',
        value: currency.format(stats.totalRevenue),
        subtitle: '${stats.cancelledBookings} cancelled/rejected',
        icon: Icons.currency_rupee_rounded,
        iconColor: AppColors.purple,
        iconBgColor: AppColors.purpleBg,
        onTap: () {
          _viewRevision.update(() {
            _tabController.index = 1;
            _bookingsStatus = 'COMPLETED';
            _bookingsPage = 1;
          });
          _fetch();
        },
      ),
    ];

    if (isMobile) {
      return Column(
        children: [
          for (int i = 0; i < cards.length; i++) ...[
            cards[i],
            if (i < cards.length - 1) const SizedBox(height: 12),
          ],
        ],
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = constraints.maxWidth > 1180
            ? 5
            : (constraints.maxWidth > 760 ? 3 : 2);
        const gap = 14.0;
        final itemWidth = (constraints.maxWidth - gap * (cols - 1)) / cols;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: cards
              .map((card) => SizedBox(width: itemWidth, child: card))
              .toList(),
        );
      },
    );
  }

  Widget _buildSpacesTab(ParkingAdminLoaded state, bool isMobile) {
    return Padding(
      padding: EdgeInsets.all(isMobile ? 12 : 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.spaceBetween,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _slotFilters.map((f) {
                  final selected = _slotsStatus == f.$1;
                  return ChoiceChip(
                    label: Text(f.$2),
                    selected: selected,
                    onSelected: (_) {
                      _viewRevision.update(() {
                        _slotsStatus = f.$1;
                        _slotsPage = 1;
                      });
                      _fetch();
                    },
                    selectedColor: AppColors.primarySoft,
                    labelStyle: AppTextStyles.caption.copyWith(
                      fontWeight: FontWeight.w600,
                      color: selected ? AppColors.primaryDark : AppColors.textMuted,
                    ),
                  );
                }).toList(),
              ),
              SizedBox(
                width: isMobile ? double.infinity : 320,
                child: SearchField(
                  initialValue: _slotsSearch,
                  hintText: 'Search space title, area, host or phone',
                  onSearch: (q) {
                    _viewRevision.update(() {
                      _slotsSearch = q;
                      _slotsPage = 1;
                    });
                    _fetch();
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (state.slotsPage.items.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: EmptyState(
                icon: Icons.local_parking_outlined,
                title: 'No parking spaces found',
                message: 'Try clearing the search query or switching filters.',
              ),
            )
          else if (isMobile)
            Column(
              children: state.slotsPage.items.map(_buildSlotMobileCard).toList(),
            )
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 960),
                child: DataTable(
                  headingRowColor: WidgetStateProperty.all(AppColors.lightBg),
                  columnSpacing: 22,
                  columns: const [
                    DataColumn(label: Text('SPACE')),
                    DataColumn(label: Text('HOST')),
                    DataColumn(label: Text('VEHICLES & RATE')),
                    DataColumn(label: Text('BOOKINGS')),
                    DataColumn(label: Text('REVENUE')),
                    DataColumn(label: Text('STATUS')),
                    DataColumn(label: Text('ACTIONS')),
                  ],
                  rows: state.slotsPage.items.map(_buildSlotRow).toList(),
                ),
              ),
            ),
          const SizedBox(height: 14),
          PaginationBar(
            page: state.slotsPage.page,
            totalPages: state.slotsPage.totalPages,
            total: state.slotsPage.total,
            limit: _slotsLimit,
            itemLabel: 'spaces',
            onPageChanged: (p) {
              _viewRevision.update(() => _slotsPage = p);
              _fetch();
            },
            onLimitChanged: (l) {
              _viewRevision.update(() {
                _slotsLimit = l;
                _slotsPage = 1;
              });
              _fetch();
            },
          ),
        ],
      ),
    );
  }

  DataRow _buildSlotRow(AdminParkingSlotItem slot) {
    final statusBadge = slot.occupiedNow
        ? const StatusBadge(status: 'OCCUPIED')
        : (slot.isAvailable
            ? const StatusBadge(status: 'AVAILABLE')
            : const StatusBadge(status: 'PAUSED'));

    return DataRow(
      cells: [
        DataCell(
          InkWell(
            onTap: () => _showSlotDetails(slot),
            child: Row(
              children: [
                _thumb(slot.images.isNotEmpty ? slot.images.first : null,
                    Icons.local_parking_rounded),
                const SizedBox(width: 10),
                SizedBox(
                  width: 220,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        slot.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodyBold,
                      ),
                      Text(
                        slot.address,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.caption,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        DataCell(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(slot.ownerName, style: AppTextStyles.bodyBold),
              Text(
                slot.ownerPhone.isEmpty ? '-' : slot.ownerPhone,
                style: AppTextStyles.caption,
              ),
            ],
          ),
        ),
        DataCell(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('₹${slot.pricePerHour.toStringAsFixed(0)}/hr',
                  style: AppTextStyles.bodyBold),
              Text(
                slot.vehicleTypes.isEmpty
                    ? 'Any vehicle'
                    : slot.vehicleTypes.join(', '),
                style: AppTextStyles.caption,
              ),
            ],
          ),
        ),
        DataCell(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('${slot.totalBookingsCount} total',
                  style: AppTextStyles.bodyBold),
              Text(
                '${slot.activeBookingCount} active • ${slot.pendingRequestsCount} pending',
                style: AppTextStyles.caption,
              ),
            ],
          ),
        ),
        DataCell(Text(
          '₹${slot.revenue.toStringAsFixed(0)}',
          style: AppTextStyles.bodyBold,
        )),
        DataCell(statusBadge),
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: 'Inspect space',
                icon: const Icon(Icons.visibility_outlined, size: 19),
                onPressed: () => _showSlotDetails(slot),
              ),
              IconButton(
                tooltip: 'Edit space',
                icon: const Icon(Icons.edit_outlined, size: 19, color: AppColors.primary),
                onPressed: _toggling.contains(slot.id) ? null : () => _editSlot(slot),
              ),
              IconButton(
                tooltip: slot.isAvailable ? 'Pause space' : 'Enable space',
                icon: Icon(
                  slot.isAvailable
                      ? Icons.pause_circle_outline_rounded
                      : Icons.play_circle_outline_rounded,
                  size: 20,
                  color: slot.isAvailable ? AppColors.warning : AppColors.success,
                ),
                onPressed:
                    _toggling.contains(slot.id) ? null : () => _toggleSlot(slot),
              ),
              IconButton(
                tooltip: 'Delete space',
                icon: const Icon(Icons.delete_outline_rounded, size: 19, color: AppColors.error),
                onPressed: _toggling.contains(slot.id) ? null : () => _deleteSlot(slot),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSlotMobileCard(AdminParkingSlotItem slot) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.lightBorder),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _showSlotDetails(slot),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _thumb(slot.images.isNotEmpty ? slot.images.first : null,
                      Icons.local_parking_rounded),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(slot.title,
                            style: const TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 15)),
                        const SizedBox(height: 2),
                        Text(slot.address,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 12, color: AppColors.textMuted)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  StatusBadge(
                    status: slot.occupiedNow
                        ? 'OCCUPIED'
                        : (slot.isAvailable ? 'AVAILABLE' : 'PAUSED'),
                  ),
                  Chip(
                    label: Text('₹${slot.pricePerHour.toStringAsFixed(0)}/hr'),
                    visualDensity: VisualDensity.compact,
                  ),
                  Chip(
                    label: Text('${slot.totalBookingsCount} bookings'),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text('Host: ${slot.ownerName}',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.textMuted)),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextButton(
                        onPressed: _toggling.contains(slot.id)
                            ? null
                            : () => _editSlot(slot),
                        child: const Text('Edit'),
                      ),
                      TextButton(
                        onPressed: _toggling.contains(slot.id)
                            ? null
                            : () => _toggleSlot(slot),
                        child: Text(slot.isAvailable ? 'Pause' : 'Enable'),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBookingsTab(ParkingAdminLoaded state, bool isMobile) {
    return Padding(
      padding: EdgeInsets.all(isMobile ? 12 : 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_filterSlotId != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: InputChip(
                label: Text('Filtered by space: ${_filterSlotTitle ?? _filterSlotId}'),
                onDeleted: () {
                  _viewRevision.update(() {
                    _filterSlotId = null;
                    _filterSlotTitle = null;
                    _bookingsPage = 1;
                  });
                  _fetch();
                },
              ),
            ),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.spaceBetween,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _bookingFilters.map((f) {
                  final selected = _bookingsStatus == f.$1;
                  return ChoiceChip(
                    label: Text(f.$2),
                    selected: selected,
                    onSelected: (_) {
                      _viewRevision.update(() {
                        _bookingsStatus = f.$1;
                        _bookingsPage = 1;
                      });
                      _fetch();
                    },
                    selectedColor: AppColors.primarySoft,
                    labelStyle: AppTextStyles.caption.copyWith(
                      fontWeight: FontWeight.w600,
                      color: selected ? AppColors.primaryDark : AppColors.textMuted,
                    ),
                  );
                }).toList(),
              ),
              SizedBox(
                width: isMobile ? double.infinity : 320,
                child: SearchField(
                  initialValue: _bookingsSearch,
                  hintText: 'Search space, host, driver or phone',
                  onSearch: (q) {
                    _viewRevision.update(() {
                      _bookingsSearch = q;
                      _bookingsPage = 1;
                    });
                    _fetch();
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (state.bookingsPage.items.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: EmptyState(
                icon: Icons.event_busy_outlined,
                title: 'No parking bookings found',
                message: 'Try clearing filters or search keywords.',
              ),
            )
          else if (isMobile)
            Column(
              children: state.bookingsPage.items.map(_buildBookingMobileCard).toList(),
            )
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 960),
                child: DataTable(
                  headingRowColor: WidgetStateProperty.all(AppColors.lightBg),
                  columnSpacing: 20,
                  columns: const [
                    DataColumn(label: Text('SPACE & HOST')),
                    DataColumn(label: Text('DRIVER & KYC')),
                    DataColumn(label: Text('SCHEDULE')),
                    DataColumn(label: Text('VEHICLE & PLAN')),
                    DataColumn(label: Text('AMOUNT')),
                    DataColumn(label: Text('STATUS')),
                    DataColumn(label: Text('ACTIONS')),
                  ],
                  rows: state.bookingsPage.items.map(_buildBookingRow).toList(),
                ),
              ),
            ),
          const SizedBox(height: 14),
          PaginationBar(
            page: state.bookingsPage.page,
            totalPages: state.bookingsPage.totalPages,
            total: state.bookingsPage.total,
            limit: _bookingsLimit,
            itemLabel: 'bookings',
            onPageChanged: (p) {
              _viewRevision.update(() => _bookingsPage = p);
              _fetch();
            },
            onLimitChanged: (l) {
              _viewRevision.update(() {
                _bookingsLimit = l;
                _bookingsPage = 1;
              });
              _fetch();
            },
          ),
        ],
      ),
    );
  }

  DataRow _buildBookingRow(AdminParkingBookingItem b) {
    return DataRow(
      cells: [
        DataCell(
          SizedBox(
            width: 210,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(b.slotTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                Text('Host: ${b.ownerName}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.textMuted)),
              ],
            ),
          ),
        ),
        DataCell(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(b.customerName,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(width: 6),
                  Icon(
                    b.customerKycVerified
                        ? Icons.verified_user_rounded
                        : Icons.gpp_maybe_outlined,
                    size: 15,
                    color: b.customerKycVerified
                        ? AppColors.success
                        : AppColors.warning,
                  ),
                ],
              ),
              Text(b.customerPhone.isEmpty ? '-' : b.customerPhone,
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textMuted)),
            ],
          ),
        ),
        DataCell(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(_formatDateTime(b.bookingDate),
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              Text('Ends: ${_formatDateTime(b.endAt)}',
                  style: const TextStyle(
                      fontSize: 11, color: AppColors.textMuted)),
            ],
          ),
        ),
        DataCell(Text('${b.vehicleType} • ${b.planType} (${b.durationHours}h)')),
        DataCell(Text(
          '₹${b.totalAmount.toStringAsFixed(0)}',
          style: const TextStyle(fontWeight: FontWeight.w700),
        )),
        DataCell(StatusBadge(status: b.status)),
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: 'Booking details',
                icon: const Icon(Icons.visibility_outlined, size: 19),
                onPressed: () => _showBookingDetails(b),
              ),
              if (b.status == 'PENDING') ...[
                IconButton(
                  tooltip: 'Confirm booking',
                  icon: const Icon(Icons.check_circle_outline_rounded,
                      size: 19, color: AppColors.success),
                  onPressed: _toggling.contains(b.id)
                      ? null
                      : () => _updateBookingStatus(b, 'CONFIRMED'),
                ),
                IconButton(
                  tooltip: 'Reject booking',
                  icon: const Icon(Icons.cancel_outlined,
                      size: 19, color: AppColors.error),
                  onPressed: _toggling.contains(b.id)
                      ? null
                      : () => _updateBookingStatus(b, 'REJECTED'),
                ),
              ] else if (b.status == 'CONFIRMED') ...[
                IconButton(
                  tooltip: 'Mark completed',
                  icon: const Icon(Icons.task_alt_rounded,
                      size: 19, color: AppColors.primary),
                  onPressed: _toggling.contains(b.id)
                      ? null
                      : () => _updateBookingStatus(b, 'COMPLETED'),
                ),
                IconButton(
                  tooltip: 'Cancel booking',
                  icon: const Icon(Icons.block_rounded,
                      size: 19, color: AppColors.error),
                  onPressed: _toggling.contains(b.id)
                      ? null
                      : () => _updateBookingStatus(b, 'CANCELLED'),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBookingMobileCard(AdminParkingBookingItem b) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.lightBorder),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _showBookingDetails(b),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(b.slotTitle,
                        style: AppTextStyles.bodyBold.copyWith(fontSize: 15)),
                  ),
                  StatusBadge(status: b.status),
                ],
              ),
              const SizedBox(height: 6),
              Text('Driver: ${b.customerName} (${b.customerPhone})',
                  style: AppTextStyles.body.copyWith(fontSize: 13)),
              Text('Host: ${b.ownerName}', style: AppTextStyles.caption),
              const SizedBox(height: 6),
              Text(
                '${_formatDateTime(b.bookingDate)} • ${b.vehicleType} • ₹${b.totalAmount.toStringAsFixed(0)}',
                style: AppTextStyles.caption.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppColors.textDark,
                ),
              ),
              if (b.status == 'PENDING' || b.status == 'CONFIRMED') ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    if (b.status == 'PENDING') ...[
                      TextButton(
                        onPressed: _toggling.contains(b.id)
                            ? null
                            : () => _updateBookingStatus(b, 'CONFIRMED'),
                        child: Text('Confirm',
                            style: AppTextStyles.button.copyWith(color: AppColors.success)),
                      ),
                      TextButton(
                        onPressed: _toggling.contains(b.id)
                            ? null
                            : () => _updateBookingStatus(b, 'REJECTED'),
                        child: Text('Reject',
                            style: AppTextStyles.button.copyWith(color: AppColors.error)),
                      ),
                    ] else if (b.status == 'CONFIRMED') ...[
                      TextButton(
                        onPressed: _toggling.contains(b.id)
                            ? null
                            : () => _updateBookingStatus(b, 'COMPLETED'),
                        child: Text('Complete',
                            style: AppTextStyles.button.copyWith(color: AppColors.primary)),
                      ),
                      TextButton(
                        onPressed: _toggling.contains(b.id)
                            ? null
                            : () => _updateBookingStatus(b, 'CANCELLED'),
                        child: Text('Cancel',
                            style: AppTextStyles.button.copyWith(color: AppColors.error)),
                      ),
                    ],
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _thumb(String? url, IconData fallbackIcon) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 48,
        height: 48,
        color: AppColors.lightBg,
        child: url != null && url.isNotEmpty
            ? Image.network(
                url,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) =>
                    Icon(fallbackIcon, color: AppColors.textMuted),
              )
            : Icon(fallbackIcon, color: AppColors.textMuted),
      ),
    );
  }

  void _showSlotDetails(AdminParkingSlotItem slot) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(slot.title, style: AppTextStyles.h2),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(slot.address,
                    style: const TextStyle(color: AppColors.textMuted)),
                const SizedBox(height: 14),
                if (slot.images.isNotEmpty) ...[
                  SizedBox(
                    height: 150,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: slot.images.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 10),
                      itemBuilder: (_, i) => ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.network(
                          slot.images[i],
                          width: 220,
                          height: 150,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Container(
                            width: 220,
                            color: AppColors.lightBg,
                            child: const Icon(Icons.broken_image_outlined),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                _kv('Host', '${slot.ownerName} (${slot.ownerPhone})'),
                _kv('Hourly Rate', '₹${slot.pricePerHour.toStringAsFixed(0)}/hr'),
                _kv(
                  'Plans & Discounts',
                  '${slot.allowWeekly ? "Weekly (${slot.weeklyDiscountPercent.toStringAsFixed(0)}% off)" : "No Weekly"} • '
                      '${slot.allowMonthly ? "Monthly (${slot.monthlyDiscountPercent.toStringAsFixed(0)}% off)" : "No Monthly"}',
                ),
                _kv('Vehicle Types',
                    slot.vehicleTypes.isEmpty ? 'Any' : slot.vehicleTypes.join(', ')),
                if (slot.description.isNotEmpty)
                  _kv('Description', slot.description),
                _kv('Coordinates',
                    '${slot.latitude.toStringAsFixed(5)}, ${slot.longitude.toStringAsFixed(5)}'),
                _kv('Bookings',
                    '${slot.totalBookingsCount} total • ${slot.activeBookingCount} active • ${slot.pendingRequestsCount} pending'),
                _kv('Revenue', '₹${slot.revenue.toStringAsFixed(0)}'),
                _kv('Created', _formatDateTime(slot.createdAt)),
                const SizedBox(height: 18),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    OutlinedButton.icon(
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      label: const Text('Edit Space'),
                      onPressed: () {
                        Navigator.pop(ctx);
                        _editSlot(slot);
                      },
                    ),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.receipt_long_outlined, size: 18),
                      label: const Text('View space bookings'),
                      onPressed: () {
                        Navigator.pop(ctx);
                        _viewRevision.update(() {
                          _filterSlotId = slot.id;
                          _filterSlotTitle = slot.title;
                          _tabController.index = 1;
                          _bookingsPage = 1;
                        });
                        _fetch();
                      },
                    ),
                    ElevatedButton.icon(
                      icon: Icon(
                        slot.isAvailable
                            ? Icons.pause_circle_outline
                            : Icons.play_circle_outline,
                        size: 18,
                      ),
                      label: Text(
                          slot.isAvailable ? 'Pause Space' : 'Enable Space'),
                      onPressed: () {
                        Navigator.pop(ctx);
                        _toggleSlot(slot);
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showBookingDetails(AdminParkingBookingItem b) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 540),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text('Booking Details', style: AppTextStyles.h2),
                    ),
                    StatusBadge(status: b.status),
                    const SizedBox(width: 8),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _kv('Space', b.slotTitle),
                _kv('Address', b.slotAddress),
                _kv('Host', '${b.ownerName} (${b.ownerPhone})'),
                _kv('Driver', '${b.customerName} (${b.customerPhone})'),
                _kv('Driver KYC',
                    b.customerKycVerified ? 'Verified' : 'Not Verified'),
                _kv('Vehicle & Plan',
                    '${b.vehicleType} • ${b.planType} (${b.durationHours}h)'),
                _kv('Start Time', _formatDateTime(b.bookingDate)),
                _kv('End Time', _formatDateTime(b.endAt)),
                _kv('Total Amount', '₹${b.totalAmount.toStringAsFixed(0)}'),
                if (b.vacatedAt != null)
                  _kv('Vacated Early',
                      '${_formatDateTime(b.vacatedAt!)} (${b.vacatedBy ?? 'HOST'})'),
                if (b.rejectedReason != null && b.rejectedReason!.isNotEmpty)
                  _kv('Decline Reason', b.rejectedReason!),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  alignment: WrapAlignment.end,
                  children: [
                    if (b.status == 'PENDING') ...[
                      OutlinedButton.icon(
                        icon: const Icon(Icons.cancel_outlined, size: 18, color: AppColors.error),
                        label: const Text('Reject', style: TextStyle(color: AppColors.error)),
                        onPressed: () {
                          Navigator.pop(ctx);
                          _updateBookingStatus(b, 'REJECTED');
                        },
                      ),
                      ElevatedButton.icon(
                        icon: const Icon(Icons.check_circle_outline, size: 18),
                        label: const Text('Confirm Booking'),
                        onPressed: () {
                          Navigator.pop(ctx);
                          _updateBookingStatus(b, 'CONFIRMED');
                        },
                      ),
                    ] else if (b.status == 'CONFIRMED') ...[
                      OutlinedButton.icon(
                        icon: const Icon(Icons.block_rounded, size: 18, color: AppColors.error),
                        label: const Text('Cancel', style: TextStyle(color: AppColors.error)),
                        onPressed: () {
                          Navigator.pop(ctx);
                          _updateBookingStatus(b, 'CANCELLED');
                        },
                      ),
                      ElevatedButton.icon(
                        icon: const Icon(Icons.task_alt_rounded, size: 18),
                        label: const Text('Mark Completed'),
                        onPressed: () {
                          Navigator.pop(ctx);
                          _updateBookingStatus(b, 'COMPLETED');
                        },
                      ),
                    ],
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Close'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _kv(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: AppTextStyles.caption.copyWith(
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? '-' : value,
              style: AppTextStyles.body.copyWith(
                fontWeight: FontWeight.w500,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EditParkingSlotDialog extends StatefulWidget {
  final AdminParkingSlotItem slot;
  final Future<ActionResult> Function(Map<String, dynamic> payload) onSave;

  const _EditParkingSlotDialog({
    required this.slot,
    required this.onSave,
  });

  @override
  State<_EditParkingSlotDialog> createState() => _EditParkingSlotDialogState();
}

class _EditParkingSlotDialogState extends State<_EditParkingSlotDialog> {
  final _viewRevision = ViewRevision();

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _addressCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _priceCtrl;
  late final TextEditingController _weeklyDiscCtrl;
  late final TextEditingController _monthlyDiscCtrl;

  late Set<String> _vehicleTypes;
  late bool _allowWeekly;
  late bool _allowMonthly;
  late bool _isAvailable;
  bool _saving = false;
  String? _error;

  static const _allVehicleTypes = <(String, String)>[
    ('car', 'Car'),
    ('bike', 'Bike'),
    ('other', 'Other'),
  ];

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.slot.title);
    _addressCtrl = TextEditingController(text: widget.slot.address);
    _descCtrl = TextEditingController(text: widget.slot.description);
    _priceCtrl = TextEditingController(
      text: widget.slot.pricePerHour.toStringAsFixed(0),
    );
    _weeklyDiscCtrl = TextEditingController(
      text: widget.slot.weeklyDiscountPercent.toStringAsFixed(0),
    );
    _monthlyDiscCtrl = TextEditingController(
      text: widget.slot.monthlyDiscountPercent.toStringAsFixed(0),
    );
    _vehicleTypes = widget.slot.vehicleTypes
        .map((e) => e.toLowerCase())
        .where((e) => e == 'car' || e == 'bike' || e == 'other')
        .toSet();
    if (_vehicleTypes.isEmpty) _vehicleTypes = {'car'};
    _allowWeekly = widget.slot.allowWeekly;
    _allowMonthly = widget.slot.allowMonthly;
    _isAvailable = widget.slot.isAvailable;
  }

  @override
  void dispose() {
    _viewRevision.dispose();
    _titleCtrl.dispose();
    _addressCtrl.dispose();
    _descCtrl.dispose();
    _priceCtrl.dispose();
    _weeklyDiscCtrl.dispose();
    _monthlyDiscCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_vehicleTypes.isEmpty) {
      _viewRevision.update(() => _error = 'Select at least one vehicle type.');
      return;
    }

    _viewRevision.update(() {
      _saving = true;
      _error = null;
    });

    final payload = <String, dynamic>{
      'title': _titleCtrl.text.trim(),
      'address': _addressCtrl.text.trim(),
      'description': _descCtrl.text.trim(),
      'pricePerHour': double.parse(_priceCtrl.text.trim()),
      'vehicleTypes': _vehicleTypes.toList(),
      'allowWeekly': _allowWeekly,
      'weeklyDiscountPercent': double.tryParse(_weeklyDiscCtrl.text.trim()) ?? 15,
      'allowMonthly': _allowMonthly,
      'monthlyDiscountPercent': double.tryParse(_monthlyDiscCtrl.text.trim()) ?? 25,
      'isAvailable': _isAvailable,
    };

    final res = await widget.onSave(payload);
    if (!mounted) return;
    if (res.ok) {
      Navigator.of(context).pop(true);
    } else {
      _viewRevision.update(() {
        _saving = false;
        _error = res.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: _viewRevision,
    builder: (context, _, _) => _buildContent(context),
  );

  Widget _buildContent(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 580),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text('Update Parking Space', style: AppTextStyles.h2),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: _saving ? null : () => Navigator.pop(context, false),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (_error != null) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.errorBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(_error!,
                        style: const TextStyle(color: AppColors.error, fontSize: 13)),
                  ),
                  const SizedBox(height: 12),
                ],
                TextFormField(
                  controller: _titleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Space Title',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Title is required' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _addressCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Address',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) => (v == null || v.trim().length < 3)
                      ? 'Address must be at least 3 characters'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _priceCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Hourly Price (₹)',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) {
                    final parsed = double.tryParse((v ?? '').trim());
                    if (parsed == null || parsed <= 0) {
                      return 'Enter a valid positive hourly price';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                const Text('Allowed Vehicle Types',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  children: _allVehicleTypes.map((vt) {
                    final selected = _vehicleTypes.contains(vt.$1);
                    return FilterChip(
                      label: Text(vt.$2),
                      selected: selected,
                      onSelected: (val) {
                        _viewRevision.update(() {
                          if (val) {
                            _vehicleTypes.add(vt.$1);
                          } else {
                            _vehicleTypes.remove(vt.$1);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Weekly Plan', style: TextStyle(fontSize: 14)),
                        value: _allowWeekly,
                        onChanged: (v) => _viewRevision.update(() => _allowWeekly = v),
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 130,
                      child: TextFormField(
                        controller: _weeklyDiscCtrl,
                        enabled: _allowWeekly,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Weekly % Off',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Monthly Plan', style: TextStyle(fontSize: 14)),
                        value: _allowMonthly,
                        onChanged: (v) => _viewRevision.update(() => _allowMonthly = v),
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 130,
                      child: TextFormField(
                        controller: _monthlyDiscCtrl,
                        enabled: _allowMonthly,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Monthly % Off',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Description / Notes (optional)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Available for Booking',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text(
                    _isAvailable
                        ? 'Drivers can see and book this space'
                        : 'Hidden from driver search (paused)',
                    style: const TextStyle(fontSize: 12),
                  ),
                  value: _isAvailable,
                  onChanged: (v) => _viewRevision.update(() => _isAvailable = v),
                ),
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: _saving ? null : () => Navigator.pop(context, false),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton.icon(
                      onPressed: _saving ? null : _submit,
                      icon: _saving
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.save_outlined, size: 18),
                      label: Text(_saving ? 'Saving...' : 'Save Changes'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
