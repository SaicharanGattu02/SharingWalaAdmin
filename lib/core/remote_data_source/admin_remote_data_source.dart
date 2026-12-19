import 'package:dio/dio.dart';
import '../../models/admin_models.dart';
import '../../models/admin_extra_models.dart';
import '../../models/admin_page.dart';
import '../../models/admin_rewards_models.dart';
import '../../models/homestay_admin_models.dart';
import '../../services/api_client.dart';
import '../api_config/admin_endpoints.dart';

abstract class AdminRemoteDataSource {
  Future<AdminLoginStepResult> login({required String email, required String password});
  Future<AdminAuthResponse> verifyOtp({required String tempToken, required String otp});
  Future<bool> resendOtp({required String tempToken});
  Future<DashboardStats> getDashboardStats();
  Future<AdminPage<AdminUserItem>> getUsers({String? search, String? status, String? role, int page = 1, int limit = 20});
  Future<bool> updateUserStatus(String userId, String status, {String? reason});
  Future<AdminPage<AdminDriverItem>> getDrivers({String? status, String? search, int page = 1, int limit = 20});
  Future<bool> verifyDriver(String driverId, String status, {String? reason});
  Future<AdminPage<AdminParkingKycItem>> getParkingKycs({String? status, String? search, int page = 1, int limit = 20});
  Future<bool> verifyParkingKyc(String kycId, String status, {String? reason});
  Future<AdminPage<AdminVehicleItem>> getVehicles({String? status, String? vehicleType, int page = 1, int limit = 20});
  Future<bool> verifyVehicle(String vehicleId, String status, {String? reason});
  Future<AdminPage<AdminRideItem>> getRides({String? status, String? search, int page = 1, int limit = 20});
  Future<AdminRideDetails> getRideDetails(String rideId);
  Future<bool> cancelRide(String rideId, String reason);
  Future<AdminPage<AdminReportItem>> getReports({String? status, int page = 1, int limit = 20});
  Future<bool> resolveReport(String reportId, String status, String adminNotes, {bool penalize = false, String penalty = 'NONE'});
  Future<AdminPage<AdminCommunityItem>> getCommunities({String? search, int page = 1, int limit = 20});
  Future<bool> createCommunity(Map<String, dynamic> data);
  Future<List<AdminPricingRuleItem>> getPricingRules();
  Future<bool> updatePricingRule(String id, Map<String, dynamic> data);
  Future<Map<String,dynamic>> getFestival();
  Future<void> saveFestival(Map<String,dynamic> data);
  Future<List<AdminBannerItem>> getBanners();
  Future<bool> createBanner(Map<String, dynamic> data);
  Future<bool> updateBanner(String id, Map<String, dynamic> data);
  Future<bool> deleteBanner(String id);
  Future<List<AdminStaffItem>> getStaff();
  Future<AdminPage<AdminAuditLogItem>> getAuditLogs({int page = 1, int limit = 30});

  // Stranger Section
  Future<StrangerStats> getStrangerStats();
  Future<List<StrangerTripItem>> getStrangerTrips();
  Future<bool> deleteStrangerTrip(String id);
  Future<List<StrangerMeetupItem>> getStrangerMeetups();
  Future<bool> deleteStrangerMeetup(String id);
  Future<List<StrangerPlanItem>> getStrangerPlans();
  Future<bool> deleteStrangerPlan(String id);
  Future<List<StrangerReelItem>> getStrangerReels();
  Future<bool> createStrangerReel(Map<String, dynamic> data);
  Future<bool> deleteStrangerReel(String id);

  // Emergency SOS & App Update
  Future<List<AdminSosIncidentItem>> getSosIncidents({String? status, String? search});
  Future<bool> updateSosStatus(String incidentId, String status, String adminNotes);
  Future<AppUpdateConfigModel?> getAppUpdateConfig();
  Future<bool> updateAppUpdateConfig(Map<String, dynamic> config);

  // --- Features below return ActionResult so the screen can show the
  // server's own message when something is rejected. ---

  // Account
  Future<ActionResult> changePassword(String currentPassword, String newPassword);
  Future<void> logoutOnServer();

  // Dashboard
  Future<DashboardCharts> getDashboardCharts();
  Future<DashboardActivity> getDashboardActivity();

  // Users
  Future<AdminUserDetails> getUserDetails(String userId);
  Future<ActionResult> updateUserDetails(String userId, Map<String, dynamic> data);
  Future<ActionResult> deleteUser(String userId);

  // Bookings
  Future<AdminBookingsPage> getBookings({String? status, String? search, int page = 1});
  Future<ActionResult> updateBookingStatus(String bookingId, String status, {String? adminNotes});

