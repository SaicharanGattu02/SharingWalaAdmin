// Models for admin features added on top of admin_models.dart:
// bookings, staff roles, dashboard charts & activity, full user details,
// and ActionResult (success + the server's own message).
import 'package:dio/dio.dart';

int _int(dynamic v, [int d = 0]) {
  if (v is num) return v.toInt();
  return int.tryParse(v?.toString() ?? '') ?? d;
}

double _double(dynamic v, [double d = 0]) {
  if (v is num) return v.toDouble();
  return double.tryParse(v?.toString() ?? '') ?? d;
}

Map<String, dynamic> _map(dynamic v) =>
    v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};

List<Map<String, dynamic>> _list(dynamic v) =>
    v is List ? v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList() : [];

// ==============================================================================
// ACTION RESULT — keeps the server's error text so the admin sees *why*
// something failed ("Current password incorrect", "Email already exists"…).
// ==============================================================================

class ActionResult {
  final bool ok;
  final String message;

  const ActionResult(this.ok, this.message);

  const ActionResult.success([this.message = 'Done']) : ok = true;

  factory ActionResult.fromError(Object error, [String fallback = 'Something went wrong. Please try again.']) {
    if (error is DioException) {
      final data = error.response?.data;
      if (data is Map) {
        final msg = data['message']?.toString();
        final errors = data['errors'];
        if (errors is List && errors.isNotEmpty) {
          final first = errors.first;
          final detail = first is Map ? (first['message'] ?? first['msg'])?.toString() : first.toString();
          if (detail != null && detail.isNotEmpty) return ActionResult(false, detail);
        }
        if (msg != null && msg.isNotEmpty) return ActionResult(false, msg);
      }
      if (error.type == DioExceptionType.connectionError ||
          error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.receiveTimeout) {
        return const ActionResult(false, 'Cannot reach the server. Check your internet connection.');
      }
    }
    return ActionResult(false, fallback);
  }

  static String messageFrom(dynamic responseData, String fallback) {
    if (responseData is Map) {
      final msg = responseData['message']?.toString();
      if (msg != null && msg.isNotEmpty) return msg;
    }
    return fallback;
  }
}

// ==============================================================================
// BOOKINGS
// ==============================================================================

class AdminBookingItem {
  final String id;
  final String status;
  final int seatsRequested;
  final String passengerId;
  final String passengerName;
  final String passengerPhone;
  final String rideId;
  final String from;
  final String to;
  final String? departureAt;
  final String driverName;
  final String driverPhone;
  final String? pickupName;
  final String? dropoffName;
  final String? requestedAt;
  final String? notes;

  AdminBookingItem({
    required this.id,
    required this.status,
    required this.seatsRequested,
    required this.passengerId,
    required this.passengerName,
    required this.passengerPhone,
    required this.rideId,
    required this.from,
    required this.to,
    this.departureAt,
    required this.driverName,
    required this.driverPhone,
    this.pickupName,
    this.dropoffName,
    this.requestedAt,
    this.notes,
  });

  factory AdminBookingItem.fromJson(Map<String, dynamic> json) {
    final passenger = _map(json['passenger']);
    final ride = _map(json['ride']);
    final driverUser = _map(_map(ride['driver'])['user']);
    final pickup = _map(json['pickupStop']);
    final dropoff = _map(json['dropoffStop']);
    return AdminBookingItem(
      id: json['id']?.toString() ?? '',
      status: json['status']?.toString() ?? 'PENDING',
      seatsRequested: _int(json['seatsRequested'], 1),
      passengerId: passenger['id']?.toString() ?? json['passengerId']?.toString() ?? '',
      passengerName: passenger['displayName']?.toString() ?? 'Passenger',
      passengerPhone: passenger['phone']?.toString() ?? '',
      rideId: ride['id']?.toString() ?? json['rideId']?.toString() ?? '',
      from: ride['startLocationName']?.toString() ?? '—',
      to: ride['endLocationName']?.toString() ?? '—',
      departureAt: ride['departureAt']?.toString(),
      driverName: driverUser['displayName']?.toString() ?? '—',
      driverPhone: driverUser['phone']?.toString() ?? '',
      pickupName: (pickup['name'] ?? pickup['locationName'])?.toString(),
      dropoffName: (dropoff['name'] ?? dropoff['locationName'])?.toString(),
      requestedAt: json['requestedAt']?.toString() ?? json['createdAt']?.toString(),
      notes: json['passengerNotes']?.toString(),
    );
  }

