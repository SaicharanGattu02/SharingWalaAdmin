import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../../bloc/rides/rides_cubit.dart';
import '../../bloc/rides/rides_repo.dart';
import '../../bloc/rides/rides_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../models/admin_models.dart';
import '../../widgets/confirmation_dialog.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/pagination_bar.dart';
import '../../widgets/responsive_layout.dart';
import '../../widgets/status_badge.dart';
import 'widgets/ride_details_dialog.dart';
import 'package:sharingwalaadmin/widgets/view_revision.dart';

class RidesScreen extends StatefulWidget {
  final String? initialStatus;
  const RidesScreen({super.key, this.initialStatus});

  @override
  State<RidesScreen> createState() => _RidesScreenState();
}

class _RidesScreenState extends State<RidesScreen> {
  final _viewRevision = ViewRevision();

  static const _statusFilters = <(String, String)>[
    ('ALL', 'All'),
    ('PUBLISHED', 'Open'),
    ('FULL', 'Full'),
    ('IN_PROGRESS', 'In progress'),
    ('COMPLETED', 'Completed'),
    ('CANCELLED', 'Cancelled'),
    ('EXPIRED', 'Expired'),
  ];

  final _searchController = TextEditingController();
  Timer? _debounce;
  String _selectedStatus = 'ALL';

  /// Rides currently being cancelled, so their buttons can't be hit twice.
  final Set<String> _cancelling = {};

  @override
  void initState() {
    super.initState();
    // Restore the filters the cubit remembers (e.g. coming back to this tab).
    final cubit = context.read<RidesCubit>();
    final preset = _statusFilters.any((entry) => entry.$1 == widget.initialStatus) ? widget.initialStatus : null;
    _selectedStatus = preset ?? cubit.status ?? 'ALL';
    _searchController.text = preset == null ? cubit.search ?? '' : '';
    _fetch();
  }