  // Staff & roles
  Future<List<AdminRoleItem>> getRoles();
  Future<ActionResult> createStaff(Map<String, dynamic> data);
  Future<ActionResult> updateStaff(String staffId, Map<String, dynamic> data);

  // Communities
  Future<ActionResult> updateCommunity(String id, Map<String, dynamic> data);
  Future<ActionResult> deleteCommunity(String id);

  // Pricing
  Future<ActionResult> createPricingRule(Map<String, dynamic> data);
  Future<ActionResult> deletePricingRule(String id);

  // Bikers Club
  Future<AdminBikerStats> getBikerStats();
  Future<List<AdminBikerTripItem>> getBikerTrips({String? search, String? status});
  Future<ActionResult> updateBikerTripStatus(String id, String status, {String? reason});
  Future<ActionResult> deleteBikerTrip(String id);

  // Parking Monitoring
  Future<AdminParkingStats> getParkingStats();
  Future<AdminPage<AdminParkingSlotItem>> getParkingSlots({
    int page = 1,
    int limit = 20,
    String? search,
    String? status,
  });
  Future<ActionResult> toggleParkingSlot(String id, bool isAvailable);
  Future<ActionResult> updateParkingSlot(String id, Map<String, dynamic> data);
  Future<ActionResult> deleteParkingSlot(String id);
  Future<AdminPage<AdminParkingBookingItem>> getParkingBookings({
    int page = 1,
    int limit = 20,
    String? search,
    String? status,
    String? slotId,
  });
  Future<ActionResult> updateParkingBookingStatus(String id, String status, {String? reason});

  // Driver Rewards (streaks, scratch cards, Wala Wallet payouts)
  Future<RewardsStats> getRewardsStats();
  Future<AdminPage<AdminWalletTx>> getRewardsRedemptions({String? status, String? search, int page = 1, int limit = 20});
  Future<ActionResult> processRewardsRedemption(String id, String status, {String? reference, String? note});
  Future<AdminPage<AdminDriverStreak>> getRewardsStreaks({String? search, int? minStreak, int page = 1, int limit = 20});
  Future<AdminPage<AdminScratchCard>> getRewardsScratchCards({String? status, String? search, int page = 1, int limit = 20});
  Future<AdminPage<AdminWalletTx>> getRewardsTransactions({String? type, String? search, int page = 1, int limit = 20});
  Future<AdminUserRewards> getUserRewards(String userId);
  Future<ActionResult> adjustRewardsCoins({required String userId, required int coins, required String reason});

  // HomelyStay moderation
  Future<HomeStayAdminStats> getHomeStayStats();
  Future<AdminPage<HomeStayAdminItem>> getHomeStays({int page = 1, int limit = 20, String? search, String? status});
  Future<ActionResult> setHomeStaySuspended(String id, bool isSuspended, {String? reason});
  Future<AdminPage<HomeStayAdminBooking>> getHomeStayBookings({
    int page = 1,
    int limit = 20,
    String? search,
    String? status,
    String? stayId,
  });
  Future<ActionResult> cancelHomeStayBooking(String id, String reason);
}

class AdminRemoteDataSourceImpl implements AdminRemoteDataSource {
  final Dio dio = ApiClient.dio;

  @override
  Future<AdminLoginStepResult> login({required String email, required String password}) async {
    final response = await dio.post(
      AdminEndpoints.login,
      data: {'email': email, 'password': password},
    );
    final data = response.data['data'] as Map<String, dynamic>;
    return AdminLoginStepResult.fromJson(data);
  }

  @override
  Future<AdminAuthResponse> verifyOtp({required String tempToken, required String otp}) async {
    final response = await dio.post(
      AdminEndpoints.verifyOtp,
      data: {'tempToken': tempToken, 'otp': otp},
    );
    final data = response.data['data'] as Map<String, dynamic>;
    return AdminAuthResponse.fromJson(data);
  }

  @override
  Future<bool> resendOtp({required String tempToken}) async {
    final response = await dio.post(
      AdminEndpoints.resendOtp,
      data: {'tempToken': tempToken},
    );
    return response.statusCode == 200;
  }

  @override
  Future<DashboardStats> getDashboardStats() async {
    final response = await dio.get(AdminEndpoints.dashboardStats);
    final data = response.data['data'] as Map<String, dynamic>;
    return DashboardStats.fromJson(data);
  }

