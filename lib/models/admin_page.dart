// A single page of a server-paginated admin list, plus the full ride
// details model used by the ride inspection dialog.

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

/// One page of results. The backend answers every paginated admin list with
/// `{ <listKey>: [...], pagination: { page, limit, total, totalPages } }`.
class AdminPage<T> {
  final List<T> items;
  final int page;
  final int limit;
  final int total;
  final int totalPages;

  const AdminPage({
    required this.items,
    required this.page,
    required this.limit,
    required this.total,
    required this.totalPages,
  });

  /// Parses `data` (the `data` object of the response). Missing pagination
  /// falls back to "everything is on this one page".
  factory AdminPage.fromData(
    dynamic data,
    String listKey,
    T Function(Map<String, dynamic>) parse, {
    required int requestedPage,
    required int requestedLimit,
  }) {
    final body = _map(data);
    final items = _list(body[listKey]).map(parse).toList();
    final p = _map(body['pagination']);
    final limit = _int(p['limit'], requestedLimit);
    final total = _int(p['total'], items.length);
    final pages = _int(p['totalPages'], limit > 0 ? (total / limit).ceil() : 1);
    return AdminPage(
      items: items,
      page: _int(p['page'], requestedPage),
      limit: limit,
      total: total,
      totalPages: pages < 1 ? 1 : pages,
    );
  }
}

/// Full detail of one ride from `GET /admin/rides/:id`.
class AdminRideDetails {
  final Map<String, dynamic> raw;
  AdminRideDetails(this.raw);

  String get id => raw['id']?.toString() ?? '';
  String get status => raw['status']?.toString() ?? '';
  String get rideType => raw['rideType']?.toString() ?? '';
  String get startLocationName => raw['startLocationName']?.toString() ?? '';
  String get endLocationName => raw['endLocationName']?.toString() ?? '';
  String? get departureAt => raw['departureAt']?.toString();
  String? get estimatedArrivalAt => raw['estimatedArrivalAt']?.toString();
  String? get createdAt => raw['createdAt']?.toString();
  String? get cancelledAt => raw['cancelledAt']?.toString();
  String? get cancellationReason => raw['cancellationReason']?.toString();
  String? get notes => raw['notes']?.toString();
  int get totalSeats => _int(raw['totalSeats']);
  int get availableSeats => _int(raw['availableSeats']);
  bool get womenOnly => raw['womenOnly'] == true;
  bool get autoAccept => raw['autoAccept'] == true;

  double get startLat => _double(raw['startLat']);
  double get startLng => _double(raw['startLng']);
  double get endLat => _double(raw['endLat']);
  double get endLng => _double(raw['endLng']);
  bool get hasCoordinates => startLat != 0 && startLng != 0 && endLat != 0 && endLng != 0;

  Map<String, dynamic> get _driver => _map(raw['driver']);
  Map<String, dynamic> get _driverUser => _map(_driver['user']);
  String get driverUserId => _driverUser['id']?.toString() ?? '';
  String get driverName => _driverUser['displayName']?.toString() ?? 'Driver';
  String? get driverPhone => _driverUser['phone']?.toString();
  String? get driverEmail => _driverUser['email']?.toString();
  String? get driverAvatar => _driverUser['avatarUrl']?.toString();
  String get driverVerification => _driver['verificationStatus']?.toString() ?? '';
  double get driverRating => _double(_driver['averageRating']);
  int get driverRidesOffered => _int(_driver['totalRidesOffered']);

  Map<String, dynamic> get _vehicle => _map(raw['vehicle']);
  bool get hasVehicle => raw['vehicle'] is Map;
  String get vehicleName => '${_vehicle['make'] ?? ''} ${_vehicle['model'] ?? ''}'.trim();
  String? get vehiclePlate => _vehicle['registrationNumber']?.toString();
  String? get vehicleType => _vehicle['vehicleType']?.toString();
  String? get vehicleColor => _vehicle['color']?.toString();
  String get vehicleStatus => _vehicle['status']?.toString() ?? '';
  int get vehicleSeats => _int(_vehicle['seatCapacity']);

  Map<String, dynamic> get _route => _map(raw['route']);
  double get distanceKm {
    final r = _double(_route['distanceKm']);
    return r > 0 ? r : _double(_pricing['distanceKm']);
  }

  int get durationMinutes => _int(_route['durationMinutes']);

  Map<String, dynamic> get _pricing => _map(raw['pricing']);
  bool get hasPricing => raw['pricing'] is Map;
  String get pricingType => _pricing['pricingType']?.toString() ?? '';
  double get costPerSeat => _double(_pricing['costPerSeat']);
  double get totalCost => _double(_pricing['totalCost']);
  double get fuelCost => _double(_pricing['estimatedFuelCost']);
  double get tollAmount => _double(_pricing['tollAmount']);
  double get platformFee => _double(_pricing['platformFee']);
  String get currency => _pricing['currency']?.toString() ?? 'INR';

  List<Map<String, dynamic>> get stops => _list(raw['stops']);
  List<Map<String, dynamic>> get bookings => _list(raw['bookings']);
  List<Map<String, dynamic>> get ratings => _list(raw['ratings']);
  List<Map<String, dynamic>> get reports => _list(raw['reports']);

  int get bookedSeats => bookings
      .where((b) => const {'ACCEPTED', 'IN_PROGRESS', 'COMPLETED'}.contains(b['status']?.toString()))
      .fold(0, (sum, b) => sum + _int(b['seatsRequested'], 1));
}

/// Page position of a loaded list, kept in each list's Loaded state.
class PageInfo {
  final int page;
  final int limit;
  final int total;
  final int totalPages;

  const PageInfo({this.page = 1, this.limit = 20, this.total = 0, this.totalPages = 1});

  factory PageInfo.of(AdminPage<dynamic> p) =>
      PageInfo(page: p.page, limit: p.limit, total: p.total, totalPages: p.totalPages);

  @override
  bool operator ==(Object other) =>
      other is PageInfo &&
      other.page == page &&
      other.limit == limit &&
      other.total == total &&
      other.totalPages == totalPages;

  @override
  int get hashCode => Object.hash(page, limit, total, totalPages);
}
