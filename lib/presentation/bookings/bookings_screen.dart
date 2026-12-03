import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../bloc/bookings/bookings_cubit.dart';
import '../../bloc/bookings/bookings_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../models/admin_extra_models.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/responsive_layout.dart';
import '../../widgets/status_badge.dart';

/// Every seat booking on the platform: find a passenger's booking, see the
/// ride it belongs to, and correct its status (e.g. mark a no-show).
class BookingsScreen extends StatefulWidget {
  const BookingsScreen({super.key});

  @override
  State<BookingsScreen> createState() => _BookingsScreenState();
}

class _BookingsScreenState extends State<BookingsScreen> {
  final _searchController = TextEditingController();
  final ValueNotifier<String> _status = ValueNotifier('ALL');

  static const _filters = <String, String>{
    'ALL': 'All',
    'PENDING': 'Pending',
    'ACCEPTED': 'Accepted',
    'COMPLETED': 'Completed',
    'CANCELLED': 'Cancelled',
    'REJECTED': 'Rejected',
    'NO_SHOW': 'No-show',
  };

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _status.dispose();
    super.dispose();
  }

  void _fetch() {
    context.read<BookingsCubit>().fetchBookings(
          status: _status.value == 'ALL' ? null : _status.value,
          search: _searchController.text.trim(),
        );
  }

  static String _fmtDate(String? iso) {
    if (iso == null || iso.isEmpty) return '—';
    final dt = DateTime.tryParse(iso)?.toLocal();
    if (dt == null) return iso;
    return DateFormat('d MMM yyyy, h:mm a').format(dt);
  }

  static String _label(String status) => status
      .split('_')
      .map((w) => w.isEmpty ? w : '${w[0]}${w.substring(1).toLowerCase()}')
      .join(' ');

  Future<void> _call(String phone) async {
    if (phone.isEmpty) return;
    final uri = Uri.parse('tel:$phone');
    try {
      await launchUrl(uri);
    } catch (_) {}
  }

  void _toast(ActionResult result) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(result.message),
        backgroundColor: result.ok ? AppColors.success : AppColors.error,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Details + change status
  // ---------------------------------------------------------------------------

  Future<void> _openDetails(AdminBookingItem b) async {
    final changed = await showDialog<ActionResult>(
      context: context,
      builder: (_) => BlocProvider.value(
        value: context.read<BookingsCubit>(),
        child: _BookingDetailsDialog(booking: b, onCall: _call),
      ),
    );
    if (changed != null && mounted) _toast(changed);
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveLayout.isMobile(context);

    return Scaffold(
      backgroundColor: AppColors.lightBg,
      body: Padding(
        padding: EdgeInsets.all(isMobile ? 12 : 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        SizedBox(
                          width: isMobile ? double.infinity : 320,
                          child: ValueListenableBuilder<TextEditingValue>(
                            valueListenable: _searchController,
                            builder: (context, value, _) => TextField(
                              controller: _searchController,
                              textInputAction: TextInputAction.search,
                              onSubmitted: (_) => _fetch(),
                              decoration: InputDecoration(
                                hintText: 'Search passenger name or phone…',
                                prefixIcon: const Icon(Icons.search),
                                suffixIcon: value.text.isEmpty
                                    ? null
                                    : IconButton(
                                        tooltip: 'Clear',
                                        icon: const Icon(Icons.clear, size: 18),
                                        onPressed: () {
                                          _searchController.clear();
                                          _fetch();
                                        },
                                      ),
                              ),
                            ),
                          ),
                        ),
                        ElevatedButton.icon(
                          onPressed: _fetch,
                          icon: const Icon(Icons.refresh, size: 16),
                          label: const Text('Refresh'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ValueListenableBuilder<String>(
                      valueListenable: _status,
                      builder: (context, selected, _) => SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: _filters.entries.map((e) {
                            final isSel = selected == e.key;
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: Text(e.value),
                                selected: isSel,
                                selectedColor: AppColors.primarySoft,
                                labelStyle: TextStyle(
                                  fontWeight: isSel ? FontWeight.w700 : FontWeight.w500,
                                  color: AppColors.textDark,
                                ),
                                onSelected: (_) {
                                  _status.value = e.key;
                                  _fetch();
                                },
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: BlocBuilder<BookingsCubit, BookingsState>(
                builder: (context, state) {
                  if (state is BookingsLoading || state is BookingsInitial) {
                    return const Center(child: CircularProgressIndicator(color: AppColors.primary));
                  }
                  if (state is BookingsError) {
                    return EmptyState(
                      title: 'Could not load bookings',
                      message: state.message,
                      icon: Icons.cloud_off_outlined,
                      onRetry: _fetch,
                    );
                  }
                  final loaded = state as BookingsLoaded;
                  if (loaded.bookings.isEmpty) {
                    return EmptyState(
                      title: 'No bookings found',
                      message: _searchController.text.trim().isNotEmpty || _status.value != 'ALL'
                          ? 'Try a different search or status.'
                          : 'Seat bookings will appear here as passengers book rides.',
                      icon: Icons.confirmation_number_outlined,
                    );
                  }
                  return RefreshIndicator(
                    color: AppColors.primary,
                    onRefresh: () => context.read<BookingsCubit>().refresh(),
                    child: isMobile ? _buildMobileList(loaded) : _buildTable(loaded),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _footer(BookingsLoaded state) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Center(
        child: Column(
          children: [
            Text(
              'Showing ${state.bookings.length} of ${state.total} bookings',
              style: AppTextStyles.caption,
            ),
            if (state.hasMore) ...[
              const SizedBox(height: 8),
              state.loadingMore
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
                    )
                  : OutlinedButton.icon(
                      onPressed: () => context.read<BookingsCubit>().loadMore(),
                      icon: const Icon(Icons.expand_more),
                      label: const Text('Load more'),
                    ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildMobileList(BookingsLoaded state) {
    final items = state.bookings;
    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: items.length + 1,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        if (i == items.length) return _footer(state);
        final b = items[i];
        return Card(
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => _openDetails(b),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(b.passengerName, style: AppTextStyles.bodyBold)),
                      StatusBadge(status: b.status),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _RouteLine(from: b.from, to: b.to),
                  const SizedBox(height: 8),
                  Text(
                    '${b.seatsRequested} seat${b.seatsRequested == 1 ? '' : 's'} • Departs ${_fmtDate(b.departureAt)}',
                    style: AppTextStyles.caption,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTable(BookingsLoaded state) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        Card(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                showCheckboxColumn: false,
                headingRowColor: WidgetStateProperty.all(AppColors.lightBg),
                columns: const [
                  DataColumn(label: Text('Passenger')),
                  DataColumn(label: Text('Route')),
                  DataColumn(label: Text('Driver')),
                  DataColumn(label: Text('Departure')),
                  DataColumn(label: Text('Seats')),
                  DataColumn(label: Text('Status')),
                  DataColumn(label: Text('')),
                ],
                rows: state.bookings.map((b) {
                  return DataRow(
                    onSelectChanged: (_) => _openDetails(b),
                    cells: [
                      DataCell(Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(b.passengerName, style: AppTextStyles.bodyBold),
                          if (b.passengerPhone.isNotEmpty)
                            Text(b.passengerPhone, style: AppTextStyles.caption),
                        ],
                      )),
                      DataCell(_RouteLine(from: b.from, to: b.to)),
                      DataCell(Text(b.driverName)),
                      DataCell(Text(_fmtDate(b.departureAt))),
                      DataCell(Text('${b.seatsRequested}')),
                      DataCell(StatusBadge(status: b.status)),
                      DataCell(TextButton(
                        onPressed: () => _openDetails(b),
                        child: const Text('Manage'),
                      )),
                    ],
                  );
                }).toList(),
              ),
            ),
          ),
        ),
        _footer(state),
      ],
    );
  }
}

class _RouteLine extends StatelessWidget {
  final String from;
  final String to;

  const _RouteLine({required this.from, required this.to});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.trip_origin, size: 13, color: AppColors.success),
        const SizedBox(width: 4),
        Flexible(child: Text(from, overflow: TextOverflow.ellipsis)),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 6),
          child: Icon(Icons.arrow_forward, size: 13, color: AppColors.unselect),
        ),
        const Icon(Icons.location_on, size: 13, color: AppColors.error),
        const SizedBox(width: 4),
        Flexible(child: Text(to, overflow: TextOverflow.ellipsis)),
      ],
    );
  }
}

class _BookingDetailsDialog extends StatefulWidget {
  final AdminBookingItem booking;
  final Future<void> Function(String phone) onCall;

  const _BookingDetailsDialog({required this.booking, required this.onCall});

  @override
  State<_BookingDetailsDialog> createState() => _BookingDetailsDialogState();
}

class _BookingDetailsDialogState extends State<_BookingDetailsDialog> {
  final ValueNotifier<String?> _newStatus = ValueNotifier(null);
  final ValueNotifier<bool> _saving = ValueNotifier(false);
  final ValueNotifier<String?> _error = ValueNotifier(null);
  final _notesController = TextEditingController();

  @override
  void dispose() {
    _newStatus.dispose();
    _saving.dispose();
    _error.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final status = _newStatus.value;
    if (status == null) return;
    _saving.value = true;
    _error.value = null;
    final result = await context.read<BookingsCubit>().updateStatus(
          widget.booking.id,
          status,
          adminNotes: _notesController.text,
        );
    if (!mounted) return;
    _saving.value = false;
    if (result.ok) {
      Navigator.of(context).pop(result);
    } else {
      _error.value = result.message;
    }
  }

  Widget _row(IconData icon, String label, String value, {VoidCallback? onTap}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppColors.textMuted),
          const SizedBox(width: 10),
          SizedBox(width: 92, child: Text(label, style: AppTextStyles.caption)),
          Expanded(child: Text(value, style: AppTextStyles.bodyBold)),
          if (onTap != null)
            IconButton(
              tooltip: 'Call',
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.call, size: 18, color: AppColors.success),
              onPressed: onTap,
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.booking;
    final options = AdminBookingItem.adminStatuses.where((s) => s != b.status).toList();

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text('Booking details', style: AppTextStyles.h3)),
                  StatusBadge(status: b.status),
                  IconButton(
                    tooltip: 'Close',
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.lightBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.lightBorder),
                ),
                child: Column(
                  children: [
                    _row(Icons.person_outline, 'Passenger', b.passengerName,
                        onTap: b.passengerPhone.isEmpty ? null : () => widget.onCall(b.passengerPhone)),
                    _row(Icons.directions_car_outlined, 'Driver', b.driverName,
                        onTap: b.driverPhone.isEmpty ? null : () => widget.onCall(b.driverPhone)),
                    _row(Icons.route_outlined, 'Route', '${b.from} → ${b.to}'),
                    if (b.pickupName != null) _row(Icons.trip_origin, 'Pickup', b.pickupName!),
                    if (b.dropoffName != null) _row(Icons.location_on_outlined, 'Drop-off', b.dropoffName!),
                    _row(Icons.schedule, 'Departure', _BookingsScreenState._fmtDate(b.departureAt)),
                    _row(Icons.event_seat_outlined, 'Seats', '${b.seatsRequested}'),
                    _row(Icons.history, 'Booked on', _BookingsScreenState._fmtDate(b.requestedAt)),
                    if (b.notes != null && b.notes!.trim().isNotEmpty)
                      _row(Icons.notes, 'Notes', b.notes!),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Text('Change status', style: AppTextStyles.bodyBold),
              const SizedBox(height: 4),
              Text(
                'Use this to fix a booking, for example mark a passenger who didn\'t turn up as a no-show.',
                style: AppTextStyles.caption,
              ),
              const SizedBox(height: 10),
              ValueListenableBuilder<String?>(
                valueListenable: _newStatus,
                builder: (context, selected, _) => Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: options.map((s) {
                    final isSel = selected == s;
                    return ChoiceChip(
                      label: Text(_BookingsScreenState._label(s)),
                      selected: isSel,
                      selectedColor: AppColors.primarySoft,
                      labelStyle: TextStyle(
                        fontWeight: isSel ? FontWeight.w700 : FontWeight.w500,
                        color: AppColors.textDark,
                      ),
                      onSelected: (_) => _newStatus.value = s,
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _notesController,
                maxLength: 500,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Note (optional)',
                  hintText: 'Why are you changing this booking?',
                ),
              ),
              ValueListenableBuilder<String?>(
                valueListenable: _error,
                builder: (context, error, _) => error == null
                    ? const SizedBox.shrink()
                    : Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: [
                            const Icon(Icons.error_outline, color: AppColors.error, size: 18),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(error, style: const TextStyle(color: AppColors.error)),
                            ),
                          ],
                        ),
                      ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Close'),
                  ),
                  const SizedBox(width: 8),
                  AnimatedBuilder(
                    animation: Listenable.merge([_newStatus, _saving]),
                    builder: (context, _) {
                      final saving = _saving.value;
                      return ElevatedButton(
                        onPressed: _newStatus.value == null || saving ? null : _save,
                        child: saving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.textDark),
                              )
                            : Text(_newStatus.value == null
                                ? 'Pick a status'
                                : 'Mark as ${_BookingsScreenState._label(_newStatus.value!)}'),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