  @override
  Future<AdminPage<AdminUserItem>> getUsers({String? search, String? status, String? role, int page = 1, int limit = 20}) async {
    final query = <String, dynamic>{'page': page, 'limit': limit};
    if (search != null && search.isNotEmpty) query['search'] = search;
    if (status != null && status.isNotEmpty) query['status'] = status;
    if (role != null && role.isNotEmpty) query['role'] = role;

    final response = await dio.get(AdminEndpoints.users, queryParameters: query);
    return AdminPage.fromData(response.data['data'], 'users', AdminUserItem.fromJson,
        requestedPage: page, requestedLimit: limit);
  }

  @override
  Future<bool> updateUserStatus(String userId, String status, {String? reason}) async {
    final response = await dio.patch(
      AdminEndpoints.updateUserStatus(userId),
      data: {'status': status, if (reason != null) 'reason': reason},
    );
    return response.statusCode == 200;
  }

  @override
  Future<AdminPage<AdminDriverItem>> getDrivers({String? status, String? search, int page = 1, int limit = 20}) async {
    final query = <String, dynamic>{'page': page, 'limit': limit};
    if (status != null && status.isNotEmpty) query['status'] = status;
    if (search != null && search.isNotEmpty) query['search'] = search;

    final response = await dio.get(AdminEndpoints.drivers, queryParameters: query);
    return AdminPage.fromData(response.data['data'], 'drivers', AdminDriverItem.fromJson,
        requestedPage: page, requestedLimit: limit);
  }

  @override
  Future<bool> verifyDriver(String driverId, String status, {String? reason}) async {
    final response = await dio.patch(
      AdminEndpoints.verifyDriver(driverId),
      data: {'status': status, if (reason != null) 'rejectionReason': reason},
    );
    return response.statusCode == 200;
  }

  @override
  Future<AdminPage<AdminParkingKycItem>> getParkingKycs({String? status, String? search, int page = 1, int limit = 20}) async {
    final query = <String, dynamic>{'page': page, 'limit': limit};
    if (status != null && status.isNotEmpty) query['status'] = status;
    if (search != null && search.isNotEmpty) query['search'] = search;

    final response = await dio.get(AdminEndpoints.parkingKyc, queryParameters: query);
    return AdminPage.fromData(
      response.data['data'],
      'kycs',
      AdminParkingKycItem.fromJson,
      requestedPage: page,
      requestedLimit: limit,
    );
  }

  @override
  Future<bool> verifyParkingKyc(String kycId, String status, {String? reason}) async {
    final response = await dio.patch(
      AdminEndpoints.verifyParkingKyc(kycId),
      data: {'status': status, if (reason != null) 'rejectionReason': reason},
    );
    return response.statusCode == 200;
  }

  @override
  Future<AdminPage<AdminVehicleItem>> getVehicles({String? status, String? vehicleType, int page = 1, int limit = 20}) async {
    final query = <String, dynamic>{'page': page, 'limit': limit};
    if (status != null && status.isNotEmpty) query['status'] = status;
    if (vehicleType != null && vehicleType.isNotEmpty) query['vehicleType'] = vehicleType;

    final response = await dio.get(AdminEndpoints.vehicles, queryParameters: query);
    return AdminPage.fromData(response.data['data'], 'vehicles', AdminVehicleItem.fromJson,
        requestedPage: page, requestedLimit: limit);
  }

  @override
  Future<bool> verifyVehicle(String vehicleId, String status, {String? reason}) async {
    final response = await dio.patch(
      AdminEndpoints.verifyVehicle(vehicleId),
      data: {'status': status, if (reason != null) 'rejectionReason': reason},
    );
    return response.statusCode == 200;
  }

  @override
  Future<AdminPage<AdminRideItem>> getRides({String? status, String? search, int page = 1, int limit = 20}) async {
    final query = <String, dynamic>{'page': page, 'limit': limit};
    if (status != null && status.isNotEmpty) query['status'] = status;
    if (search != null && search.isNotEmpty) query['search'] = search;

    final response = await dio.get(AdminEndpoints.rides, queryParameters: query);
    return AdminPage.fromData(
      response.data['data'],
      'rides',
      AdminRideItem.fromJson,
      requestedPage: page,
      requestedLimit: limit,
    );
  }

  @override
  Future<AdminRideDetails> getRideDetails(String rideId) async {
    final response = await dio.get(AdminEndpoints.rideDetails(rideId));
    final data = response.data['data'];
    if (data is! Map) throw Exception('Ride details are not available');
    return AdminRideDetails(Map<String, dynamic>.from(data));
  }

  @override
  Future<bool> cancelRide(String rideId, String reason) async {
    final response = await dio.post(
      AdminEndpoints.cancelRide(rideId),
      data: {'cancellationReason': reason},
    );
    return response.statusCode == 200;
  }