  @override
  void dispose() {
    _viewRevision.dispose();
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  bool get _hasFilters => _selectedStatus != 'ALL' || _searchController.text.trim().isNotEmpty;

  void _fetch() {
    _debounce?.cancel();
    context.read<RidesCubit>().fetchRides(
          status: _selectedStatus == 'ALL' ? null : _selectedStatus,
          search: _searchController.text.trim(),
        );
  }

  void _onSearchChanged(String _) {
    _viewRevision.refresh(); // show / hide the clear button
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), _fetch);
  }

  void _clearFilters() {
    _searchController.clear();
    _viewRevision.update(() => _selectedStatus = 'ALL');
    _fetch();
  }

  static String _fmtDeparture(String iso) {
    final dt = DateTime.tryParse(iso);
    if (dt == null) return iso.isEmpty ? '—' : iso;
    return DateFormat('d MMM yyyy, h:mm a').format(dt.toLocal());
  }

  static String _fmtPrice(AdminRideItem r) {
    if (r.pricingType == 'FREE') return 'Free';
    if (r.pricePerSeat <= 0) return '—';
    final v = r.pricePerSeat;
    return '₹${v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2)}';
  }

  Future<void> _openDetails(AdminRideItem ride) async {
    final action = await RideDetailsDialog.show(context, ride, context.read<RidesRepo>());
    if (action == RideDetailsAction.cancelRide && mounted) {
      await _cancelRide(ride);
    }
  }

  Future<void> _cancelRide(AdminRideItem ride) async {
    if (_cancelling.contains(ride.id)) return;
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => ConfirmationDialog(
        title: 'Cancel this ride?',
        message:
            'The ride from ${ride.startLocationName} to ${ride.endLocationName} will be cancelled. The driver and every booked passenger are notified right away. This cannot be undone.',
        confirmText: 'Cancel Ride',
        confirmColor: AppColors.error,
        requireReason: true,
        reasonHint: 'Reason for cancellation (e.g. road closed, safety concern)...',
      ),
    );

    if (result == null || !mounted) return;
    final cubit = context.read<RidesCubit>();
    final messenger = ScaffoldMessenger.of(context);
    _viewRevision.update(() => _cancelling.add(ride.id));
    final ok = await cubit.cancelRide(
      ride.id,
      (result['reason'] as String?)?.trim().isNotEmpty == true ? (result['reason'] as String).trim() : 'Admin force cancellation',
    );
    if (!mounted) return;
    _viewRevision.update(() => _cancelling.remove(ride.id));
    messenger.showSnackBar(
      SnackBar(
        content: Text(ok ? 'Ride cancelled. The driver and passengers have been notified.' : 'Could not cancel the ride. Please try again.'),
        backgroundColor: ok ? AppColors.success : AppColors.error,
      ),
    );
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
            _toolbar(isMobile),
            const SizedBox(height: 16),
            Expanded(
              child: BlocBuilder<RidesCubit, RidesState>(
                builder: (context, state) {
                  if (state is RidesLoading || state is RidesInitial) {
                    return const Center(child: CircularProgressIndicator(color: AppColors.primaryDark));
                  }

                  if (state is RidesError) {
                    return EmptyState(
                      title: 'Couldn\'t load rides',
                      message: state.message,
                      icon: Icons.cloud_off_rounded,
                      onRetry: () => context.read<RidesCubit>().refresh(),
                    );
                  }

                  if (state is! RidesLoaded) return const SizedBox.shrink();
                  return _loadedBody(state, isMobile);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _toolbar(bool isMobile) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Rides', style: AppTextStyles.h3),
                      BlocBuilder<RidesCubit, RidesState>(
                        buildWhen: (a, b) => b is RidesLoaded || a.runtimeType != b.runtimeType,
                        builder: (context, state) => Text(
                          state is RidesLoaded
                              ? '${state.total} ride${state.total == 1 ? '' : 's'}${_hasFilters ? ' match your filters' : ' on the platform'} • tap a ride to see full details'
                              : 'All carpool and bike-pool rides posted on the platform',
                          style: AppTextStyles.caption,
                        ),
                      ),
                    ],
                  ),
                ),
                if (!isMobile) ...[
                  SizedBox(width: 300, child: _searchField()),
                  const SizedBox(width: 12),
                ],
                BlocBuilder<RidesCubit, RidesState>(
                  builder: (context, state) {
                    final busy = state is RidesLoading || (state is RidesLoaded && state.refreshing);
                    return IconButton.filledTonal(
                      tooltip: 'Refresh',
                      onPressed: busy ? null : () => context.read<RidesCubit>().refresh(),
                      icon: busy
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.refresh_rounded),
                    );
                  },
                ),
              ],
            ),
            if (isMobile) ...[
              const SizedBox(height: 12),
              _searchField(),
            ],
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  ..._statusFilters.map((f) {
                    final selected = _selectedStatus == f.$1;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(f.$2),
                        selected: selected,
                        showCheckmark: false,
                        selectedColor: AppColors.primarySoft,
                        backgroundColor: Colors.white,
                        side: BorderSide(color: selected ? AppColors.primaryDark : AppColors.lightBorder),
                        labelStyle: TextStyle(
                          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                          color: AppColors.textDark,
                          fontSize: 13,
                        ),
                        onSelected: (_) {
                          if (selected) return;
                          _viewRevision.update(() => _selectedStatus = f.$1);
                          _fetch();
                        },
                      ),
                    );
                  }),
                  if (_hasFilters)
                    TextButton.icon(
                      onPressed: _clearFilters,
                      icon: const Icon(Icons.filter_alt_off_outlined, size: 16),
                      label: const Text('Clear filters'),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _searchField() {
    return TextField(
      controller: _searchController,
      onChanged: _onSearchChanged,
      onSubmitted: (_) => _fetch(),
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        isDense: true,
        hintText: 'Search pickup, drop or driver name',
        prefixIcon: const Icon(Icons.search, size: 20),
        suffixIcon: _searchController.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Clear search',
                icon: const Icon(Icons.close, size: 16),
                onPressed: () {
                  _searchController.clear();
                  _viewRevision.refresh();
                  _fetch();
                },
              ),
      ),
    );
  }

  Widget _loadedBody(RidesLoaded state, bool isMobile) {
    final cubit = context.read<RidesCubit>();
    final rides = state.rides;

    final banner = state.refreshError == null
        ? null
        : Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.errorBg,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                const Icon(Icons.error_outline, color: AppColors.error, size: 18),
                const SizedBox(width: 8),
                Expanded(child: Text(state.refreshError!, style: const TextStyle(color: AppColors.error, fontSize: 13))),
                TextButton(onPressed: cubit.refresh, child: const Text('Retry')),
              ],
            ),
          );

    if (rides.isEmpty) {
      return Column(
        children: [
          ?banner,
          if (state.refreshing) const LinearProgressIndicator(minHeight: 2, color: AppColors.primaryDark),
          Expanded(
            child: _hasFilters
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const EmptyState(
                          title: 'No matching rides',
                          message: 'No rides match this search or status. Try a different filter.',
                          icon: Icons.search_off_rounded,
                        ),
                        OutlinedButton.icon(
                          onPressed: _clearFilters,
                          icon: const Icon(Icons.filter_alt_off_outlined, size: 16),
                          label: const Text('Clear filters'),
                        ),
                      ],
                    ),
                  )
                : const EmptyState(
                    title: 'No rides yet',
                    message: 'Rides appear here as soon as drivers publish them.',
                    icon: Icons.alt_route_outlined,
                  ),
          ),
        ],
      );
    }

    final list = isMobile ? _mobileList(rides) : _table(rides);

    return Column(
      children: [
        ?banner,
        Expanded(
          child: Card(
            clipBehavior: Clip.antiAlias,
            margin: EdgeInsets.zero,
            child: Column(
              children: [
                SizedBox(
                  height: 2,
                  child: state.refreshing ? const LinearProgressIndicator(minHeight: 2, color: AppColors.primaryDark) : null,
                ),
                Expanded(
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 150),
                    opacity: state.refreshing ? 0.5 : 1,
                    child: IgnorePointer(ignoring: state.refreshing, child: list),
                  ),
                ),
                const Divider(height: 1),
                PaginationBar(
                  page: state.page,
                  totalPages: state.totalPages,
                  total: state.total,
                  limit: state.limit,
                  busy: state.refreshing,
                  itemLabel: 'rides',
                  onPageChanged: cubit.goToPage,
                  onLimitChanged: cubit.setPageSize,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _table(List<AdminRideItem> rides) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: ConstrainedBox(
            constraints: BoxConstraints(minWidth: constraints.maxWidth),
            child: DataTable(
              showCheckboxColumn: false,
              headingRowColor: WidgetStateProperty.all(const Color(0xFFF8FAFC)),
              headingTextStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: AppColors.textMuted),
              dataRowMinHeight: 56,
              dataRowMaxHeight: 64,
              columns: const [
                DataColumn(label: Text('ROUTE')),
                DataColumn(label: Text('DRIVER')),
                DataColumn(label: Text('DEPARTURE')),
                DataColumn(label: Text('SEATS')),
                DataColumn(label: Text('PRICE / SEAT')),
                DataColumn(label: Text('BOOKINGS'), numeric: true),
                DataColumn(label: Text('STATUS')),
                DataColumn(label: Text('')),
              ],
              rows: rides.map((r) {
                final busy = _cancelling.contains(r.id);
                return DataRow(
                  // Tapping anywhere on the row opens the details.
                  onSelectChanged: (_) => _openDetails(r),
                  cells: [
                    DataCell(
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 320),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _routeLine(Icons.trip_origin, AppColors.success, r.startLocationName),
                            const SizedBox(height: 4),
                            _routeLine(Icons.location_on, AppColors.error, r.endLocationName),
                          ],
                        ),
                      ),
                    ),
                    DataCell(
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(r.driverName ?? 'Driver', style: AppTextStyles.bodyBold),
                          if (r.vehicleModel != null || r.vehiclePlate != null)
                            Text(
                              [r.vehicleModel, r.vehiclePlate].whereType<String>().where((s) => s.isNotEmpty).join(' • '),
                              style: AppTextStyles.caption,
                            ),
                        ],
                      ),
                    ),
                    DataCell(Text(_fmtDeparture(r.departureAt))),
                    DataCell(_seatMeter(r)),
                    DataCell(Text(_fmtPrice(r))),
                    DataCell(Text('${r.bookingsCount}')),
                    DataCell(StatusBadge(status: r.status)),
                    DataCell(
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.visibility_outlined, color: AppColors.info, size: 20),
                            tooltip: 'View details',
                            onPressed: () => _openDetails(r),
                          ),
                          if (r.canCancel)
                            busy
                                ? const Padding(
                                    padding: EdgeInsets.all(12),
                                    child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                                  )
                                : IconButton(
                                    icon: const Icon(Icons.cancel_outlined, color: AppColors.error, size: 20),
                                    tooltip: 'Cancel ride',
                                    onPressed: () => _cancelRide(r),
                                  ),
                        ],
                      ),
                    ),
                  ],
                );
              }).toList(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _routeLine(IconData icon, Color color, String text) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 6),
          Flexible(
            child: Text(text.isEmpty ? '—' : text,
                style: AppTextStyles.bodyBold.copyWith(fontSize: 13), maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
        ],
      );

  Widget _seatMeter(AdminRideItem r) {
    final total = r.totalSeats <= 0 ? 0 : r.totalSeats;
    final booked = (r.totalSeats - r.availableSeats).clamp(0, total);
    final fraction = total == 0 ? 0.0 : booked / total;
    return SizedBox(
      width: 90,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$booked / $total booked', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: fraction,
              minHeight: 5,
              backgroundColor: AppColors.lightDivider,
              color: fraction >= 1 ? AppColors.warning : AppColors.success,
            ),
          ),
        ],
      ),
    );
  }

  Widget _mobileList(List<AdminRideItem> rides) {
    return ListView.separated(
      padding: const EdgeInsets.all(12),
      itemCount: rides.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, i) => _mobileRideCard(rides[i]),
    );
  }

  Widget _mobileRideCard(AdminRideItem ride) {
    final busy = _cancelling.contains(ride.id);
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _openDetails(ride),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.lightBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text(ride.driverName ?? 'Driver', style: AppTextStyles.bodyBold)),
                  StatusBadge(status: ride.status),
                ],
              ),
              const SizedBox(height: 10),
              _routeLine(Icons.trip_origin, AppColors.success, ride.startLocationName),
              const SizedBox(height: 4),
              _routeLine(Icons.location_on, AppColors.error, ride.endLocationName),
              const SizedBox(height: 10),
              Wrap(
                spacing: 14,
                runSpacing: 4,
                children: [
                  _meta(Icons.schedule_rounded, _fmtDeparture(ride.departureAt)),
                  _meta(Icons.event_seat_outlined, '${(ride.totalSeats - ride.availableSeats).clamp(0, ride.totalSeats)}/${ride.totalSeats} booked'),
                  _meta(Icons.payments_outlined, _fmtPrice(ride)),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Text('Tap for full details', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                  const Spacer(),
                  if (ride.canCancel)
                    busy
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : TextButton.icon(
                            style: TextButton.styleFrom(foregroundColor: AppColors.error),
                            icon: const Icon(Icons.cancel_outlined, size: 16),
                            label: const Text('Cancel ride'),
                            onPressed: () => _cancelRide(ride),
                          ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _meta(IconData icon, String text) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.textMuted),
          const SizedBox(width: 4),
          Text(text, style: AppTextStyles.caption),
        ],
      );
}
