import '../core/api_config/admin_endpoints.dart';

String resolveAdminMediaUrl(String? raw) {
  final clean = (raw ?? '').trim();
  if (clean.isEmpty) return '';
  if (clean.startsWith('http://api.sharingwala.com')) {
    return clean.replaceFirst('http://', 'https://');
  }
  if (clean.startsWith('http://') || clean.startsWith('https://')) {
    return clean;
  }
  if (clean.startsWith('/uploads/') || clean.startsWith('uploads/')) {
    final origin = Uri.parse(AdminEndpoints.baseUrl).origin;
    final path = clean.startsWith('/') ? clean : '/$clean';
    return '$origin$path';
  }
  return clean;
}

double _toDouble(dynamic val, [double defaultVal = 0.0]) {
  if (val == null) return defaultVal;
  if (val is num) return val.toDouble();
  if (val is String) {
    return double.tryParse(val) ?? defaultVal;
  }
  return defaultVal;
}

int _toInt(dynamic val, [int defaultVal = 0]) {
  if (val == null) return defaultVal;
  if (val is num) return val.toInt();
  if (val is String) {
    return int.tryParse(val) ?? (double.tryParse(val)?.toInt() ?? defaultVal);
  }
  return defaultVal;
}

// ==============================================================================
// 1. ADMIN AUTH & USER PROFILE MODEL
// ==============================================================================

class AdminProfile {
  final String id;
  final String name;
  final String email;
  final List<String> roles;
  final List<String> permissions;

  AdminProfile({
    required this.id,
    required this.name,
    required this.email,
    required this.roles,
    required this.permissions,
  });