  @override
  Future<AdminPage<AdminReportItem>> getReports({String? status, int page = 1, int limit = 20}) async {
    final query = <String, dynamic>{'page': page, 'limit': limit};
    if (status != null && status.isNotEmpty) query['status'] = status;

    final response = await dio.get(AdminEndpoints.reports, queryParameters: query);
    return AdminPage.fromData(response.data['data'], 'reports', AdminReportItem.fromJson,
        requestedPage: page, requestedLimit: limit);
  }

  @override
  Future<bool> resolveReport(String reportId, String status, String adminNotes, {bool penalize = false, String penalty = 'NONE'}) async {
    final response = await dio.patch(
      AdminEndpoints.resolveReport(reportId),
      data: {
        'status': status,
        'adminNotes': adminNotes,
        'penalizeUser': penalize,
        'penalizeAction': penalty,
      },
    );
    return response.statusCode == 200;
  }

  @override
  Future<AdminPage<AdminCommunityItem>> getCommunities({String? search, int page = 1, int limit = 20}) async {
    final query = <String, dynamic>{'page': page, 'limit': limit};
    if (search != null && search.isNotEmpty) query['search'] = search;
    final response = await dio.get(AdminEndpoints.communities, queryParameters: query);
    return AdminPage.fromData(response.data['data'], 'communities', AdminCommunityItem.fromJson,
        requestedPage: page, requestedLimit: limit);
  }

  @override
  Future<bool> createCommunity(Map<String, dynamic> data) async {
    final response = await dio.post(AdminEndpoints.communities, data: data);
    return response.statusCode == 201 || response.statusCode == 200;
  }

  @override
  Future<List<AdminPricingRuleItem>> getPricingRules() async {
    final response = await dio.get(AdminEndpoints.pricingRules);
    final list = response.data['data'] as List<dynamic>? ?? [];
    return list.map((e) => AdminPricingRuleItem.fromJson(e as Map<String, dynamic>)).toList();
  }

  @override
  Future<bool> updatePricingRule(String id, Map<String, dynamic> data) async {
    final response = await dio.put(AdminEndpoints.pricingRuleDetails(id), data: data);
    return response.statusCode == 200;
  }

  @override
  Future<Map<String,dynamic>> getFestival() async {
    final response = await dio.get(AdminEndpoints.festival);
    return response.data['data'] as Map<String,dynamic>;
  }

  @override
  Future<void> saveFestival(Map<String,dynamic> data) async {
    await dio.put(AdminEndpoints.festival, data: data);
  }

  @override
  Future<List<AdminBannerItem>> getBanners() async {
    final response = await dio.get(AdminEndpoints.banners);
    final list = response.data['data'] as List<dynamic>? ?? [];
    return list.map((e) => AdminBannerItem.fromJson(e as Map<String, dynamic>)).toList();
  }

  @override
  Future<bool> createBanner(Map<String, dynamic> data) async {
    final response = await dio.post(AdminEndpoints.banners, data: data);
    return response.statusCode == 201 || response.statusCode == 200;
  }

  @override
  Future<bool> updateBanner(String id, Map<String, dynamic> data) async {
    final response = await dio.put(AdminEndpoints.bannerDetails(id), data: data);
    return response.statusCode == 200;
  }

  @override
  Future<bool> deleteBanner(String id) async {
    final response = await dio.delete(AdminEndpoints.bannerDetails(id));
    return response.statusCode == 200;
  }

  @override
  Future<List<AdminStaffItem>> getStaff() async {
    final response = await dio.get(AdminEndpoints.staff);
    final list = response.data['data'] as List<dynamic>? ?? [];
    return list.map((e) => AdminStaffItem.fromJson(e as Map<String, dynamic>)).toList();
  }

  @override
  Future<AdminPage<AdminAuditLogItem>> getAuditLogs({int page = 1, int limit = 30}) async {
    final response = await dio.get(AdminEndpoints.auditLogs, queryParameters: {'page': page, 'limit': limit});
    return AdminPage.fromData(response.data['data'], 'logs', AdminAuditLogItem.fromJson,
        requestedPage: page, requestedLimit: limit);
  }

  // ==============================================================================
  // STRANGER SECTION IMPLEMENTATION
  // ==============================================================================

  @override
  Future<StrangerStats> getStrangerStats() async {
    final response = await dio.get(AdminEndpoints.strangerStats);
    final data = response.data['data'] as Map<String, dynamic>;
    return StrangerStats.fromJson(data);
  }

