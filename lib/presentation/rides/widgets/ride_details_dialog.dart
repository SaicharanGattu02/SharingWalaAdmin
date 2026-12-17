import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../bloc/rides/rides_repo.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../models/admin_extra_models.dart';
import '../../../models/admin_models.dart';
import '../../../models/admin_page.dart';
import '../../../widgets/status_badge.dart';
import 'package:sharingwalaadmin/widgets/view_revision.dart';

/// What the admin chose in the dialog.
enum RideDetailsAction { cancelRide }

/// Full ride inspection: route, schedule, driver and vehicle, stops,
/// passengers/bookings, ratings and reports.
///
/// Opens instantly with the list row's summary and loads the full record
/// from `GET /admin/rides/:id`; a failed load can be retried in place.
class RideDetailsDialog extends StatefulWidget {
  final AdminRideItem ride;
  final RidesRepo repo;

  const RideDetailsDialog({super.key, required this.ride, required this.repo});

  static Future<RideDetailsAction?> show(BuildContext context, AdminRideItem ride, RidesRepo repo) {
    return showDialog<RideDetailsAction>(
      context: context,
      builder: (_) => RideDetailsDialog(ride: ride, repo: repo),
    );
  }

  @override
  State<RideDetailsDialog> createState() => _RideDetailsDialogState();
}

class _RideDetailsDialogState extends State<RideDetailsDialog> {
  final _viewRevision = ViewRevision();