  factory AdminProfile.fromJson(Map<String, dynamic> json) {
    return AdminProfile(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      roles: (json['roles'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
      permissions: (json['permissions'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'roles': roles,
        'permissions': permissions,
      };
}

class AdminAuthResponse {
  final String accessToken;
  final String refreshToken;
  final AdminProfile admin;

  AdminAuthResponse({
    required this.accessToken,
    required this.refreshToken,
    required this.admin,
  });

  factory AdminAuthResponse.fromJson(Map<String, dynamic> json) {
    return AdminAuthResponse(
      accessToken: json['accessToken']?.toString() ?? '',
      refreshToken: json['refreshToken']?.toString() ?? '',
      admin: AdminProfile.fromJson(json['admin'] as Map<String, dynamic>? ?? {}),
    );
  }
}

class AdminLoginStepResult {
  final bool requiresOtp;
  final String tempToken;
  final String phone;
  final String maskedPhone;
  final String message;
  final AdminAuthResponse? authResponse;

  AdminLoginStepResult({
    required this.requiresOtp,
    this.tempToken = '',
    this.phone = '',
    this.maskedPhone = '',
    this.message = '',
    this.authResponse,
  });

  factory AdminLoginStepResult.fromJson(Map<String, dynamic> json) {
    final requiresOtp = json['requiresOtp'] == true;
    if (requiresOtp) {
      return AdminLoginStepResult(
        requiresOtp: true,
        tempToken: json['tempToken']?.toString() ?? '',
        phone: json['phone']?.toString() ?? '',
        maskedPhone: json['maskedPhone']?.toString() ?? '',
        message: json['message']?.toString() ?? 'Verification code sent',
      );
    }
    return AdminLoginStepResult(
      requiresOtp: false,
      authResponse: AdminAuthResponse.fromJson(json),
    );
  }
}

// ==============================================================================
// 2. DASHBOARD STATS MODEL
// ==============================================================================

class DashboardStats {
  final int? unresolvedSos, pendingParking, inProgress, approvedDrivers;
  final int totalUsers;
  final int activeUsers;
  final int suspendedUsers;
  final int totalDrivers;
  final int pendingDrivers;
  final int totalVehicles;
  final int pendingVehicles;
  final int activeRides;
  final int completedRides;
  final int totalBookings;
  final int openReports;
  final int totalCommunities;

  DashboardStats({
    this.unresolvedSos, this.pendingParking, this.inProgress, this.approvedDrivers,
    required this.totalUsers,
    required this.activeUsers,
    required this.suspendedUsers,
    required this.totalDrivers,
    required this.pendingDrivers,
    required this.totalVehicles,
    required this.pendingVehicles,
    required this.activeRides,
    required this.completedRides,
    required this.totalBookings,
    required this.openReports,
    required this.totalCommunities,
  });

  factory DashboardStats.fromJson(Map<String, dynamic> json) {
    final users = json['users'] as Map<String, dynamic>? ?? {};
    final drivers = json['drivers'] as Map<String, dynamic>? ?? {};
    final vehicles = json['vehicles'] as Map<String, dynamic>? ?? {};
    final rides = json['rides'] as Map<String, dynamic>? ?? {};
    final bookings = json['bookings'] as Map<String, dynamic>? ?? {};
    final trust = json['trustAndSafety'] as Map<String, dynamic>? ?? {};
    final comms = json['communities'] as Map<String, dynamic>? ?? {};

    int? optional(dynamic value) => value is int && value >= 0 ? value : null;
    return DashboardStats(
      unresolvedSos: optional(trust['unresolvedSos']),
      pendingParking: optional(json['parking']?['pendingVerification']),
      inProgress: optional(rides['inProgress']),
      approvedDrivers: optional(drivers['approved']),
      totalUsers: _toInt(users['total']),
      activeUsers: _toInt(users['active']),
      suspendedUsers: _toInt(users['suspended']),
      totalDrivers: _toInt(drivers['total']),
      pendingDrivers: _toInt(drivers['pendingVerification']),
      totalVehicles: _toInt(vehicles['total']),
      pendingVehicles: _toInt(vehicles['pendingVerification']),
      activeRides: _toInt(rides['active']),
      completedRides: _toInt(rides['completed']),
      totalBookings: _toInt(bookings['total']),
      openReports: _toInt(trust['openReports']),
      totalCommunities: _toInt(comms['total']),
    );
  }
}

// ==============================================================================
// 3. ADMIN USER MODEL
// ==============================================================================

class AdminUserItem {
  final String id;
  final String username;
  final String displayName;
  final String phone;
  final String? email;
  final String status;
  final String role;
  final bool isDriver;
  final String gender;
  final String? createdAt;

  AdminUserItem({
    required this.id,
    required this.username,
    required this.displayName,
    required this.phone,
    this.email,
    required this.status,
    required this.role,
    required this.isDriver,
    required this.gender,
    this.createdAt,
  });

  factory AdminUserItem.fromJson(Map<String, dynamic> json) {
    return AdminUserItem(
      id: json['id']?.toString() ?? '',
      username: json['username']?.toString() ?? '',
      displayName: json['displayName']?.toString() ?? 'User',
      phone: json['phone']?.toString() ?? '',
      email: json['email']?.toString(),
      status: json['status']?.toString() ?? 'ACTIVE',
      role: json['role']?.toString() ?? 'USER',
      isDriver: json['isDriver'] == true,
      gender: json['gender']?.toString() ?? 'PREFER_NOT_TO_SAY',
      createdAt: json['createdAt']?.toString(),
    );
  }
}

// ==============================================================================
// 4. ADMIN DRIVER MODEL
// ==============================================================================

class AdminDriverItem {
  final String id;
  final String licenseNumber;
  final String? licenseExpiryDate;
  final String verificationStatus;
  final String driverName;
  final String driverPhone;
  final String? driverEmail;
  final int vehiclesCount;
  final String? licenseFrontUrl;
  final String? licenseBackUrl;
  final String? selfieUrl;
  final String? userAvatarUrl;
  final String? rejectedReason;

  AdminDriverItem({
    required this.id,
    required this.licenseNumber,
    this.licenseExpiryDate,
    required this.verificationStatus,
    required this.driverName,
    required this.driverPhone,
    this.driverEmail,
    required this.vehiclesCount,
    this.licenseFrontUrl,
    this.licenseBackUrl,
    this.selfieUrl,
    this.userAvatarUrl,
    this.rejectedReason,
  });

  factory AdminDriverItem.fromJson(Map<String, dynamic> json) {
    final user = json['user'] as Map<String, dynamic>? ?? {};
    final vehicles = json['vehicles'] as List<dynamic>? ?? [];
    final docs = json['documents'] as List<dynamic>? ?? [];

    String? dlFront;
    String? dlBack;
    String? selfie;

    for (final doc in docs) {
      if (doc is Map) {
        final docType = doc['documentType']?.toString();
        final docNum = doc['documentNumber']?.toString();
        final resolvedUrl = resolveAdminMediaUrl(doc['fileUrl']?.toString());
        final url = resolvedUrl.isNotEmpty ? resolvedUrl : null;
        if (docType == 'DRIVING_LICENSE') {
          if (dlFront == null) {
            dlFront = url;
          } else {
            dlBack ??= url;
          }
        } else if (docNum == 'LIVE_CAMERA_SELFIE' || docType == 'OTHER') {
          selfie ??= url;
        }
      }
    }

    final avatar = resolveAdminMediaUrl(user['avatarUrl']?.toString());
    selfie ??= avatar.isNotEmpty ? avatar : null;

    return AdminDriverItem(
      id: json['id']?.toString() ?? '',
      licenseNumber: json['licenseNumber']?.toString() ?? '',
      licenseExpiryDate: json['licenseExpiryDate']?.toString(),
      verificationStatus: json['verificationStatus']?.toString() ?? 'PENDING',
      driverName: user['displayName']?.toString() ?? 'Driver',
      driverPhone: user['phone']?.toString() ?? '',
      driverEmail: user['email']?.toString(),
      vehiclesCount: vehicles.length,
      licenseFrontUrl: dlFront,
      licenseBackUrl: dlBack,
      selfieUrl: selfie,
      userAvatarUrl: avatar.isNotEmpty ? avatar : null,
      rejectedReason: json['rejectedReason']?.toString(),
    );
  }
}

class AdminParkingKycItem {
  final String id;
  final String userId;
  final String userName;
  final String userUsername;
  final String userPhone;
  final String? userEmail;
  final String? userAvatarUrl;
  final String aadhaarNumber;
  final String aadhaarPhotoUrl;
  final String selfieUrl;
  final bool phoneVerified;
  final String status;
  final String? rejectedReason;
  final String? verifiedAt;
  final String? createdAt;
  final String? drivingLicenseNumber;
  final String? drivingLicenseStatus;

  AdminParkingKycItem({
    required this.id,
    required this.userId,
    required this.userName,
    required this.userUsername,
    required this.userPhone,
    this.userEmail,
    this.userAvatarUrl,
    required this.aadhaarNumber,
    required this.aadhaarPhotoUrl,
    required this.selfieUrl,
    required this.phoneVerified,
    required this.status,
    this.rejectedReason,
    this.verifiedAt,
    this.createdAt,
    this.drivingLicenseNumber,
    this.drivingLicenseStatus,
  });

  factory AdminParkingKycItem.fromJson(Map<String, dynamic> json) {
    final user = json['user'] as Map<String, dynamic>? ?? {};
    final dl = user['driverProfile'] as Map<String, dynamic>?;
    final rawAvatar = resolveAdminMediaUrl(user['avatarUrl']?.toString());
    return AdminParkingKycItem(
      id: json['id']?.toString() ?? '',
      userId: json['userId']?.toString() ?? user['id']?.toString() ?? '',
      userName: user['displayName']?.toString() ?? 'User',
      userUsername: user['username']?.toString() ?? '',
      userPhone: (json['phone'] ?? user['phone'])?.toString() ?? '',
      userEmail: user['email']?.toString(),
      userAvatarUrl: rawAvatar.isNotEmpty ? rawAvatar : null,
      aadhaarNumber: json['aadhaarNumber']?.toString() ?? '',
      aadhaarPhotoUrl: resolveAdminMediaUrl(json['aadhaarPhotoUrl']?.toString()),
      selfieUrl: resolveAdminMediaUrl(json['selfieUrl']?.toString()),
      phoneVerified: json['phoneVerified'] == true,
      status: json['status']?.toString() ?? 'PENDING',
      rejectedReason: json['rejectedReason']?.toString(),
      verifiedAt: json['verifiedAt']?.toString(),
      createdAt: (json['updatedAt'] ?? json['createdAt'])?.toString(),
      drivingLicenseNumber: dl?['licenseNumber']?.toString(),
      drivingLicenseStatus: dl?['verificationStatus']?.toString(),
    );
  }
}

// ==============================================================================
// 5. ADMIN VEHICLE MODEL
// ==============================================================================

class AdminVehicleItem {
  final String id;
  final String registrationNumber;
  final String vehicleType;
  final String make;
  final String model;
  final String status;
  final String? driverName;
  final String? driverPhone;
  final String? driverEmail;
  final int year;
  final String color;
  final int seatCapacity;
  final String fuelType;
  final String? rcDocumentUrl;
  final String? insurancePolicyNumber;
  final String? insuranceProvider;
  final String? insuranceValidUntil;
  final String? insuranceDocumentUrl;
  final String? rejectedReason;

  AdminVehicleItem({
    required this.id,
    required this.registrationNumber,
    required this.vehicleType,
    required this.make,
    required this.model,
    required this.status,
    this.driverName,
    this.driverPhone,
    this.driverEmail,
    this.year = 2022,
    this.color = 'Standard',
    this.seatCapacity = 4,
    this.fuelType = 'PETROL',
    this.rcDocumentUrl,
    this.insurancePolicyNumber,
    this.insuranceProvider,
    this.insuranceValidUntil,
    this.insuranceDocumentUrl,
    this.rejectedReason,
  });

  factory AdminVehicleItem.fromJson(Map<String, dynamic> json) {
    final driver = json['driver'] as Map<String, dynamic>? ?? {};
    final user = driver['user'] as Map<String, dynamic>? ?? {};
    final insurances = json['insurances'] as List<dynamic>? ?? [];
    final verifications = json['verifications'] as List<dynamic>? ?? [];

    String? rcUrl;
    if (verifications.isNotEmpty && verifications.first is Map) {
      final v = verifications.first as Map<String, dynamic>;
      rcUrl = v['documentUrl']?.toString() ?? v['fileUrl']?.toString();
    }
    rcUrl ??= json['rcDocumentUrl']?.toString() ?? json['documentUrl']?.toString();

    String? insPolicy;
    String? insProvider;
    String? insExpiry;
    String? insUrl;
    if (insurances.isNotEmpty && insurances.first is Map) {
      final ins = insurances.first as Map<String, dynamic>;
      insPolicy = ins['policyNumber']?.toString();
      insProvider = ins['providerName']?.toString();
      insExpiry = ins['validUntil']?.toString();
      insUrl = ins['documentUrl']?.toString();
    }

    return AdminVehicleItem(
      id: json['id']?.toString() ?? '',
      registrationNumber: json['registrationNumber']?.toString() ?? '',
      vehicleType: json['vehicleType']?.toString() ?? 'CAR',
      make: json['make']?.toString() ?? '',
      model: json['model']?.toString() ?? '',
      status: json['status']?.toString() ?? 'PENDING',
      driverName: user['displayName']?.toString() ?? json['driverName']?.toString() ?? 'Driver',
      driverPhone: user['phone']?.toString() ?? json['driverPhone']?.toString(),
      driverEmail: user['email']?.toString() ?? json['driverEmail']?.toString(),
      year: _toInt(json['year'], 2022),
      color: json['color']?.toString() ?? 'Standard',
      seatCapacity: _toInt(json['seatCapacity'], 4),
      fuelType: json['fuelType']?.toString() ?? 'PETROL',
      rcDocumentUrl: rcUrl,
      insurancePolicyNumber: insPolicy,
      insuranceProvider: insProvider,
      insuranceValidUntil: insExpiry,
      insuranceDocumentUrl: insUrl,
      rejectedReason: json['rejectedReason']?.toString(),
    );
  }
}

// ==============================================================================
// 6. ADMIN RIDE MODEL
// ==============================================================================

class AdminRideItem {
  final String id;
  final String startLocationName;
  final String endLocationName;
  final String departureAt;
  final String status;
  final int totalSeats;
  final int availableSeats;
  final String? driverName;
  final String? driverPhone;
  final String? vehiclePlate;
  final String? vehicleModel;
  final String? vehicleType;
  final double pricePerSeat;
  final String pricingType;
  final String rideType;
  final bool womenOnly;
  final int bookingsCount;

  AdminRideItem({
    required this.id,
    required this.startLocationName,
    required this.endLocationName,
    required this.departureAt,
    required this.status,
    required this.totalSeats,
    required this.availableSeats,
    this.driverName,
    this.driverPhone,
    this.vehiclePlate,
    this.vehicleModel,
    this.vehicleType,
    this.pricePerSeat = 0.0,
    this.pricingType = '',
    this.rideType = '',
    this.womenOnly = false,
    this.bookingsCount = 0,
  });

  /// Whether an admin may still force-cancel this ride.
  bool get canCancel => const {'PUBLISHED', 'FULL', 'IN_PROGRESS', 'DRAFT'}.contains(status);

  factory AdminRideItem.fromJson(Map<String, dynamic> json) {
    final driver = json['driver'] is Map ? Map<String, dynamic>.from(json['driver']) : <String, dynamic>{};
    final user = driver['user'] is Map ? Map<String, dynamic>.from(driver['user']) : <String, dynamic>{};
    final vehicle = json['vehicle'] is Map ? Map<String, dynamic>.from(json['vehicle']) : <String, dynamic>{};
    final pricing = json['pricing'] is Map ? Map<String, dynamic>.from(json['pricing']) : <String, dynamic>{};
    final count = json['_count'] is Map ? Map<String, dynamic>.from(json['_count']) : <String, dynamic>{};
    final model = '${vehicle['make'] ?? ''} ${vehicle['model'] ?? ''}'.trim();

    return AdminRideItem(
      id: json['id']?.toString() ?? '',
      startLocationName: json['startLocationName']?.toString() ?? json['departureAddress']?.toString() ?? '',
      endLocationName: json['endLocationName']?.toString() ?? json['destinationAddress']?.toString() ?? '',
      departureAt: json['departureAt']?.toString() ?? '',
      status: json['status']?.toString() ?? 'PUBLISHED',
      totalSeats: _toInt(json['totalSeats']),
      availableSeats: _toInt(json['availableSeats']),
      driverName: user['displayName']?.toString() ?? json['driverName']?.toString() ?? 'Driver',
      driverPhone: user['phone']?.toString() ?? json['driverPhone']?.toString(),
      vehiclePlate: vehicle['registrationNumber']?.toString() ?? vehicle['plateNumber']?.toString() ?? json['vehiclePlate']?.toString(),
      vehicleModel: model.isNotEmpty ? model : json['vehicleModel']?.toString(),
      vehicleType: vehicle['vehicleType']?.toString(),
      pricePerSeat: _toDouble(pricing['costPerSeat'] ?? json['pricePerSeat'] ?? json['fare'] ?? json['price']),
      pricingType: pricing['pricingType']?.toString() ?? '',
      rideType: json['rideType']?.toString() ?? '',
      womenOnly: json['womenOnly'] == true,
      bookingsCount: _toInt(count['bookings']),
    );
  }
}

// ==============================================================================
// 7. ADMIN SAFETY REPORT MODEL
// ==============================================================================

class AdminReportItem {
  final String id;
  final String reason;
  final String description;
  final String status;
  final String? adminNotes;
  final String reporterName;
  final String reportedUserName;
  final String createdAt;

  AdminReportItem({
    required this.id,
    required this.reason,
    required this.description,
    required this.status,
    this.adminNotes,
    required this.reporterName,
    required this.reportedUserName,
    required this.createdAt,
  });

  factory AdminReportItem.fromJson(Map<String, dynamic> json) {
    final reporter = json['reporter'] as Map<String, dynamic>? ?? {};
    final reported = json['reportedUser'] as Map<String, dynamic>? ?? {};

    return AdminReportItem(
      id: json['id']?.toString() ?? '',
      reason: json['reason']?.toString() ?? 'OTHER',
      description: json['description']?.toString() ?? '',
      status: json['status']?.toString() ?? 'OPEN',
      adminNotes: json['adminNotes']?.toString(),
      reporterName: reporter['displayName']?.toString() ?? 'User',
      reportedUserName: reported['displayName']?.toString() ?? 'User',
      createdAt: json['createdAt']?.toString() ?? '',
    );
  }
}

// ==============================================================================
// 8. ADMIN COMMUNITY MODEL
// ==============================================================================

class AdminCommunityItem {
  final String id;
  final String name;
  final String type;
  final String? description;
  final String? domainRestriction;
  final bool isActive;
  final int membersCount;

  AdminCommunityItem({
    required this.id,
    required this.name,
    required this.type,
    this.description,
    this.domainRestriction,
    required this.isActive,
    required this.membersCount,
  });

  factory AdminCommunityItem.fromJson(Map<String, dynamic> json) {
    final count = json['_count'] as Map<String, dynamic>? ?? {};
    return AdminCommunityItem(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      type: json['type']?.toString() ?? 'OFFICE',
      description: json['description']?.toString(),
      domainRestriction: json['domainRestriction']?.toString(),
      isActive: json['isActive'] == true,
      membersCount: _toInt(count['members']),
    );
  }
}

// ==============================================================================
// 9. ADMIN PRICING RULE MODEL
// ==============================================================================

class AdminPricingRuleItem {
  final String id;
  final String vehicleType;
  final double minimumDistanceKm;
  final double maximumDistanceKm;
  final double ratePerKm;
  final double maxContributionPerKm;
  final bool isActive;

  AdminPricingRuleItem({
    required this.id,
    required this.vehicleType,
    required this.minimumDistanceKm,
    required this.maximumDistanceKm,
    required this.ratePerKm,
    required this.maxContributionPerKm,
    required this.isActive,
  });

  factory AdminPricingRuleItem.fromJson(Map<String, dynamic> json) {
    return AdminPricingRuleItem(
      id: json['id']?.toString() ?? '',
      vehicleType: json['vehicleType']?.toString() ?? 'CAR',
      minimumDistanceKm: _toDouble(json['minimumDistanceKm'], 1.0),
      maximumDistanceKm: _toDouble(json['maximumDistanceKm'], 1000.0),
      ratePerKm: _toDouble(json['ratePerKm'], 3.5),
      maxContributionPerKm: _toDouble(json['maxContributionPerKm'], 5.0),
      isActive: json['isActive'] == true || json['isActive']?.toString() == 'true',
    );
  }
}

// ==============================================================================
// 10. ADMIN BANNER MODEL
// ==============================================================================

class AdminBannerItem {
  final String id;
  final String title;
  final String? subtitle;
  final String imageUrl;
  final String targetRole;
  final String category;
  final String ctaText;
  final bool isActive;
  final int priority;

  AdminBannerItem({
    required this.id,
    required this.title,
    this.subtitle,
    required this.imageUrl,
    required this.targetRole,
    required this.category,
    required this.ctaText,
    required this.isActive,
    required this.priority,
  });

  factory AdminBannerItem.fromJson(Map<String, dynamic> json) {
    return AdminBannerItem(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      subtitle: json['subtitle']?.toString(),
      imageUrl: json['imageUrl']?.toString() ?? '',
      targetRole: json['targetRole']?.toString() ?? 'ALL',
      category: json['category']?.toString() ?? 'PROMO',
      ctaText: json['ctaText']?.toString() ?? 'Learn More',
      isActive: json['isActive'] == true,
      priority: _toInt(json['priority'], 1),
    );
  }
}

// ==============================================================================
// 11. ADMIN STAFF & AUDIT LOG MODEL
// ==============================================================================

class AdminStaffItem {
  final String id;
  final String name;
  final String email;
  final bool isActive;
  final List<String> roles;

  AdminStaffItem({
    required this.id,
    required this.name,
    required this.email,
    required this.isActive,
    required this.roles,
  });

  factory AdminStaffItem.fromJson(Map<String, dynamic> json) {
    return AdminStaffItem(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      isActive: json['isActive'] == true,
      roles: (json['roles'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
    );
  }
}

class AdminAuditLogItem {
  final String id;
  final String action;
  final String entityType;
  final String entityId;
  final String adminName;
  final String? ipAddress;
  final String createdAt;

  AdminAuditLogItem({
    required this.id,
    required this.action,
    required this.entityType,
    required this.entityId,
    required this.adminName,
    this.ipAddress,
    required this.createdAt,
  });

  factory AdminAuditLogItem.fromJson(Map<String, dynamic> json) {
    final admin = json['admin'] as Map<String, dynamic>? ?? {};
    return AdminAuditLogItem(
      id: json['id']?.toString() ?? '',
      action: json['action']?.toString() ?? '',
      entityType: json['entityType']?.toString() ?? '',
      entityId: json['entityId']?.toString() ?? '',
      adminName: admin['name']?.toString() ?? 'Admin',
      ipAddress: json['ipAddress']?.toString(),
      createdAt: json['createdAt']?.toString() ?? '',
    );
  }
}

// ==============================================================================
// 12. STRANGER SECTION MODELS (Trips, Meetups, Plans, Reels)
// ==============================================================================

class StrangerStats {
  final int totalTrips;
  final int totalMeetups;
  final int totalPlans;
  final int totalReels;

  StrangerStats({
    required this.totalTrips,
    required this.totalMeetups,
    required this.totalPlans,
    required this.totalReels,
  });

  factory StrangerStats.fromJson(Map<String, dynamic> json) {
    return StrangerStats(
      totalTrips: _toInt(json['totalTrips']),
      totalMeetups: _toInt(json['totalMeetups']),
      totalPlans: _toInt(json['totalPlans']),
      totalReels: _toInt(json['totalReels']),
    );
  }
}

class StrangerTripItem {
  final String id;
  final String origin;
  final String destination;
  final String date;
  final String time;
  final String mode;
  final String vibe;
  final String hostName;
  final String? hostAvatar;
  final int availableSeats;
  final int totalSeats;
  final double pricePerPerson;
  final String status;
  final List<String> interests;

  StrangerTripItem({
    required this.id,
    required this.origin,
    required this.destination,
    required this.date,
    required this.time,
    required this.mode,
    required this.vibe,
    required this.hostName,
    this.hostAvatar,
    required this.availableSeats,
    required this.totalSeats,
    required this.pricePerPerson,
    required this.status,
    required this.interests,
  });

  factory StrangerTripItem.fromJson(Map<String, dynamic> json) {
    return StrangerTripItem(
      id: json['id']?.toString() ?? '',
      origin: json['origin']?.toString() ?? '',
      destination: json['destination']?.toString() ?? '',
      date: json['date']?.toString() ?? '',
      time: json['time']?.toString() ?? '',
      mode: json['mode']?.toString() ?? 'carpool',
      vibe: json['vibe']?.toString() ?? 'roadTrip',
      hostName: json['hostName']?.toString() ?? 'Host',
      hostAvatar: json['hostAvatar']?.toString(),
      availableSeats: _toInt(json['availableSeats'], 1),
      totalSeats: _toInt(json['totalSeats'], 3),
      pricePerPerson: _toDouble(json['pricePerPerson']),
      status: json['status']?.toString() ?? 'PUBLISHED',
      interests: (json['interests'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
    );
  }
}

class StrangerMeetupItem {
  final String id;
  final String title;
  final String location;
  final String date;
  final String time;
  final String category;
  final String hostName;
  final int rsvpCount;
  final int maxParticipants;
  final String? description;

  StrangerMeetupItem({
    required this.id,
    required this.title,
    required this.location,
    required this.date,
    required this.time,
    required this.category,
    required this.hostName,
    required this.rsvpCount,
    required this.maxParticipants,
    this.description,
  });

  factory StrangerMeetupItem.fromJson(Map<String, dynamic> json) {
    final attendees = json['attendees'] as List<dynamic>? ?? [];

    return StrangerMeetupItem(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? json['name']?.toString() ?? 'Social Meetup',
      location: json['location']?.toString() ?? json['venue']?.toString() ?? 'Location',
      date: json['date']?.toString() ?? '',
      time: json['time']?.toString() ?? '',
      category: json['category']?.toString() ?? 'Social',
      hostName: json['hostName']?.toString() ?? 'Host',
      rsvpCount: attendees.isNotEmpty ? attendees.length : _toInt(json['rsvpCount'], 1),
      maxParticipants: _toInt(json['maxParticipants'], 10),
      description: json['description']?.toString(),
    );
  }
}

class StrangerPlanItem {
  final String id;
  final String title;
  final String destination;
  final String date;
  final String? style;
  final String creatorName;
  final int companionsCount;
  final double budget;

  StrangerPlanItem({
    required this.id,
    required this.title,
    required this.destination,
    required this.date,
    this.style,
    required this.creatorName,
    required this.companionsCount,
    required this.budget,
  });

  factory StrangerPlanItem.fromJson(Map<String, dynamic> json) {
    return StrangerPlanItem(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? 'Travel Plan',
      destination: json['destination']?.toString() ?? json['endLocation']?.toString() ?? '',
      date: json['date']?.toString() ?? json['departureDate']?.toString() ?? '',
      style: json['style']?.toString() ?? json['tripStyle']?.toString() ?? 'Road Trip',
      creatorName: json['creatorName']?.toString() ?? json['userName']?.toString() ?? 'Traveler',
      companionsCount: _toInt(json['companionsCount'] ?? json['currentCompanions'], 1),
      budget: _toDouble(json['budget'] ?? json['budgetEstimate'], 0.0),
    );
  }
}

class StrangerReelItem {
  final String id;
  final String title;
  final String? description;
  final String videoUrl;
  final String? thumbnailUrl;
  final String userName;
  final String? userAvatar;
  final int likesCount;
  final int commentsCount;

  StrangerReelItem({
    required this.id,
    required this.title,
    this.description,
    required this.videoUrl,
    this.thumbnailUrl,
    required this.userName,
    this.userAvatar,
    required this.likesCount,
    required this.commentsCount,
  });

  factory StrangerReelItem.fromJson(Map<String, dynamic> json) {
    final user = json['user'] as Map<String, dynamic>? ?? {};

    return StrangerReelItem(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? json['caption']?.toString() ?? 'Travel Reel',
      description: json['description']?.toString(),
      videoUrl: json['videoUrl']?.toString() ?? '',
      thumbnailUrl: json['thumbnailUrl']?.toString() ?? json['coverUrl']?.toString(),
      userName: user['name']?.toString() ?? json['userName']?.toString() ?? 'Creator',
      userAvatar: user['avatar']?.toString() ?? json['userAvatar']?.toString(),
      likesCount: _toInt(json['likesCount'] ?? json['likes']),
      commentsCount: _toInt(json['commentsCount'] ?? json['comments']),
    );
  }
}

class AdminSosIncidentItem {
  final String id;
  final String userId;
  final String userName;
  final String userPhone;
  final String? userEmail;
  final String? rideId;
  final String? driverName;
  final String? driverPhone;
  final String? vehiclePlate;
  final String? vehicleModel;
  /// Null when the phone could not get a GPS fix. Never filled with a guess.
  final double? latitude;
  final double? longitude;

  bool get hasLocation => latitude != null && longitude != null;
  final String address;
  final String emergencyType;
  final String? notes;
  final String status;
  final String? adminNotes;
  final String? resolvedBy;
  final String? resolvedAt;
  final String createdAt;
  final String updatedAt;

  const AdminSosIncidentItem({
    required this.id,
    required this.userId,
    required this.userName,
    required this.userPhone,
    this.userEmail,
    this.rideId,
    this.driverName,
    this.driverPhone,
    this.vehiclePlate,
    this.vehicleModel,
    this.latitude,
    this.longitude,
    required this.address,
    required this.emergencyType,
    this.notes,
    required this.status,
    this.adminNotes,
    this.resolvedBy,
    this.resolvedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  factory AdminSosIncidentItem.fromJson(Map<String, dynamic> json) {
    final rideDetails = json['rideDetails'] as Map<String, dynamic>? ?? {};

    return AdminSosIncidentItem(
      id: json['id']?.toString() ?? '',
      userId: json['userId']?.toString() ?? '',
      userName: json['userName']?.toString() ?? 'SharingWala User',
      userPhone: json['userPhone']?.toString() ?? 'N/A',
      userEmail: json['userEmail']?.toString(),
      rideId: json['rideId']?.toString(),
      driverName: rideDetails['driverName']?.toString() ?? json['driverName']?.toString(),
      driverPhone: rideDetails['driverPhone']?.toString() ?? json['driverPhone']?.toString(),
      vehiclePlate: rideDetails['vehiclePlate']?.toString() ?? json['vehiclePlate']?.toString(),
      vehicleModel: rideDetails['vehicleModel']?.toString() ?? json['vehicleModel']?.toString(),
      latitude: json['latitude'] == null ? null : double.tryParse(json['latitude'].toString()),
      longitude: json['longitude'] == null ? null : double.tryParse(json['longitude'].toString()),
      address: json['address']?.toString() ?? 'Live Coordinates',
      emergencyType: json['emergencyType']?.toString() ?? 'SAFETY_THREAT',
      notes: json['notes']?.toString(),
      status: json['status']?.toString().toUpperCase() ?? 'ACTIVE',
      adminNotes: json['adminNotes']?.toString(),
      resolvedBy: json['resolvedBy']?.toString(),
      resolvedAt: json['resolvedAt']?.toString(),
      createdAt: json['createdAt']?.toString() ?? DateTime.now().toIso8601String(),
      updatedAt: json['updatedAt']?.toString() ?? DateTime.now().toIso8601String(),
    );
  }
}

class AppUpdateConfigModel {
  final String latestVersion;
  final String minSupportedVersion;
  final bool forceUpdate;
  final String title;
  final String message;
  final List<String> releaseNotes;
  final String storeUrl;
  final bool enabled;

  const AppUpdateConfigModel({
    required this.latestVersion,
    required this.minSupportedVersion,
    required this.forceUpdate,
    required this.title,
    required this.message,
    required this.releaseNotes,
    required this.storeUrl,
    required this.enabled,
  });

  factory AppUpdateConfigModel.fromJson(Map<String, dynamic> json) {
    return AppUpdateConfigModel(
      latestVersion: json['latestVersion']?.toString() ?? '1.0.0',
      minSupportedVersion: json['minSupportedVersion']?.toString() ?? '1.0.0',
      forceUpdate: json['forceUpdate'] == true,
      title: json['title']?.toString() ?? 'App Update Available',
      message: json['message']?.toString() ?? '',
      releaseNotes: (json['releaseNotes'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
      storeUrl: json['storeUrl']?.toString() ?? '',
      enabled: json['enabled'] != false,
    );
  }

  Map<String, dynamic> toJson() => {
        'latestVersion': latestVersion,
        'minSupportedVersion': minSupportedVersion,
        'forceUpdate': forceUpdate,
        'title': title,
        'message': message,
        'releaseNotes': releaseNotes,
        'storeUrl': storeUrl,
        'enabled': enabled,
      };
}

class AdminBikerStats {
  final int totalTrips;
  final int activeTrips;
  final int confirmedRiders;
  final int pendingRequests;

  const AdminBikerStats({
    this.totalTrips = 0,
    this.activeTrips = 0,
    this.confirmedRiders = 0,
    this.pendingRequests = 0,
  });

  factory AdminBikerStats.fromJson(Map<String, dynamic> json) {
    return AdminBikerStats(
      totalTrips: _toInt(json['totalTrips'], 0),
      activeTrips: _toInt(json['activeTrips'], 0),
      confirmedRiders: _toInt(json['confirmedRiders'], 0),
      pendingRequests: _toInt(json['pendingRequests'], 0),
    );
  }
}

class AdminBikerTripItem {
  final String id;
  final String title;
  final String description;
  final String? coverImageUrl;
  final String status;
  final String startDate;
  final String endDate;
  final String startTime;
  final String startLocationName;
  final String endLocationName;
  final int minRiders;
  final int maxRiders;
  final int currentRiders;
  final int durationDays;
  final String organizerName;
  final String? organizerAvatar;
  final String? organizerPhone;
  final int minEngineCc;
  final bool helmetMandatory;
  final String tripStyle;
  final String ridingPace;
  final int pendingRequestsCount;
  final int acceptedRidersCount;

  const AdminBikerTripItem({
    required this.id,
    required this.title,
    this.description = '',
    this.coverImageUrl,
    required this.status,
    required this.startDate,
    required this.endDate,
    this.startTime = '06:00 AM',
    required this.startLocationName,
    required this.endLocationName,
    this.minRiders = 2,
    this.maxRiders = 10,
    this.currentRiders = 1,
    this.durationDays = 1,
    required this.organizerName,
    this.organizerAvatar,
    this.organizerPhone,
    this.minEngineCc = 150,
    this.helmetMandatory = true,
    this.tripStyle = 'ADVENTURE',
    this.ridingPace = 'MODERATE',
    this.pendingRequestsCount = 0,
    this.acceptedRidersCount = 1,
  });

  factory AdminBikerTripItem.fromJson(Map<String, dynamic> json) {
    return AdminBikerTripItem(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? 'Bike Trip',
      description: json['description']?.toString() ?? '',
      coverImageUrl: resolveAdminMediaUrl(json['coverImageUrl']?.toString()),
      status: json['status']?.toString() ?? 'PUBLISHED',
      startDate: json['startDate']?.toString() ?? '',
      endDate: json['endDate']?.toString() ?? '',
      startTime: json['startTime']?.toString() ?? '06:00 AM',
      startLocationName: json['startLocationName']?.toString() ?? '',
      endLocationName: json['endLocationName']?.toString() ?? '',
      minRiders: _toInt(json['minRiders'], 2),
      maxRiders: _toInt(json['maxRiders'], 10),
      currentRiders: _toInt(json['currentRiders'], 1),
      durationDays: _toInt(json['durationDays'], 1),
      organizerName: json['organizerName']?.toString() ?? 'Biker',
      organizerAvatar: resolveAdminMediaUrl(json['organizerAvatar']?.toString()),
      organizerPhone: json['organizerPhone']?.toString(),
      minEngineCc: _toInt(json['minEngineCc'], 150),
      helmetMandatory: json['helmetMandatory'] != false,
      tripStyle: json['tripStyle']?.toString() ?? 'ADVENTURE',
      ridingPace: json['ridingPace']?.toString() ?? 'MODERATE',
      pendingRequestsCount: _toInt(json['pendingRequestsCount'], 0),
      acceptedRidersCount: _toInt(json['acceptedRidersCount'], 1),
    );
  }
}

class AdminParkingStats {
  final int totalSpaces;
  final int activeSpaces;
  final int inactiveSpaces;
  final int occupiedNow;
  final int totalBookings;
  final int pendingRequests;
  final int confirmedBookings;
  final int completedBookings;
  final int cancelledBookings;
  final double totalRevenue;

  const AdminParkingStats({
    this.totalSpaces = 0,
    this.activeSpaces = 0,
    this.inactiveSpaces = 0,
    this.occupiedNow = 0,
    this.totalBookings = 0,
    this.pendingRequests = 0,
    this.confirmedBookings = 0,
    this.completedBookings = 0,
    this.cancelledBookings = 0,
    this.totalRevenue = 0,
  });

  factory AdminParkingStats.fromJson(Map<String, dynamic> json) {
    return AdminParkingStats(
      totalSpaces: _toInt(json['totalSpaces']),
      activeSpaces: _toInt(json['activeSpaces']),
      inactiveSpaces: _toInt(json['inactiveSpaces']),
      occupiedNow: _toInt(json['occupiedNow']),
      totalBookings: _toInt(json['totalBookings']),
      pendingRequests: _toInt(json['pendingRequests']),
      confirmedBookings: _toInt(json['confirmedBookings']),
      completedBookings: _toInt(json['completedBookings']),
      cancelledBookings: _toInt(json['cancelledBookings']),
      totalRevenue: _toDouble(json['totalRevenue']),
    );
  }
}

class AdminParkingSlotItem {
  final String id;
  final String title;
  final String address;
  final String description;
  final double latitude;
  final double longitude;
  final List<String> vehicleTypes;
  final double pricePerHour;
  final bool allowWeekly;
  final double weeklyDiscountPercent;
  final bool allowMonthly;
  final double monthlyDiscountPercent;
  final bool isAvailable;
  final bool occupiedNow;
  final int activeBookingCount;
  final int pendingRequestsCount;
  final int totalBookingsCount;
  final double revenue;
  final List<String> images;
  final String ownerId;
  final String ownerName;
  final String ownerPhone;
  final String? ownerAvatar;
  final String createdAt;

  AdminParkingSlotItem({
    required this.id,
    required this.title,
    required this.address,
    this.description = '',
    required this.latitude,
    required this.longitude,
    required this.vehicleTypes,
    required this.pricePerHour,
    this.allowWeekly = true,
    this.weeklyDiscountPercent = 15,
    this.allowMonthly = true,
    this.monthlyDiscountPercent = 25,
    required this.isAvailable,
    required this.occupiedNow,
    required this.activeBookingCount,
    required this.pendingRequestsCount,
    required this.totalBookingsCount,
    required this.revenue,
    required this.images,
    required this.ownerId,
    required this.ownerName,
    required this.ownerPhone,
    this.ownerAvatar,
    required this.createdAt,
  });

  factory AdminParkingSlotItem.fromJson(Map<String, dynamic> json) {
    final rawImages = (json['images'] as List? ?? [])
        .map((e) => resolveAdminMediaUrl(e?.toString()))
        .whereType<String>()
        .toList();
    final rawVehicles = (json['vehicleTypes'] as List? ?? [])
        .map((e) => e?.toString() ?? '')
        .where((e) => e.isNotEmpty)
        .toList();
    return AdminParkingSlotItem(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? 'Parking Space',
      address: json['address']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      latitude: _toDouble(json['latitude']),
      longitude: _toDouble(json['longitude']),
      vehicleTypes: rawVehicles,
      pricePerHour: _toDouble(json['pricePerHour']),
      allowWeekly: json['allowWeekly'] != false,
      weeklyDiscountPercent: _toDouble(json['weeklyDiscountPercent'], 15),
      allowMonthly: json['allowMonthly'] != false,
      monthlyDiscountPercent: _toDouble(json['monthlyDiscountPercent'], 25),
      isAvailable: json['isAvailable'] != false,
      occupiedNow: json['occupiedNow'] == true,
      activeBookingCount: _toInt(json['activeBookingCount']),
      pendingRequestsCount: _toInt(json['pendingRequestsCount']),
      totalBookingsCount: _toInt(json['totalBookingsCount']),
      revenue: _toDouble(json['revenue']),
      images: rawImages,
      ownerId: json['ownerId']?.toString() ?? '',
      ownerName: json['ownerName']?.toString() ?? 'Host',
      ownerPhone: json['ownerPhone']?.toString() ?? '',
      ownerAvatar: resolveAdminMediaUrl(json['ownerAvatar']?.toString()),
      createdAt: json['createdAt']?.toString() ?? '',
    );
  }
}

class AdminParkingBookingItem {
  final String id;
  final String slotId;
  final String slotTitle;
  final String slotAddress;
  final String ownerName;
  final String ownerPhone;
  final String customerId;
  final String customerName;
  final String customerPhone;
  final String? customerAvatar;
  final bool customerKycVerified;
  final String vehicleType;
  final String planType;
  final int durationHours;
  final double totalAmount;
  final String status;
  final String bookingDate;
  final String endAt;
  final String? vacatedAt;
  final String? vacatedBy;
  final String? rejectedReason;
  final String createdAt;

  AdminParkingBookingItem({
    required this.id,
    required this.slotId,
    required this.slotTitle,
    required this.slotAddress,
    required this.ownerName,
    required this.ownerPhone,
    required this.customerId,
    required this.customerName,
    required this.customerPhone,
    this.customerAvatar,
    required this.customerKycVerified,
    required this.vehicleType,
    required this.planType,
    required this.durationHours,
    required this.totalAmount,
    required this.status,
    required this.bookingDate,
    required this.endAt,
    this.vacatedAt,
    this.vacatedBy,
    this.rejectedReason,
    required this.createdAt,
  });

  factory AdminParkingBookingItem.fromJson(Map<String, dynamic> json) {
    return AdminParkingBookingItem(
      id: json['id']?.toString() ?? '',
      slotId: json['slotId']?.toString() ?? '',
      slotTitle: json['slotTitle']?.toString() ?? 'Parking Space',
      slotAddress: json['slotAddress']?.toString() ?? '',
      ownerName: json['ownerName']?.toString() ?? 'Host',
      ownerPhone: json['ownerPhone']?.toString() ?? '',
      customerId: json['customerId']?.toString() ?? '',
      customerName: json['customerName']?.toString() ?? 'Driver',
      customerPhone: json['customerPhone']?.toString() ?? '',
      customerAvatar: resolveAdminMediaUrl(json['customerAvatar']?.toString()),
      customerKycVerified: json['customerKycVerified'] == true,
      vehicleType: json['vehicleType']?.toString() ?? 'CAR',
      planType: json['planType']?.toString() ?? 'hourly',
      durationHours: _toInt(json['durationHours'], 1),
      totalAmount: _toDouble(json['totalAmount']),
      status: json['status']?.toString() ?? 'PENDING',
      bookingDate: json['bookingDate']?.toString() ?? '',
      endAt: json['endAt']?.toString() ?? '',
      vacatedAt: json['vacatedAt']?.toString(),
      vacatedBy: json['vacatedBy']?.toString(),
      rejectedReason: json['rejectedReason']?.toString(),
      createdAt: json['createdAt']?.toString() ?? '',
    );
  }
}