  @override
  Future<List<StrangerTripItem>> getStrangerTrips() async {
    final response = await dio.get(AdminEndpoints.strangerTrips);
    final list = response.data['data'] as List<dynamic>? ?? [];
    return list.map((e) => StrangerTripItem.fromJson(e as Map<String, dynamic>)).toList();
  }

  @override
  Future<bool> deleteStrangerTrip(String id) async {
    final response = await dio.delete(AdminEndpoints.strangerTripDetails(id));
    return response.statusCode == 200;
  }

  @override
  Future<List<StrangerMeetupItem>> getStrangerMeetups() async {
    final response = await dio.get(AdminEndpoints.strangerMeetups);
    final list = response.data['data'] as List<dynamic>? ?? [];
    return list.map((e) => StrangerMeetupItem.fromJson(e as Map<String, dynamic>)).toList();
  }

  @override
  Future<bool> deleteStrangerMeetup(String id) async {
    final response = await dio.delete(AdminEndpoints.strangerMeetupDetails(id));
    return response.statusCode == 200;
  }

  @override
  Future<List<StrangerPlanItem>> getStrangerPlans() async {
    final response = await dio.get(AdminEndpoints.strangerPlans);
    final list = response.data['data'] as List<dynamic>? ?? [];
    return list.map((e) => StrangerPlanItem.fromJson(e as Map<String, dynamic>)).toList();
  }

  @override
  Future<bool> deleteStrangerPlan(String id) async {
    final response = await dio.delete(AdminEndpoints.strangerPlanDetails(id));
    return response.statusCode == 200;
  }

  @override
  Future<List<StrangerReelItem>> getStrangerReels() async {
    final response = await dio.get(AdminEndpoints.strangerReels);
    final list = response.data['data'] as List<dynamic>? ?? [];
    return list.map((e) => StrangerReelItem.fromJson(e as Map<String, dynamic>)).toList();
  }

  @override
  Future<bool> createStrangerReel(Map<String, dynamic> data) async {
    final response = await dio.post(AdminEndpoints.strangerReels, data: data);
    return response.statusCode == 200 || response.statusCode == 201;
  }

  @override
  Future<bool> deleteStrangerReel(String id) async {
    final response = await dio.delete(AdminEndpoints.strangerReelDetails(id));
    return response.statusCode == 200;
  }

  @override
  Future<List<AdminSosIncidentItem>> getSosIncidents({String? status, String? search}) async {
    final query = <String, dynamic>{};
    if (status != null && status.isNotEmpty) query['status'] = status;
    if (search != null && search.isNotEmpty) query['search'] = search;
    final response = await dio.get(AdminEndpoints.sos, queryParameters: query);
    final data = response.data['data'] as Map<String, dynamic>? ?? {};
    final list = data['incidents'] as List<dynamic>? ?? [];
    return list.map((e) => AdminSosIncidentItem.fromJson(e as Map<String, dynamic>)).toList();
  }

  @override
  Future<bool> updateSosStatus(String incidentId, String status, String adminNotes) async {
    final response = await dio.put(
      AdminEndpoints.updateSosStatus(incidentId),
      data: {
        'status': status,
        'adminNotes': adminNotes,
      },
    );
    return response.statusCode == 200;
  }

  @override
  Future<AppUpdateConfigModel?> getAppUpdateConfig() async {
    final response = await dio.get(AdminEndpoints.appConfig);
    final data = response.data['data'] as Map<String, dynamic>?;
    if (data != null) {
      final androidConfig = data['android'] as Map<String, dynamic>? ?? data;
      return AppUpdateConfigModel.fromJson(androidConfig);
    }
    return null;
  }

  @override
  Future<bool> updateAppUpdateConfig(Map<String, dynamic> config) async {
    final response = await dio.put(
      AdminEndpoints.appConfig,
      data: {
        'android': config,
        'ios': config,
      },
    );
    return response.statusCode == 200;
  }

  // ===========================================================================
  // ActionResult-based features
  // ===========================================================================

  /// Runs a write request and turns success / failure into an ActionResult
  /// carrying the server's message.
  Future<ActionResult> _act(Future<Response<dynamic>> Function() request, String successFallback) async {
    try {
      final res = await request();
      return ActionResult(true, ActionResult.messageFrom(res.data, successFallback));
    } catch (e) {
      return ActionResult.fromError(e);
    }
  }

  @override
  Future<ActionResult> changePassword(String currentPassword, String newPassword) => _act(
        () => dio.put(AdminEndpoints.changePassword, data: {
          'currentPassword': currentPassword,
          'newPassword': newPassword,
        }),
        'Password updated',
      );

