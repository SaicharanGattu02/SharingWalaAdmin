class AdminEndpoints {
  // Base URLs
  static const String baseUrl = 'https://api.sharingwala.com/api/v1/admin';
  static const String login = '$baseUrl/auth/login';
  static const String verifyOtp = '$baseUrl/auth/verify-otp';
  static const String resendOtp = '$baseUrl/auth/resend-otp';
  static const String refresh = '$baseUrl/auth/refresh';
  static const String me = '$baseUrl/auth/me';
  static const String logout = '$baseUrl/auth/logout';
  static const String changePassword = '$baseUrl/auth/change-password';

  // Dashboard
  static const String dashboardStats = '$baseUrl/dashboard/stats';
  static const String dashboardCharts = '$baseUrl/dashboard/charts';
  static const String dashboardActivity = '$baseUrl/dashboard/recent-activity';

  // Users
  static const String users = '$baseUrl/users';
  static String userDetails(String id) => '$baseUrl/users/$id';
  static String updateUserStatus(String id) => '$baseUrl/users/$id/status';

  // Drivers & Documents
  static const String drivers = '$baseUrl/drivers';
  static String driverDetails(String id) => '$baseUrl/drivers/$id';
  static String verifyDriver(String id) => '$baseUrl/drivers/$id/verify';
  static String verifyDriverDoc(String id) => '$baseUrl/driver-documents/$id/verify';

  // Parking KYC
  static const String parkingKyc = '$baseUrl/parking-kyc';
  static String parkingKycDetails(String id) => '$baseUrl/parking-kyc/$id';
  static String verifyParkingKyc(String id) => '$baseUrl/parking-kyc/$id/verify';

  // Vehicles
  static const String vehicles = '$baseUrl/vehicles';
  static String vehicleDetails(String id) => '$baseUrl/vehicles/$id';
  static String verifyVehicle(String id) => '$baseUrl/vehicles/$id/verify';
  static String verifyVehicleInsurance(String id) => '$baseUrl/vehicle-insurances/$id/verify';

  // Rides & Trips
  static const String rides = '$baseUrl/rides';
  static String rideDetails(String id) => '$baseUrl/rides/$id';
  static String cancelRide(String id) => '$baseUrl/rides/$id/cancel';
  static const String trips = '$baseUrl/trips';

  // Bookings
  static const String bookings = '$baseUrl/bookings';
  static String bookingDetails(String id) => '$baseUrl/bookings/$id';
  static String updateBookingStatus(String id) => '$baseUrl/bookings/$id/status';

  // Reports (Trust & Safety)
  static const String reports = '$baseUrl/reports';
  static String reportDetails(String id) => '$baseUrl/reports/$id';
  static String resolveReport(String id) => '$baseUrl/reports/$id/resolve';

  // Communities
  static const String communities = '$baseUrl/communities';
  static String communityDetails(String id) => '$baseUrl/communities/$id';

  // Pricing Rules
  static const String pricingRules = '$baseUrl/pricing-rules';
  static String pricingRuleDetails(String id) => '$baseUrl/pricing-rules/$id';

  // Banners
  static const String festival = '$baseUrl/festival';
  static const String banners = '$baseUrl/banners';
  static String bannerDetails(String id) => '$baseUrl/banners/$id';

  // Staff & RBAC
  static const String staff = '$baseUrl/staff';
  static String staffDetails(String id) => '$baseUrl/staff/$id';
  static const String roles = '$baseUrl/roles';
  static const String auditLogs = '$baseUrl/audit-logs';

  // Stranger Mode (Trips, Meetups, Plans, Reels)
  static const String strangerStats = '$baseUrl/stranger/stats';
  static const String strangerTrips = '$baseUrl/stranger/trips';
  static String strangerTripDetails(String id) => '$baseUrl/stranger/trips/$id';
  static const String strangerMeetups = '$baseUrl/stranger/meetups';
  static String strangerMeetupDetails(String id) => '$baseUrl/stranger/meetups/$id';
  static const String strangerPlans = '$baseUrl/stranger/plans';
  static String strangerPlanDetails(String id) => '$baseUrl/stranger/plans/$id';
  static const String strangerReels = '$baseUrl/stranger/reels';
  static String strangerReelDetails(String id) => '$baseUrl/stranger/reels/$id';

  // Bikers Club (Bike Trips & Moderation)
  static const String bikerStats = '$baseUrl/bikers/stats';
  static const String bikerTrips = '$baseUrl/bikers/trips';
  static String bikerTripDetails(String id) => '$baseUrl/bikers/trips/$id';
  static String bikerTripStatus(String id) => '$baseUrl/bikers/trips/$id/status';

  // Driver Rewards (Streaks, Scratch Cards, Wala Wallet payouts)
  static const String rewardsStats = '$baseUrl/rewards/stats';
  static const String rewardsRedemptions = '$baseUrl/rewards/redemptions';
  static String rewardsRedemptionStatus(String id) => '$baseUrl/rewards/redemptions/$id/status';
  static const String rewardsStreaks = '$baseUrl/rewards/streaks';
  static const String rewardsScratchCards = '$baseUrl/rewards/scratch-cards';
  static const String rewardsTransactions = '$baseUrl/rewards/transactions';
  static String rewardsUser(String userId) => '$baseUrl/rewards/users/$userId';
  static const String rewardsAdjustments = '$baseUrl/rewards/adjustments';

  // HomelyStay (homestays) moderation
  static const String homeStayStats = '$baseUrl/homestays/stats';
  static const String homeStays = '$baseUrl/homestays';
  static String suspendHomeStay(String id) => '$baseUrl/homestays/$id/suspend';
  static const String homeStayBookings = '$baseUrl/homestays/bookings';
  static String cancelHomeStayBooking(String id) => '$baseUrl/homestays/bookings/$id/cancel';

  // Parking Spaces & Bookings Monitoring
  static const String parkingStats = '$baseUrl/parking/stats';
  static const String parkingSlots = '$baseUrl/parking/slots';
  static String parkingSlotDetails(String id) => '$baseUrl/parking/slots/$id';
  static String toggleParkingSlot(String id) => '$baseUrl/parking/slots/$id/availability';
  static const String parkingBookings = '$baseUrl/parking/bookings';
  static String updateParkingBookingStatus(String id) => '$baseUrl/parking/bookings/$id/status';

  // Admin Notifications (Pending KYC Alerts)
  static const String notifications = '$baseUrl/notifications';

  // Emergency SOS Monitoring
  static const String sos = '$baseUrl/sos';
  static String sosDetails(String id) => '$baseUrl/sos/$id';
  static String updateSosStatus(String id) => '$baseUrl/sos/$id/status';

  // Platform & App Update Config
  static const String appConfig = 'https://api.sharingwala.com/api/v1/common/config';

  // Trip Globe Catalog & Pricing Config
  static const String globeBaseUrl = 'https://api.sharingwala.com/api/v1/stranger/globe/admin';
  static const String globeAdminDestinations = '$globeBaseUrl/destinations';
  static String globeAdminDestinationById(String id) => '$globeBaseUrl/destinations/$id';
  static const String globeAdminPricingConfig = '$globeBaseUrl/pricing-config';
  static const String globeAdminExport = '$globeBaseUrl/export';
  static const String globeAdminImport = '$globeBaseUrl/import';
}