  /// Statuses an admin may move this booking to (matches the server rules).
  static const List<String> adminStatuses = [
    'ACCEPTED',
    'REJECTED',
    'CANCELLED',
    'COMPLETED',
    'NO_SHOW',
  ];
}

class AdminBookingsPage {
  final List<AdminBookingItem> bookings;
  final int total;
  final int page;
  final int totalPages;

  AdminBookingsPage({
    required this.bookings,
    required this.total,
    required this.page,
    required this.totalPages,
  });
}

// ==============================================================================
// STAFF ROLES
// ==============================================================================

class AdminRoleItem {
  final String id;
  final String name;
  final String? description;
  final List<String> permissions;

  AdminRoleItem({
    required this.id,
    required this.name,
    this.description,
    required this.permissions,
  });

  factory AdminRoleItem.fromJson(Map<String, dynamic> json) {
    return AdminRoleItem(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      description: json['description']?.toString(),
      permissions: _list(json['permissions'])
          .map((p) => (_map(p['permission'])['name'] ?? p['name'])?.toString() ?? '')
          .where((p) => p.isNotEmpty)
          .toList(),
    );
  }

  /// "VERIFICATION_ADMIN" → "Verification Admin"
  String get label => name
      .split('_')
      .map((w) => w.isEmpty ? w : '${w[0]}${w.substring(1).toLowerCase()}')
      .join(' ');
}

// ==============================================================================
// DASHBOARD CHARTS & RECENT ACTIVITY
// ==============================================================================

class ChartPoint {
  final String label;
  final double value;
  final double secondary;

  const ChartPoint(this.label, this.value, [this.secondary = 0]);
}

class DashboardCharts {
  /// Rides (value) and bookings (secondary) per month.
  final List<ChartPoint> rideTrends;

  /// New users per month.
  final List<ChartPoint> userGrowth;

  /// CAR / BIKE share.
  final List<ChartPoint> modeDistribution;

  DashboardCharts({
    required this.rideTrends,
    required this.userGrowth,
    required this.modeDistribution,
  });

  factory DashboardCharts.fromJson(Map<String, dynamic> json) {
    return DashboardCharts(
      rideTrends: _list(json['rideTrends'])
          .map((e) => ChartPoint(
                e['month']?.toString() ?? '',
                _double(e['rides']),
                _double(e['bookings']),
              ))
          .toList(),
      userGrowth: _list(json['userGrowth'])
          .map((e) => ChartPoint(e['month']?.toString() ?? '', _double(e['count'])))
          .toList(),
      modeDistribution: _list(json['modeDistribution'])
          .map((e) => ChartPoint(e['mode']?.toString() ?? '', _double(e['count'])))
          .toList(),
    );
  }

  bool get isEmpty =>
      rideTrends.every((p) => p.value == 0 && p.secondary == 0) &&
      userGrowth.every((p) => p.value == 0);
}

class ActivityEntry {
  final String title;
  final String subtitle;
  final String? createdAt;

  /// LOG | DRIVER | REPORT — decides the icon / where tapping goes.
  final String kind;

  const ActivityEntry({
    required this.title,
    required this.subtitle,
    required this.kind,
    this.createdAt,
  });
}

class DashboardActivity {
  final List<ActivityEntry> recentLogs;
  final List<ActivityEntry> pendingDrivers;
  final List<ActivityEntry> openReports;

  DashboardActivity({
    required this.recentLogs,
    required this.pendingDrivers,
    required this.openReports,
  });