  @override
  Future<void> logoutOnServer() async {
    try {
      await dio.post(AdminEndpoints.logout);
    } catch (_) {
      // Logging out locally must never be blocked by the network.
    }
  }

  @override
  Future<DashboardCharts> getDashboardCharts() async {
    final res = await dio.get(AdminEndpoints.dashboardCharts);
    return DashboardCharts.fromJson(Map<String, dynamic>.from(res.data['data'] as Map));
  }

  @override
  Future<DashboardActivity> getDashboardActivity() async {
    final res = await dio.get(AdminEndpoints.dashboardActivity);
    return DashboardActivity.fromJson(Map<String, dynamic>.from(res.data['data'] as Map));
  }

  @override
  Future<AdminUserDetails> getUserDetails(String userId) async {
    final res = await dio.get(AdminEndpoints.userDetails(userId));
    return AdminUserDetails(Map<String, dynamic>.from(res.data['data'] as Map));
  }

  @override
  Future<ActionResult> updateUserDetails(String userId, Map<String, dynamic> data) =>
      _act(() => dio.put(AdminEndpoints.userDetails(userId), data: data), 'User updated');

  @override
  Future<ActionResult> deleteUser(String userId) =>
      _act(() => dio.delete(AdminEndpoints.userDetails(userId)), 'User deleted');

