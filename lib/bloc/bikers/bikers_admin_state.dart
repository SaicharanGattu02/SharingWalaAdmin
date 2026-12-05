import '../../models/admin_models.dart';

abstract class BikersAdminState {}

class BikersAdminInitial extends BikersAdminState {}

class BikersAdminLoading extends BikersAdminState {}

class BikersAdminLoaded extends BikersAdminState {
  final AdminBikerStats stats;
  final List<AdminBikerTripItem> trips;

  BikersAdminLoaded({
    required this.stats,
    required this.trips,
  });
}

class BikersAdminError extends BikersAdminState {
  final String message;
  BikersAdminError(this.message);
}