  static String humanize(String raw) => raw
      .split('_')
      .map((w) => w.isEmpty ? w : '${w[0]}${w.substring(1).toLowerCase()}')
      .join(' ');

  factory DashboardActivity.fromJson(Map<String, dynamic> json) {
    return DashboardActivity(
      recentLogs: _list(json['recentLogs']).map((l) {
        final admin = _map(l['admin']);
        return ActivityEntry(
          kind: 'LOG',
          title: humanize(l['action']?.toString() ?? 'Action'),
          subtitle: 'by ${admin['name'] ?? 'Admin'} • ${humanize(l['entityType']?.toString() ?? '')}',
          createdAt: l['createdAt']?.toString(),
        );
      }).toList(),
      pendingDrivers: _list(json['pendingDrivers']).map((d) {
        final user = _map(d['user']);
        return ActivityEntry(
          kind: 'DRIVER',
          title: user['displayName']?.toString() ?? 'New driver',
          subtitle: 'Licence waiting for review${user['phone'] != null ? ' • ${user['phone']}' : ''}',
          createdAt: d['createdAt']?.toString(),
        );
      }).toList(),
      openReports: _list(json['recentReports']).map((r) {
        final reporter = _map(r['reporter']);
        final reported = _map(r['reportedUser']);
        return ActivityEntry(
          kind: 'REPORT',
          title: humanize(r['reason']?.toString() ?? 'Safety report'),
          subtitle: '${reporter['displayName'] ?? 'A user'} reported ${reported['displayName'] ?? 'a user'}',
          createdAt: r['createdAt']?.toString(),
        );
      }).toList(),
    );
  }
}

// ==============================================================================
// FULL USER DETAILS (GET /admin/users/:id)
// ==============================================================================

class AdminUserDetails {
  final Map<String, dynamic> raw;

  AdminUserDetails(this.raw);

  String get id => raw['id']?.toString() ?? '';
  String get displayName => raw['displayName']?.toString() ?? 'User';
  String get username => raw['username']?.toString() ?? '';
  String get phone => raw['phone']?.toString() ?? '';
  String? get email => raw['email']?.toString();
  String get status => raw['status']?.toString() ?? 'ACTIVE';
  String get gender => raw['gender']?.toString() ?? 'PREFER_NOT_TO_SAY';
  String? get homeArea => raw['homeArea']?.toString();
  String? get workArea => raw['workArea']?.toString();
  String? get avatarUrl => raw['avatarUrl']?.toString();
  String? get createdAt => raw['createdAt']?.toString();
  bool get isDriverMode => raw['isDriverMode'] == true;
  /// Average of every rating this user has received (as owner or rider).
  /// 0 when nobody has rated them yet.
  double get rating {
    final received = _list(raw['ratingsReceived']);
    final values = received
        .map((r) => r['rating'])
        .whereType<num>()
        .map((n) => n.toDouble())
        .toList();
    if (values.isEmpty) return 0;
    return values.reduce((a, b) => a + b) / values.length;
  }

  Map<String, dynamic> get _driver => _map(raw['driverProfile']);
  bool get hasDriverProfile => raw['driverProfile'] is Map;
  String? get licenseNumber => _driver['licenseNumber']?.toString();
  String get driverStatus => _driver['verificationStatus']?.toString() ?? 'NOT_APPLIED';
  List<Map<String, dynamic>> get vehicles => _list(_driver['vehicles']);
  List<Map<String, dynamic>> get documents => _list(_driver['documents']);

  List<Map<String, dynamic>> get emergencyContacts => _list(raw['emergencyContacts']);
  List<Map<String, dynamic>> get reportsReceived => _list(raw['reportsReceived']);
  int get reportsFiledCount => _list(raw['reportsFiled']).length;
  int get ratingsCount => _list(raw['ratingsReceived']).length;
  int get devicesCount => _list(raw['devices']).length;

  Map<String, dynamic> get _count => _map(raw['_count']);
  int get bookingsCount => _int(_count['bookingsAsPassenger']);
  int get communitiesCount => _int(_count['communityMemberships']);
}