  @override
  Future<AdminBookingsPage> getBookings({String? status, String? search, int page = 1}) async {
    final res = await dio.get(AdminEndpoints.bookings, queryParameters: {
      'page': page,
      'limit': 50,
      if (status != null && status.isNotEmpty) 'status': status,
      if (search != null && search.isNotEmpty) 'search': search,
    });
    final data = Map<String, dynamic>.from(res.data['data'] as Map);
    final pagination = data['pagination'] is Map ? Map<String, dynamic>.from(data['pagination']) : {};
    final list = (data['bookings'] as List? ?? [])
        .whereType<Map>()
        .map((e) => AdminBookingItem.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    int toInt(dynamic v, int d) => v is num ? v.toInt() : int.tryParse('$v') ?? d;
    return AdminBookingsPage(
      bookings: list,
      total: toInt(pagination['total'], list.length),
      page: toInt(pagination['page'], page),
      totalPages: toInt(pagination['totalPages'], 1),
    );
  }

  @override
  Future<ActionResult> updateBookingStatus(String bookingId, String status, {String? adminNotes}) => _act(
        () => dio.patch(AdminEndpoints.updateBookingStatus(bookingId), data: {
          'status': status,
          if (adminNotes != null && adminNotes.trim().isNotEmpty) 'adminNotes': adminNotes.trim(),
        }),
        'Booking updated',
      );

  @override
  Future<List<AdminRoleItem>> getRoles() async {
    final res = await dio.get(AdminEndpoints.roles);
    final data = res.data['data'];
    final roles = data is Map ? data['roles'] : data;
    return (roles as List? ?? [])
        .whereType<Map>()
        .map((e) => AdminRoleItem.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<ActionResult> createStaff(Map<String, dynamic> data) =>
      _act(() => dio.post(AdminEndpoints.staff, data: data), 'Staff member added');

  @override
  Future<ActionResult> updateStaff(String staffId, Map<String, dynamic> data) =>
      _act(() => dio.put(AdminEndpoints.staffDetails(staffId), data: data), 'Staff member updated');

  @override
  Future<ActionResult> updateCommunity(String id, Map<String, dynamic> data) =>
      _act(() => dio.put(AdminEndpoints.communityDetails(id), data: data), 'Community updated');

  @override
  Future<ActionResult> deleteCommunity(String id) =>
      _act(() => dio.delete(AdminEndpoints.communityDetails(id)), 'Community deleted');

  @override
  Future<ActionResult> createPricingRule(Map<String, dynamic> data) =>
      _act(() => dio.post(AdminEndpoints.pricingRules, data: data), 'Pricing rule added');

  @override
  Future<ActionResult> deletePricingRule(String id) =>
      _act(() => dio.delete(AdminEndpoints.pricingRuleDetails(id)), 'Pricing rule deleted');

  @override
  Future<AdminBikerStats> getBikerStats() async {
    final res = await dio.get(AdminEndpoints.bikerStats);
    return AdminBikerStats.fromJson(
      Map<String, dynamic>.from(res.data['data'] as Map? ?? {}),
    );
  }

  @override
  Future<List<AdminBikerTripItem>> getBikerTrips({String? search, String? status}) async {
    final query = <String, dynamic>{};
    if (search != null && search.trim().isNotEmpty) query['search'] = search.trim();
    if (status != null && status.trim().isNotEmpty && status != 'ALL') {
      query['status'] = status.trim();
    }
    final res = await dio.get(AdminEndpoints.bikerTrips, queryParameters: query);
    final list = res.data['data'] as List? ?? [];
    return list
        .whereType<Map>()
        .map((e) => AdminBikerTripItem.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<ActionResult> updateBikerTripStatus(String id, String status, {String? reason}) =>
      _act(
        () => dio.patch(AdminEndpoints.bikerTripStatus(id), data: {
          'status': status,
          if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
        }),
        'Bike trip status updated',
      );

  @override
  Future<ActionResult> deleteBikerTrip(String id) =>
      _act(() => dio.delete(AdminEndpoints.bikerTripDetails(id)), 'Bike trip removed');

  @override
  Future<AdminParkingStats> getParkingStats() async {
    final res = await dio.get(AdminEndpoints.parkingStats);
    return AdminParkingStats.fromJson(
      Map<String, dynamic>.from(res.data['data'] as Map? ?? {}),
    );
  }

  @override
  Future<AdminPage<AdminParkingSlotItem>> getParkingSlots({
    int page = 1,
    int limit = 20,
    String? search,
    String? status,
  }) async {
    final query = <String, dynamic>{'page': page, 'limit': limit};
    if (search != null && search.trim().isNotEmpty) query['search'] = search.trim();
    if (status != null && status.isNotEmpty && status != 'ALL') query['status'] = status;
    final res = await dio.get(AdminEndpoints.parkingSlots, queryParameters: query);
    return AdminPage.fromData(
      res.data['data'],
      'slots',
      AdminParkingSlotItem.fromJson,
      requestedPage: page,
      requestedLimit: limit,
    );
  }

  @override
  Future<ActionResult> toggleParkingSlot(String id, bool isAvailable) =>
      _act(
        () => dio.patch(
          AdminEndpoints.toggleParkingSlot(id),
          data: {'isAvailable': isAvailable},
        ),
        isAvailable ? 'Parking space enabled' : 'Parking space paused',
      );

  @override
  Future<AdminPage<AdminParkingBookingItem>> getParkingBookings({
    int page = 1,
    int limit = 20,
    String? search,
    String? status,
    String? slotId,
  }) async {
    final query = <String, dynamic>{'page': page, 'limit': limit};
    if (search != null && search.trim().isNotEmpty) query['search'] = search.trim();
    if (status != null && status.isNotEmpty && status != 'ALL') query['status'] = status;
    if (slotId != null && slotId.isNotEmpty) query['slotId'] = slotId;
    final res = await dio.get(AdminEndpoints.parkingBookings, queryParameters: query);
    return AdminPage.fromData(
      res.data['data'],
      'bookings',
      AdminParkingBookingItem.fromJson,
      requestedPage: page,
      requestedLimit: limit,
    );
  }

  @override
  Future<ActionResult> updateParkingSlot(String id, Map<String, dynamic> data) =>
      _act(
        () => dio.patch(AdminEndpoints.parkingSlotDetails(id), data: data),
        'Parking space updated successfully',
      );

  @override
  Future<ActionResult> deleteParkingSlot(String id) =>
      _act(
        () => dio.delete(AdminEndpoints.parkingSlotDetails(id)),
        'Parking space deleted',
      );

  @override
  Future<ActionResult> updateParkingBookingStatus(String id, String status, {String? reason}) =>
      _act(
        () => dio.patch(
          AdminEndpoints.updateParkingBookingStatus(id),
          data: {
            'status': status,
            if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
          },
        ),
        'Booking status updated',
      );

  // ---------------------------------------------------------------- Driver Rewards

  Map<String, dynamic> _pageQuery(int page, int limit, Map<String, Object?> extra) => {
        'page': page,
        'limit': limit,
        for (final e in extra.entries)
          if (e.value != null && '${e.value}'.isNotEmpty) e.key: e.value,
      };

  @override
  Future<RewardsStats> getRewardsStats() async {
    final res = await dio.get(AdminEndpoints.rewardsStats);
    return RewardsStats.fromJson(Map<String, dynamic>.from(res.data['data'] as Map));
  }

  @override
  Future<AdminPage<AdminWalletTx>> getRewardsRedemptions({String? status, String? search, int page = 1, int limit = 20}) async {
    final res = await dio.get(AdminEndpoints.rewardsRedemptions,
        queryParameters: _pageQuery(page, limit, {'status': status, 'search': search}));
    return AdminPage.fromData(res.data['data'], 'redemptions', AdminWalletTx.fromJson,
        requestedPage: page, requestedLimit: limit);
  }

  @override
  Future<ActionResult> processRewardsRedemption(String id, String status, {String? reference, String? note}) => _act(
        () => dio.patch(AdminEndpoints.rewardsRedemptionStatus(id), data: {
          'status': status,
          if (reference != null && reference.trim().isNotEmpty) 'reference': reference.trim(),
          if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
        }),
        'Payout updated',
      );

  @override
  Future<AdminPage<AdminDriverStreak>> getRewardsStreaks({String? search, int? minStreak, int page = 1, int limit = 20}) async {
    final res = await dio.get(AdminEndpoints.rewardsStreaks,
        queryParameters: _pageQuery(page, limit, {'search': search, 'minStreak': minStreak}));
    return AdminPage.fromData(res.data['data'], 'streaks', AdminDriverStreak.fromJson,
        requestedPage: page, requestedLimit: limit);
  }

  @override
  Future<AdminPage<AdminScratchCard>> getRewardsScratchCards({String? status, String? search, int page = 1, int limit = 20}) async {
    final res = await dio.get(AdminEndpoints.rewardsScratchCards,
        queryParameters: _pageQuery(page, limit, {'status': status, 'search': search}));
    return AdminPage.fromData(res.data['data'], 'scratchCards', AdminScratchCard.fromJson,
        requestedPage: page, requestedLimit: limit);
  }

  @override
  Future<AdminPage<AdminWalletTx>> getRewardsTransactions({String? type, String? search, int page = 1, int limit = 20}) async {
    final res = await dio.get(AdminEndpoints.rewardsTransactions,
        queryParameters: _pageQuery(page, limit, {'type': type, 'search': search}));
    return AdminPage.fromData(res.data['data'], 'transactions', AdminWalletTx.fromJson,
        requestedPage: page, requestedLimit: limit);
  }

  @override
  Future<AdminUserRewards> getUserRewards(String userId) async {
    final res = await dio.get(AdminEndpoints.rewardsUser(userId));
    return AdminUserRewards.fromJson(Map<String, dynamic>.from(res.data['data'] as Map));
  }

  @override
  Future<ActionResult> adjustRewardsCoins({required String userId, required int coins, required String reason}) => _act(
        () => dio.post(AdminEndpoints.rewardsAdjustments,
            data: {'userId': userId, 'coins': coins, 'reason': reason.trim()}),
        'Coins adjusted',
      );

  // ----------------- HomelyStay moderation -----------------
  @override
  Future<HomeStayAdminStats> getHomeStayStats() async {
    final res = await dio.get(AdminEndpoints.homeStayStats);
    return HomeStayAdminStats.fromJson(res.data['data']);
  }

  @override
  Future<AdminPage<HomeStayAdminItem>> getHomeStays({int page = 1, int limit = 20, String? search, String? status}) async {
    final query = <String, dynamic>{'page': page, 'limit': limit};
    if (search != null && search.trim().isNotEmpty) query['search'] = search.trim();
    if (status != null && status.isNotEmpty && status != 'ALL') query['status'] = status.toLowerCase();
    final res = await dio.get(AdminEndpoints.homeStays, queryParameters: query);
    return AdminPage.fromData(res.data['data'], 'stays', HomeStayAdminItem.fromJson,
        requestedPage: page, requestedLimit: limit);
  }

  @override
  Future<ActionResult> setHomeStaySuspended(String id, bool isSuspended, {String? reason}) => _act(
        () => dio.patch(AdminEndpoints.suspendHomeStay(id), data: {
          'isSuspended': isSuspended,
          if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
        }),
        isSuspended ? 'Stay suspended' : 'Stay restored',
      );

  @override
  Future<AdminPage<HomeStayAdminBooking>> getHomeStayBookings({
    int page = 1,
    int limit = 20,
    String? search,
    String? status,
    String? stayId,
  }) async {
    final query = <String, dynamic>{'page': page, 'limit': limit};
    if (search != null && search.trim().isNotEmpty) query['search'] = search.trim();
    if (status != null && status.isNotEmpty && status != 'ALL') query['status'] = status;
    if (stayId != null && stayId.isNotEmpty) query['stayId'] = stayId;
    final res = await dio.get(AdminEndpoints.homeStayBookings, queryParameters: query);
    return AdminPage.fromData(res.data['data'], 'bookings', HomeStayAdminBooking.fromJson,
        requestedPage: page, requestedLimit: limit);
  }

  @override
  Future<ActionResult> cancelHomeStayBooking(String id, String reason) => _act(
        () => dio.patch(AdminEndpoints.cancelHomeStayBooking(id), data: {'reason': reason.trim()}),
        'Booking cancelled',
      );
}
