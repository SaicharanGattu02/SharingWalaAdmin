// HomelyStay moderation models (backend: /api/v1/admin/homestays).

int _int(dynamic v, [int d = 0]) => v is num ? v.toInt() : int.tryParse(v?.toString() ?? '') ?? d;
double _dbl(dynamic v, [double d = 0]) => v is num ? v.toDouble() : double.tryParse(v?.toString() ?? '') ?? d;
String _str(dynamic v, [String d = '']) {
  final s = v?.toString();
  return (s == null || s == 'null') ? d : s;
}

Map<String, dynamic> _map(dynamic v) => v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};
List<String> _strings(dynamic v) => v is List ? v.map((e) => e.toString()).toList() : const [];

class HomeStayAdminPerson {
  final String id;
  final String name;
  final String phone;
  final String? avatarUrl;

  const HomeStayAdminPerson({required this.id, required this.name, this.phone = '', this.avatarUrl});

  factory HomeStayAdminPerson.fromJson(dynamic raw) {
    final j = _map(raw);
    final avatar = _str(j['avatarUrl']);
    return HomeStayAdminPerson(
      id: _str(j['id']),
      name: _str(j['displayName'], 'Unknown'),
      phone: _str(j['phone']),
      avatarUrl: avatar.isEmpty ? null : avatar,
    );
  }
}

class HomeStayAdminStats {
  final int totalStays;
  final int liveStays;
  final int pausedStays;
  final int suspendedStays;
  final int totalHosts;
  final int totalBookings;
  final int pendingRequests;
  final int upcomingStays;
  final int completedStays;
  final int cancelledOrRejected;
  final double completedStayValue;
  final double? averageRating;
  final int totalReviews;

  const HomeStayAdminStats({
    this.totalStays = 0,
    this.liveStays = 0,
    this.pausedStays = 0,
    this.suspendedStays = 0,
    this.totalHosts = 0,
    this.totalBookings = 0,
    this.pendingRequests = 0,
    this.upcomingStays = 0,
    this.completedStays = 0,
    this.cancelledOrRejected = 0,
    this.completedStayValue = 0,
    this.averageRating,
    this.totalReviews = 0,
  });

  factory HomeStayAdminStats.fromJson(dynamic raw) {
    final j = _map(raw);
    return HomeStayAdminStats(
      totalStays: _int(j['totalStays']),
      liveStays: _int(j['liveStays']),
      pausedStays: _int(j['pausedStays']),
      suspendedStays: _int(j['suspendedStays']),
      totalHosts: _int(j['totalHosts']),
      totalBookings: _int(j['totalBookings']),
      pendingRequests: _int(j['pendingRequests']),
      upcomingStays: _int(j['upcomingStays']),
      completedStays: _int(j['completedStays']),
      cancelledOrRejected: _int(j['cancelledOrRejected']),
      completedStayValue: _dbl(j['completedStayValue']),
      averageRating: j['averageRating'] == null ? null : _dbl(j['averageRating']),
      totalReviews: _int(j['totalReviews']),
    );
  }
}

class HomeStayAdminItem {
  final String id;
  final String title;
  final String description;
  final String stayType;
  final String address;
  final String area;
  final String city;
  final double latitude;
  final double longitude;
  final double pricePerNight;
  final int maxGuests;
  final int bedrooms;
  final int beds;
  final int bathrooms;
  final List<String> amenities;
  final String houseRules;
  final List<String> images;
  final double? rating;
  final int ratingCount;
  final bool isActive;
  final bool isSuspended;
  final String? suspendedReason;
  final int totalBookings;
  final String createdAt;
  final HomeStayAdminPerson host;

  const HomeStayAdminItem({
    required this.id,
    required this.title,
    required this.description,
    required this.stayType,
    required this.address,
    required this.area,
    required this.city,
    required this.latitude,
    required this.longitude,
    required this.pricePerNight,
    required this.maxGuests,
    required this.bedrooms,
    required this.beds,
    required this.bathrooms,
    required this.amenities,
    required this.houseRules,
    required this.images,
    required this.rating,
    required this.ratingCount,
    required this.isActive,
    required this.isSuspended,
    required this.suspendedReason,
    required this.totalBookings,
    required this.createdAt,
    required this.host,
  });

