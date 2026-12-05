import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../../bloc/parking_admin/parking_admin_cubit.dart';
import '../../bloc/parking_admin/parking_admin_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../models/admin_models.dart';
import '../../widgets/confirmation_dialog.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/list_toolbar.dart';
import '../../widgets/pagination_bar.dart';
import '../../widgets/responsive_layout.dart';
import '../../widgets/stat_card.dart';
import '../../widgets/status_badge.dart';

class ParkingAdminScreen extends StatefulWidget {
  const ParkingAdminScreen({super.key});

  @override
  State<ParkingAdminScreen> createState() => _ParkingAdminScreenState();
}

class _ParkingAdminScreenState extends State<ParkingAdminScreen>
    with SingleTickerProviderStateMixin {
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

    setState(() => _toggling.add(slot.id));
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
        );
    if (!mounted) return;
    setState(() => _toggling.remove(slot.id));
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
  Widget build(BuildContext context) {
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
                    RefreshAction(busy: isLoading, onPressed: _fetch),
                  ],
                ),
                const SizedBox(height: 18),
                _buildStatsGrid(stats, isMobile),
                const SizedBox(height: 20),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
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
                          labelStyle: const TextStyle(fontWeight: FontWeight.w700),
                          onTap: (_) => setState(() {}),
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
          setState(() {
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
          setState(() {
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
          setState(() {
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
          setState(() {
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
        iconColor: const Color(0xFF0F766E),
        iconBgColor: const Color(0xFFCCFBF1),
        onTap: () {
          setState(() {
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
                      setState(() {
                        _slotsStatus = f.$1;
                        _slotsPage = 1;
                      });
                      _fetch();
                    },
                    selectedColor: AppColors.primaryLight,
                    labelStyle: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: selected ? AppColors.textDark : AppColors.textMuted,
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
                    setState(() {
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
              setState(() => _slotsPage = p);
              _fetch();
            },
            onLimitChanged: (l) {
              setState(() {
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
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        slot.address,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.textMuted),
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
              Text(slot.ownerName,
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              Text(
                slot.ownerPhone.isEmpty ? '-' : slot.ownerPhone,
                style:
                    const TextStyle(fontSize: 12, color: AppColors.textMuted),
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
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              Text(
                slot.vehicleTypes.isEmpty
                    ? 'Any vehicle'
                    : slot.vehicleTypes.join(', '),
                style:
                    const TextStyle(fontSize: 12, color: AppColors.textMuted),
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
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              Text(
                '${slot.activeBookingCount} active • ${slot.pendingRequestsCount} pending',
                style:
                    const TextStyle(fontSize: 12, color: AppColors.textMuted),
              ),
            ],
          ),
        ),
        DataCell(Text(
          '₹${slot.revenue.toStringAsFixed(0)}',
          style: const TextStyle(fontWeight: FontWeight.w700),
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
                  Text('Host: ${slot.ownerName}',
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.textMuted)),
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
                  setState(() {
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
                      setState(() {
                        _bookingsStatus = f.$1;
                        _bookingsPage = 1;
                      });
                      _fetch();
                    },
                    selectedColor: AppColors.primaryLight,
                    labelStyle: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: selected ? AppColors.textDark : AppColors.textMuted,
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
                    setState(() {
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
                    DataColumn(label: Text('INSPECT')),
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
              setState(() => _bookingsPage = p);
              _fetch();
            },
            onLimitChanged: (l) {
              setState(() {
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
          IconButton(
            tooltip: 'Booking details',
            icon: const Icon(Icons.visibility_outlined, size: 19),
            onPressed: () => _showBookingDetails(b),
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
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 15)),
                  ),
                  StatusBadge(status: b.status),
                ],
              ),
              const SizedBox(height: 6),
              Text('Driver: ${b.customerName} (${b.customerPhone})',
                  style: const TextStyle(fontSize: 13)),
              Text('Host: ${b.ownerName}',
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textMuted)),
              const SizedBox(height: 6),
              Text(
                '${_formatDateTime(b.bookingDate)} • ${b.vehicleType} • ₹${b.totalAmount.toStringAsFixed(0)}',
                style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textDark),
              ),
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
                _kv('Vehicle Types',
                    slot.vehicleTypes.isEmpty ? 'Any' : slot.vehicleTypes.join(', ')),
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
                      icon: const Icon(Icons.receipt_long_outlined, size: 18),
                      label: const Text('View space bookings'),
                      onPressed: () {
                        Navigator.pop(ctx);
                        setState(() {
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
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Close'),
                  ),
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
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: AppColors.textMuted,
                fontSize: 13,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? '-' : value,
              style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