  AdminRideDetails? _details;
  String? _error;
  bool _loading = true;
  int _loadSeq = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final seq = ++_loadSeq;
    _viewRevision.update(() {
      _loading = true;
      _error = null;
    });
    try {
      final d = await widget.repo.getRideDetails(widget.ride.id);
      if (!mounted || seq != _loadSeq) return;
      _viewRevision.update(() {
        _details = d;
        _loading = false;
      });
    } catch (e) {
      if (!mounted || seq != _loadSeq) return;
      _viewRevision.update(() {
        _error = ActionResult.fromError(e, 'Could not load ride details.').message;
        _loading = false;
      });
    }
  }

  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------

  String get _status => _details?.status.isNotEmpty == true ? _details!.status : widget.ride.status;

  bool get _canCancel => const {'PUBLISHED', 'FULL', 'IN_PROGRESS', 'DRAFT'}.contains(_status);

  static String _fmtDate(String? iso, {bool withTime = true}) {
    if (iso == null || iso.isEmpty) return '—';
    final dt = DateTime.tryParse(iso);
    if (dt == null) return iso;
    return DateFormat(withTime ? 'EEE, d MMM yyyy • h:mm a' : 'd MMM yyyy').format(dt.toLocal());
  }

  static String _fmtTime(String? iso) {
    if (iso == null || iso.isEmpty) return '—';
    final dt = DateTime.tryParse(iso);
    if (dt == null) return iso;
    return DateFormat('h:mm a').format(dt.toLocal());
  }

  static String _money(double v, [String currency = 'INR']) {
    final symbol = currency == 'INR' ? '₹' : '$currency ';
    return '$symbol${v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2)}';
  }

  static String _pretty(String raw) {
    if (raw.isEmpty) return '—';
    return raw
        .split('_')
        .map((w) => w.isEmpty ? w : '${w[0]}${w.substring(1).toLowerCase()}')
        .join(' ');
  }

  static String _duration(int minutes) {
    if (minutes <= 0) return '—';
    final h = minutes ~/ 60;
    final m = minutes % 60;
    if (h == 0) return '$m min';
    return m == 0 ? '$h hr' : '$h hr $m min';
  }

  Future<void> _open(String url) async {
    try {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (_) {
      _toast('Could not open link');
    }
  }

  void _copy(String text, String what) {
    Clipboard.setData(ClipboardData(text: text));
    _toast('$what copied');
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), duration: const Duration(seconds: 2)));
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
    final size = MediaQuery.of(context).size;
    final mobile = size.width < 720;
    final d = _details;

    final content = DefaultTabController(
      length: 3,
      child: Column(
        children: [
          _header(),
          const Divider(height: 1),
          TabBar(
            isScrollable: mobile,
            labelColor: AppColors.textDark,
            unselectedLabelColor: AppColors.textMuted,
            indicatorColor: AppColors.primaryDark,
            labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            tabs: [
              const Tab(text: 'Overview'),
              Tab(text: 'Passengers${d != null ? ' (${d.bookings.length})' : ''}'),
              Tab(text: 'Feedback${d != null ? ' (${d.ratings.length + d.reports.length})' : ''}'),
            ],
          ),
          const Divider(height: 1),
          if (_loading && d != null) const LinearProgressIndicator(minHeight: 2, color: AppColors.primaryDark),
          Expanded(
            child: TabBarView(
              children: [
                _overviewTab(),
                _guarded(_passengersTab),
                _guarded(_feedbackTab),
              ],
            ),
          ),
          const Divider(height: 1),
          _footer(),
        ],
      ),
    );

    if (mobile) {
      return Dialog.fullscreen(child: Material(color: Colors.white, child: SafeArea(child: content)));
    }
    return Dialog(
      insetPadding: const EdgeInsets.all(24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        width: 900,
        height: size.height * 0.88,
        child: content,
      ),
    );
  }

  Widget _header() {
    final r = widget.ride;
    final shortId = r.id.length > 8 ? r.id.substring(0, 8) : r.id;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 12, 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.alt_route_rounded, color: AppColors.textDark),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${r.startLocationName}  →  ${r.endLocationName}',
                  style: AppTextStyles.h3,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    StatusBadge(status: _status),
                    InkWell(
                      borderRadius: BorderRadius.circular(6),
                      onTap: () => _copy(r.id, 'Ride ID'),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('Ride #$shortId', style: AppTextStyles.caption),
                            const SizedBox(width: 4),
                            const Icon(Icons.copy_rounded, size: 12, color: AppColors.textMuted),
                          ],
                        ),
                      ),
                    ),
                    Text(_fmtDate(r.departureAt), style: AppTextStyles.caption),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Reload',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loading ? null : _load,
          ),
          IconButton(
            tooltip: 'Close',
            icon: const Icon(Icons.close_rounded),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  Widget _footer() {
    final d = _details;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          if (d != null && d.hasCoordinates)
            TextButton.icon(
              icon: const Icon(Icons.map_outlined, size: 18),
              label: const Text('View route on map'),
              onPressed: () => _open(
                'https://www.google.com/maps/dir/?api=1&origin=${d.startLat},${d.startLng}&destination=${d.endLat},${d.endLng}',
              ),
            ),
          const Spacer(),
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Close')),
          if (_canCancel) ...[
            const SizedBox(width: 8),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.error,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              icon: const Icon(Icons.cancel_rounded, size: 16),
              label: const Text('Force cancel ride'),
              onPressed: () => Navigator.of(context).pop(RideDetailsAction.cancelRide),
            ),
          ],
        ],
      ),
    );
  }

  /// Shows loading / error for tabs that need the full record.
  Widget _guarded(Widget Function(AdminRideDetails) builder) {
    final d = _details;
    if (d != null) return builder(d);
    if (_loading) return const Center(child: CircularProgressIndicator(color: AppColors.primaryDark));
    return _errorBox();
  }

  Widget _errorBox() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_rounded, size: 40, color: AppColors.textMuted),
            const SizedBox(height: 10),
            Text(_error ?? 'Could not load ride details.', textAlign: TextAlign.center, style: AppTextStyles.body),
            const SizedBox(height: 12),
            ElevatedButton.icon(onPressed: _load, icon: const Icon(Icons.refresh, size: 16), label: const Text('Try again')),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Overview tab
  // ---------------------------------------------------------------------------

  Widget _overviewTab() {
    final r = widget.ride;
    final d = _details;

    final booked = d?.bookedSeats ?? (r.totalSeats - r.availableSeats).clamp(0, r.totalSeats);
    final total = d?.totalSeats ?? r.totalSeats;
    final price = d?.costPerSeat ?? r.pricePerSeat;
    final pricingType = d?.pricingType ?? r.pricingType;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        if (d != null && _status == 'CANCELLED') ...[
          _notice(
            icon: Icons.block_rounded,
            color: AppColors.error,
            bg: AppColors.errorBg,
            title: 'Cancelled ${d.cancelledAt != null ? 'on ${_fmtDate(d.cancelledAt)}' : ''}',
            body: d.cancellationReason?.isNotEmpty == true ? d.cancellationReason! : 'No reason recorded.',
          ),
          const SizedBox(height: 16),
        ],
        if (d == null && !_loading && _error != null) ...[
          _notice(
            icon: Icons.info_outline_rounded,
            color: AppColors.warning,
            bg: AppColors.warningBg,
            title: 'Showing summary only',
            body: '$_error  Tap reload to try again.',
          ),
          const SizedBox(height: 16),
        ],

        // Key facts
        LayoutBuilder(builder: (context, c) {
          final cols = c.maxWidth > 640 ? 4 : 2;
          final w = (c.maxWidth - (cols - 1) * 12) / cols;
          final tiles = [
            _fact(Icons.schedule_rounded, 'Departure', _fmtDate(d?.departureAt ?? r.departureAt)),
            _fact(Icons.flag_outlined, 'Est. arrival', d == null ? '…' : _fmtTime(d.estimatedArrivalAt)),
            _fact(Icons.event_seat_outlined, 'Seats booked', '$booked of $total'),
            _fact(
              Icons.payments_outlined,
              'Price / seat',
              pricingType == 'FREE' ? 'Free ride' : (price > 0 ? _money(price, d?.currency ?? 'INR') : '—'),
            ),
            _fact(Icons.straighten_rounded, 'Distance', d == null ? '…' : (d.distanceKm > 0 ? '${d.distanceKm.toStringAsFixed(1)} km' : '—')),
            _fact(Icons.timelapse_rounded, 'Duration', d == null ? '…' : _duration(d.durationMinutes)),
            _fact(Icons.category_outlined, 'Ride type', _pretty(d?.rideType ?? r.rideType)),
            _fact(Icons.history_rounded, 'Posted', d == null ? '…' : _fmtDate(d.createdAt)),
          ];
          return Wrap(
            spacing: 12,
            runSpacing: 12,
            children: tiles.map((t) => SizedBox(width: w, child: t)).toList(),
          );
        }),
        if ((d?.womenOnly ?? r.womenOnly) || (d?.autoAccept ?? false)) ...[
          const SizedBox(height: 12),
          Wrap(spacing: 8, children: [
            if (d?.womenOnly ?? r.womenOnly) _chip(Icons.female_rounded, 'Women only', AppColors.purple, AppColors.purpleBg),
            if (d?.autoAccept ?? false) _chip(Icons.bolt_rounded, 'Auto-accept bookings', AppColors.info, AppColors.infoBg),
          ]),
        ],
        const SizedBox(height: 20),

        // Driver + vehicle
        LayoutBuilder(builder: (context, c) {
          final wide = c.maxWidth > 640;
          final driver = _driverCard(d);
          final vehicle = _vehicleCard(d);
          if (!wide) return Column(children: [driver, const SizedBox(height: 12), vehicle]);
          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [Expanded(child: driver), const SizedBox(width: 12), Expanded(child: vehicle)],
            ),
          );
        }),
        const SizedBox(height: 20),

        // Route / stops
        _sectionTitle('Route & stops'),
        const SizedBox(height: 8),
        _stopsCard(d),

        if (d != null && d.hasPricing && pricingType != 'FREE') ...[
          const SizedBox(height: 20),
          _sectionTitle('Cost breakdown'),
          const SizedBox(height: 8),
          _box(
            child: Column(
              children: [
                _kv('Fuel cost (estimated)', _money(d.fuelCost, d.currency)),
                _kv('Tolls', _money(d.tollAmount, d.currency)),
                _kv('Platform fee', _money(d.platformFee, d.currency)),
                const Divider(height: 18),
                _kv('Total trip cost', _money(d.totalCost, d.currency), bold: true),
                _kv('Per seat', _money(d.costPerSeat, d.currency), bold: true),
              ],
            ),
          ),
        ],

        if (d?.notes?.trim().isNotEmpty == true) ...[
          const SizedBox(height: 20),
          _sectionTitle('Driver notes'),
          const SizedBox(height: 8),
          _box(child: Text(d!.notes!.trim(), style: AppTextStyles.body)),
        ],
      ],
    );
  }

  Widget _driverCard(AdminRideDetails? d) {
    final r = widget.ride;
    final name = d?.driverName ?? r.driverName ?? 'Driver';
    final phone = d?.driverPhone ?? r.driverPhone;
    return _box(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label('DRIVER'),
          const SizedBox(height: 10),
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: AppColors.primary.withValues(alpha: 0.3),
                backgroundImage: (d?.driverAvatar?.isNotEmpty == true) ? NetworkImage(d!.driverAvatar!) : null,
                child: (d?.driverAvatar?.isNotEmpty == true)
                    ? null
                    : Text(name.isNotEmpty ? name[0].toUpperCase() : 'D',
                        style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.textDark)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: AppTextStyles.bodyBold, maxLines: 1, overflow: TextOverflow.ellipsis),
                    if (phone != null && phone.isNotEmpty) Text(phone, style: AppTextStyles.caption),
                    if (d?.driverEmail?.isNotEmpty == true)
                      Text(d!.driverEmail!, style: AppTextStyles.caption, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
            ],
          ),
          if (d != null) ...[
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 6, children: [
              if (d.driverVerification.isNotEmpty) StatusBadge(status: d.driverVerification),
              _chip(Icons.star_rounded, d.driverRating > 0 ? d.driverRating.toStringAsFixed(1) : 'New', AppColors.warning, AppColors.warningBg),
              _chip(Icons.directions_car_filled_outlined, '${d.driverRidesOffered} rides offered', AppColors.textMuted, AppColors.lightDivider),
            ]),
          ],
          if (phone != null && phone.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(spacing: 8, children: [
              OutlinedButton.icon(
                icon: const Icon(Icons.phone_rounded, size: 14),
                label: const Text('Call'),
                onPressed: () => _open('tel:$phone'),
              ),
              OutlinedButton.icon(
                icon: const Icon(Icons.copy_rounded, size: 14),
                label: const Text('Copy number'),
                onPressed: () => _copy(phone, 'Phone number'),
              ),
            ]),
          ],
        ],
      ),
    );
  }

  Widget _vehicleCard(AdminRideDetails? d) {
    final r = widget.ride;
    final name = (d != null && d.vehicleName.isNotEmpty) ? d.vehicleName : (r.vehicleModel ?? '—');
    final plate = d?.vehiclePlate ?? r.vehiclePlate;
    final type = d?.vehicleType ?? r.vehicleType;
    return _box(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label('VEHICLE'),
          const SizedBox(height: 10),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(color: AppColors.lightDivider, borderRadius: BorderRadius.circular(10)),
                child: Icon(type == 'BIKE' ? Icons.two_wheeler_rounded : Icons.directions_car_rounded, color: AppColors.textDark),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name.isEmpty ? '—' : name, style: AppTextStyles.bodyBold, maxLines: 1, overflow: TextOverflow.ellipsis),
                    Text(
                      [
                        if (plate != null && plate.isNotEmpty) plate,
                        if (d?.vehicleColor?.isNotEmpty == true) d!.vehicleColor!,
                      ].join(' • ').ifEmpty('No plate on record'),
                      style: AppTextStyles.caption,
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (d != null && d.hasVehicle) ...[
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 6, children: [
              if (type != null) StatusBadge(status: type),
              if (d.vehicleStatus.isNotEmpty) StatusBadge(status: d.vehicleStatus),
              if (d.vehicleSeats > 0)
                _chip(Icons.event_seat_outlined, '${d.vehicleSeats} seats', AppColors.textMuted, AppColors.lightDivider),
            ]),
          ],
        ],
      ),
    );
  }

  Widget _stopsCard(AdminRideDetails? d) {
    final r = widget.ride;
    // Use the recorded stops when there are any, otherwise start → end.
    final stops = d?.stops ?? const <Map<String, dynamic>>[];
    final items = stops.isNotEmpty
        ? stops
            .map((s) => (
                  name: s['name']?.toString() ?? '—',
                  type: s['stopType']?.toString() ?? '',
                  time: _fmtTime(s['estimatedArrivalAt']?.toString()),
                ))
            .toList()
        : [
            (name: d?.startLocationName ?? r.startLocationName, type: 'START', time: _fmtTime(d?.departureAt ?? r.departureAt)),
            (name: d?.endLocationName ?? r.endLocationName, type: 'END', time: d == null ? '' : _fmtTime(d.estimatedArrivalAt)),
          ];

    return _box(
      child: Column(
        children: List.generate(items.length, (i) {
          final s = items[i];
          final first = i == 0;
          final last = i == items.length - 1;
          final color = first ? AppColors.success : (last ? AppColors.error : AppColors.info);
          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 22,
                  child: Column(
                    children: [
                      Container(width: 2, height: 6, color: first ? Colors.transparent : AppColors.lightBorder),
                      Icon(first ? Icons.trip_origin : (last ? Icons.location_on : Icons.circle), size: last ? 18 : 14, color: color),
                      Expanded(child: Container(width: 2, color: last ? Colors.transparent : AppColors.lightBorder)),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(bottom: last ? 0 : 14, top: 2),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_pretty(s.type).toUpperCase(),
                            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.textMuted, letterSpacing: .4)),
                        Text(s.name, style: AppTextStyles.bodyBold),
                      ],
                    ),
                  ),
                ),
                if (s.time.isNotEmpty && s.time != '—')
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(s.time, style: AppTextStyles.caption),
                  ),
              ],
            ),
          );
        }),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Passengers tab
  // ---------------------------------------------------------------------------

  Widget _passengersTab(AdminRideDetails d) {
    final bookings = d.bookings;
    if (bookings.isEmpty) {
      return _emptyTab(Icons.people_outline_rounded, 'No bookings yet', 'Nobody has requested a seat on this ride.');
    }

    final counts = <String, int>{};
    for (final b in bookings) {
      final s = b['status']?.toString() ?? 'PENDING';
      counts[s] = (counts[s] ?? 0) + 1;
    }

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            _chip(Icons.event_seat_rounded, '${d.bookedSeats} of ${d.totalSeats} seats confirmed', AppColors.textDark, AppColors.primary.withValues(alpha: 0.2)),
            ...counts.entries.map((e) => _chip(Icons.circle, '${_pretty(e.key)}: ${e.value}', AppColors.textMuted, AppColors.lightDivider, iconSize: 8)),
          ],
        ),
        const SizedBox(height: 14),
        ...bookings.map((b) {
          final p = b['passenger'] is Map ? Map<String, dynamic>.from(b['passenger']) : <String, dynamic>{};
          final pickup = b['pickupStop'] is Map ? (b['pickupStop']['name']?.toString() ?? '') : '';
          final drop = b['dropoffStop'] is Map ? (b['dropoffStop']['name']?.toString() ?? '') : '';
          final name = p['displayName']?.toString() ?? 'Passenger';
          final phone = p['phone']?.toString() ?? '';
          final avatar = p['avatarUrl']?.toString() ?? '';
          final seats = b['seatsRequested'] is num ? (b['seatsRequested'] as num).toInt() : int.tryParse('${b['seatsRequested']}') ?? 1;
          final contribution = double.tryParse('${b['totalCostContribution'] ?? 0}') ?? 0;
          final note = b['passengerNotes']?.toString() ?? '';

          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.lightBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: AppColors.lightDivider,
                      backgroundImage: avatar.isNotEmpty ? NetworkImage(avatar) : null,
                      child: avatar.isNotEmpty
                          ? null
                          : Text(name.isNotEmpty ? name[0].toUpperCase() : 'P',
                              style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.textDark)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(name, style: AppTextStyles.bodyBold),
                          Text(
                            [
                              '$seats seat${seats == 1 ? '' : 's'}',
                              if (contribution > 0) _money(contribution, d.currency),
                              'Requested ${_fmtDate(b['requestedAt']?.toString())}',
                            ].join(' • '),
                            style: AppTextStyles.caption,
                          ),
                        ],
                      ),
                    ),
                    StatusBadge(status: b['status']?.toString() ?? 'PENDING'),
                    if (phone.isNotEmpty) ...[
                      const SizedBox(width: 4),
                      IconButton(
                        tooltip: 'Call $phone',
                        icon: const Icon(Icons.phone_rounded, size: 18),
                        onPressed: () => _open('tel:$phone'),
                      ),
                    ],
                  ],
                ),
                if (pickup.isNotEmpty || drop.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Icon(Icons.trip_origin, size: 13, color: AppColors.success),
                      const SizedBox(width: 6),
                      Flexible(child: Text(pickup.isEmpty ? '—' : pickup, style: AppTextStyles.caption, overflow: TextOverflow.ellipsis)),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 6),
                        child: Icon(Icons.arrow_forward_rounded, size: 13, color: AppColors.textMuted),
                      ),
                      const Icon(Icons.location_on, size: 13, color: AppColors.error),
                      const SizedBox(width: 6),
                      Flexible(child: Text(drop.isEmpty ? '—' : drop, style: AppTextStyles.caption, overflow: TextOverflow.ellipsis)),
                    ],
                  ),
                ],
                if (note.trim().isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text('“${note.trim()}”', style: AppTextStyles.caption.copyWith(fontStyle: FontStyle.italic)),
                ],
              ],
            ),
          );
        }),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Feedback tab (ratings + reports)
  // ---------------------------------------------------------------------------

  Widget _feedbackTab(AdminRideDetails d) {
    if (d.ratings.isEmpty && d.reports.isEmpty) {
      return _emptyTab(Icons.reviews_outlined, 'No feedback yet', 'There are no ratings or safety reports for this ride.');
    }
    String who(dynamic u) => u is Map ? (u['displayName']?.toString() ?? 'User') : 'User';

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        if (d.reports.isNotEmpty) ...[
          _sectionTitle('Safety reports (${d.reports.length})'),
          const SizedBox(height: 8),
          ...d.reports.map((r) => Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.errorBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.error.withValues(alpha: 0.25)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.report_gmailerrorred_rounded, size: 18, color: AppColors.error),
                        const SizedBox(width: 8),
                        Expanded(child: Text(_pretty(r['reason']?.toString() ?? ''), style: AppTextStyles.bodyBold)),
                        StatusBadge(status: r['status']?.toString() ?? 'OPEN'),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text('${who(r['reporter'])} reported ${who(r['reportedUser'])} • ${_fmtDate(r['createdAt']?.toString())}',
                        style: AppTextStyles.caption),
                    if ((r['description']?.toString() ?? '').isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(r['description'].toString(), style: AppTextStyles.body),
                    ],
                    if ((r['adminNotes']?.toString() ?? '').isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text('Admin notes: ${r['adminNotes']}', style: AppTextStyles.caption),
                    ],
                  ],
                ),
              )),
          const SizedBox(height: 12),
        ],
        if (d.ratings.isNotEmpty) ...[
          _sectionTitle('Ratings (${d.ratings.length})'),
          const SizedBox(height: 8),
          ...d.ratings.map((r) {
            final stars = r['rating'] is num ? (r['rating'] as num).toInt() : int.tryParse('${r['rating']}') ?? 0;
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.lightBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      ...List.generate(
                        5,
                        (i) => Icon(i < stars ? Icons.star_rounded : Icons.star_border_rounded, size: 16, color: AppColors.warning),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text('${who(r['fromUser'])} → ${who(r['toUser'])}',
                            style: AppTextStyles.bodyBold, overflow: TextOverflow.ellipsis),
                      ),
                      Text(_fmtDate(r['createdAt']?.toString(), withTime: false), style: AppTextStyles.caption),
                    ],
                  ),
                  if ((r['comment']?.toString() ?? '').isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(r['comment'].toString(), style: AppTextStyles.body),
                  ],
                ],
              ),
            );
          }),
        ],
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Small building blocks
  // ---------------------------------------------------------------------------

  Widget _box({required Widget child}) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.lightBorder),
        ),
        child: child,
      );

  Widget _fact(IconData icon, String label, String value) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.lightBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.lightBorder),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: AppColors.textMuted),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                  const SizedBox(height: 2),
                  Text(value,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: AppColors.textDark),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _chip(IconData icon, String text, Color fg, Color bg, {double iconSize = 14}) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: iconSize, color: fg),
            const SizedBox(width: 5),
            Text(text, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: fg)),
          ],
        ),
      );

  Widget _notice({required IconData icon, required Color color, required Color bg, required String title, required String body}) =>
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title.trim(), style: AppTextStyles.bodyBold.copyWith(color: color)),
                  const SizedBox(height: 2),
                  Text(body, style: AppTextStyles.body),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _kv(String k, String v, {bool bold = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          children: [
            Expanded(child: Text(k, style: bold ? AppTextStyles.bodyBold : AppTextStyles.body)),
            Text(v, style: bold ? AppTextStyles.bodyBold : AppTextStyles.body),
          ],
        ),
      );

  Widget _label(String text) => Text(
        text,
        style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.textMuted, letterSpacing: .6),
      );

  Widget _sectionTitle(String text) => Text(text, style: AppTextStyles.bodyBold.copyWith(fontSize: 15));

  Widget _emptyTab(IconData icon, String title, String body) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 42, color: AppColors.textMuted),
              const SizedBox(height: 10),
              Text(title, style: AppTextStyles.bodyBold),
              const SizedBox(height: 4),
              Text(body, style: AppTextStyles.caption, textAlign: TextAlign.center),
            ],
          ),
        ),
      );

  @override
  void dispose() {
    _viewRevision.dispose();
    super.dispose();
  }
}

extension on String {
  String ifEmpty(String fallback) => isEmpty ? fallback : this;
}