  /// LIVE / PAUSED (by host) / SUSPENDED (by admin).
  String get statusKey => isSuspended ? 'SUSPENDED' : (isActive ? 'LIVE' : 'PAUSED');

  String get stayTypeLabel => switch (stayType) {
        'ENTIRE_HOME' => 'Entire home',
        'SHARED_ROOM' => 'Shared room',
        _ => 'Private room',
      };

  String get locationLabel => [area, city].where((s) => s.isNotEmpty).join(', ');

  factory HomeStayAdminItem.fromJson(Map<String, dynamic> j) {
    final reason = _str(j['suspendedReason']);
    return HomeStayAdminItem(
      id: _str(j['id']),
      title: _str(j['title'], 'Untitled stay'),
      description: _str(j['description']),
      stayType: _str(j['stayType']),
      address: _str(j['address']),
      area: _str(j['area']),
      city: _str(j['city']),
      latitude: _dbl(j['latitude']),
      longitude: _dbl(j['longitude']),
      pricePerNight: _dbl(j['pricePerNight']),
      maxGuests: _int(j['maxGuests'], 1),
      bedrooms: _int(j['bedrooms']),
      beds: _int(j['beds']),
      bathrooms: _int(j['bathrooms']),
      amenities: _strings(j['amenities']),
      houseRules: _str(j['houseRules']),
      images: _strings(j['images']),
      rating: j['rating'] == null ? null : _dbl(j['rating']),
      ratingCount: _int(j['ratingCount']),
      isActive: j['isActive'] != false,
      isSuspended: j['isSuspended'] == true,
      suspendedReason: reason.isEmpty ? null : reason,
      totalBookings: _int(j['totalBookings']),
      createdAt: _str(j['createdAt']),
      host: HomeStayAdminPerson.fromJson(j['host']),
    );
  }
}

class HomeStayAdminBooking {
  final String id;
  final String status;
  final String statusLabel;
  final String checkIn;
  final String checkOut;
  final int nights;
  final int guests;
  final double totalAmount;
  final String messageToHost;
  final String? reason;
  final String? cancelledBy;
  final String createdAt;
  final String stayId;
  final String stayTitle;
  final String stayLocation;
  final String? stayImage;
  final HomeStayAdminPerson guest;
  final HomeStayAdminPerson host;
  final int? reviewRating;

  const HomeStayAdminBooking({
    required this.id,
    required this.status,
    required this.statusLabel,
    required this.checkIn,
    required this.checkOut,
    required this.nights,
    required this.guests,
    required this.totalAmount,
    required this.messageToHost,
    required this.reason,
    required this.cancelledBy,
    required this.createdAt,
    required this.stayId,
    required this.stayTitle,
    required this.stayLocation,
    required this.stayImage,
    required this.guest,
    required this.host,
    required this.reviewRating,
  });

  bool get canAdminCancel => status == 'PENDING' || status == 'CONFIRMED' || status == 'CHECKED_IN';

  factory HomeStayAdminBooking.fromJson(Map<String, dynamic> j) {
    final stay = _map(j['stay']);
    final images = _strings(stay['images']);
    final review = _map(j['review']);
    final rejected = _str(j['rejectedReason']);
    final cancelled = _str(j['cancelReason']);
    final by = _str(j['cancelledBy']);
    return HomeStayAdminBooking(
      id: _str(j['id']),
      status: _str(j['status']),
      statusLabel: _str(j['statusLabel'], _str(j['status'])),
      checkIn: _str(j['checkIn']),
      checkOut: _str(j['checkOut']),
      nights: _int(j['nights'], 1),
      guests: _int(j['guests'], 1),
      totalAmount: _dbl(j['totalAmount']),
      messageToHost: _str(j['messageToHost']),
      reason: rejected.isNotEmpty ? rejected : (cancelled.isNotEmpty ? cancelled : null),
      cancelledBy: by.isEmpty ? null : by,
      createdAt: _str(j['createdAt']),
      stayId: _str(stay['id']),
      stayTitle: _str(stay['title'], 'Stay'),
      stayLocation: _str(stay['locationLabel'], _str(stay['city'])),
      stayImage: images.isEmpty ? null : images.first,
      guest: HomeStayAdminPerson.fromJson(j['guest']),
      host: HomeStayAdminPerson.fromJson(j['host']),
      reviewRating: review.isEmpty ? null : _int(review['rating']),
    );
  }
}
