import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../bloc/bikers/bikers_admin_cubit.dart';
import '../../bloc/bikers/bikers_admin_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../models/admin_models.dart';
import '../../widgets/confirmation_dialog.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/stat_card.dart';
import '../../widgets/status_badge.dart';

class BikersAdminScreen extends StatefulWidget {
  const BikersAdminScreen({super.key});

  @override
  State<BikersAdminScreen> createState() => _BikersAdminScreenState();
}

class _BikersAdminScreenState extends State<BikersAdminScreen> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;
  final _searchQuery = ValueNotifier<String>('');
  final _statusFilter = ValueNotifier<String>('ALL');

  static const _statusOptions = ['ALL', 'PUBLISHED', 'FULL', 'COMPLETED', 'CANCELLED'];

  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  void dispose() {
    _searchQuery.dispose();
    _statusFilter.dispose();
    _searchController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _reload() {
    context.read<BikersAdminCubit>().fetchBikersData(
          search: _searchQuery.value,
          status: _statusFilter.value,
        );
  }

  void _onSearchChanged(String val) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      _searchQuery.value = val.trim();
      _reload();
    });
  }

  Future<void> _toggleCancelTrip(AdminBikerTripItem trip) async {
    final isCancelled = trip.status == 'CANCELLED';
    final nextStatus = isCancelled ? 'PUBLISHED' : 'CANCELLED';
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => ConfirmationDialog(
        title: isCancelled ? 'Restore Bike Trip' : 'Cancel Bike Trip',
        message: isCancelled
            ? 'Re-publish "${trip.title}" (${trip.startLocationName} ➔ ${trip.endLocationName})?'
            : 'Cancel "${trip.title}" organized by ${trip.organizerName}?',
        confirmText: isCancelled ? 'Re-publish' : 'Cancel Trip',
        confirmColor: isCancelled ? AppColors.success : AppColors.error,
        requireReason: !isCancelled,
        reasonHint: 'Reason for cancellation...',
      ),
    );
    if (result == null || !mounted) return;
    final res = await context.read<BikersAdminCubit>().updateTripStatus(
          trip.id,
          nextStatus,
          reason: result['reason']?.toString(),
          currentSearch: _searchQuery.value,
          currentStatus: _statusFilter.value,
        );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(res.message),
        backgroundColor: res.ok ? AppColors.success : AppColors.error,
      ),
    );
  }

  Future<void> _deleteTrip(AdminBikerTripItem trip) async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => ConfirmationDialog(
        title: 'Delete Bike Trip',
        message: 'Permanently delete "${trip.title}" (${trip.startLocationName} ➔ ${trip.endLocationName})?',
        confirmText: 'Delete Trip',
        confirmColor: AppColors.error,
        requireReason: false,
      ),
    );
    if (result == null || !mounted) return;
    final res = await context.read<BikersAdminCubit>().deleteTrip(
          trip.id,
          currentSearch: _searchQuery.value,
          currentStatus: _statusFilter.value,
        );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(res.message),
        backgroundColor: res.ok ? AppColors.success : AppColors.error,
      ),
    );
  }

  void _showTripDetails(AdminBikerTripItem trip) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Container(
          padding: const EdgeInsets.all(24),
          constraints: const BoxConstraints(maxWidth: 520),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${trip.tripStyle} · ${trip.minEngineCc}cc+',
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 11),
                    ),
                  ),
                  StatusBadge(status: trip.status),
                ],
              ),
              const SizedBox(height: 14),
              Text(trip.title, style: AppTextStyles.h3),
              const SizedBox(height: 8),
              Text(
                '${trip.startLocationName} ➔ ${trip.endLocationName}',
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
              ),
              const SizedBox(height: 10),
              if (trip.description.isNotEmpty) ...[
                Text(
                  trip.description,
                  style: AppTextStyles.body.copyWith(fontSize: 13),
                ),
                const SizedBox(height: 12),
              ],
              const Divider(),
              const SizedBox(height: 10),
              Text('Organizer: ${trip.organizerName}', style: const TextStyle(fontWeight: FontWeight.bold)),
              if (trip.organizerPhone != null && trip.organizerPhone!.isNotEmpty)
                Text('Phone: ${trip.organizerPhone}', style: AppTextStyles.caption),
              const SizedBox(height: 6),
              Text(
                'Riders: ${trip.currentRiders}/${trip.maxRiders}  •  Pending Requests: ${trip.pendingRequestsCount}  •  Pace: ${trip.ridingPace}',
                style: AppTextStyles.caption,
              ),
              Text(
                'Helmet Mandatory: ${trip.helmetMandatory ? 'Yes' : 'No'}  •  Duration: ${trip.durationDays} day(s)',
                style: AppTextStyles.caption,
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
                  const SizedBox(width: 8),
                  OutlinedButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _toggleCancelTrip(trip);
                    },
                    child: Text(trip.status == 'CANCELLED' ? 'Re-publish' : 'Cancel Trip'),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.error,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () {
                      Navigator.pop(ctx);
                      _deleteTrip(trip);
                    },
                    icon: const Icon(Icons.delete_outline, size: 16),
                    label: const Text('Delete'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([_searchQuery, _statusFilter]),
    builder: (context, _) => _buildContent(context),
  );

  Widget _buildContent(BuildContext context) {
    return BlocBuilder<BikersAdminCubit, BikersAdminState>(
      builder: (context, state) {
        if (state is BikersAdminLoading || state is BikersAdminInitial) {
          return const Center(child: CircularProgressIndicator());
        }
        if (state is BikersAdminError) {
          return EmptyState(
            title: 'Could not load bike trips',
            message: state.message,
            icon: Icons.two_wheeler_rounded,
            onRetry: _reload,
          );
        }

        final loaded = state as BikersAdminLoaded;
        final stats = loaded.stats;
        final trips = loaded.trips;

        return RefreshIndicator(
          onRefresh: () async => _reload(),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              LayoutBuilder(
                builder: (_, constraints) {
                  final cols = constraints.maxWidth > 900 ? 4 : 2;
                  return GridView.count(
                    crossAxisCount: cols,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    childAspectRatio: 2.3,
                    children: [
                      StatCard(
                        title: 'Total Bike Trips',
                        value: '${stats.totalTrips}',
                        icon: Icons.two_wheeler_rounded,
                        iconColor: AppColors.primaryDark,
                      ),
                      StatCard(
                        title: 'Active Trips',
                        value: '${stats.activeTrips}',
                        icon: Icons.explore_rounded,
                        iconColor: AppColors.success,
                      ),
                      StatCard(
                        title: 'Confirmed Riders',
                        value: '${stats.confirmedRiders}',
                        icon: Icons.groups_rounded,
                        iconColor: AppColors.info,
                      ),
                      StatCard(
                        title: 'Pending Requests',
                        value: '${stats.pendingRequests}',
                        icon: Icons.pending_actions_rounded,
                        iconColor: AppColors.warning,
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SizedBox(
                    width: 320,
                    child: TextField(
                      controller: _searchController,
                      onChanged: _onSearchChanged,
                      decoration: InputDecoration(
                        hintText: 'Search bike trip, route, or organizer...',
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: _searchQuery.value.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear_rounded),
                                onPressed: () {
                                  _searchController.clear();
                                  _searchQuery.value = '';
                                  _reload();
                                },
                              )
                            : null,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      ),
                    ),
                  ),
                  ..._statusOptions.map((st) {
                    final active = _statusFilter.value == st;
                    return ChoiceChip(
                      label: Text(st),
                      selected: active,
                      onSelected: (_) {
                        _statusFilter.value = st;
                        _reload();
                      },
                    );
                  }),
                ],
              ),
              const SizedBox(height: 20),
              if (trips.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 40),
                  child: EmptyState(
                    title: 'No bike trips found',
                    message: 'Bike trips created by riders in the app will appear here for monitoring and moderation.',
                    icon: Icons.two_wheeler_rounded,
                  ),
                )
              else
                ...trips.map((trip) => Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                        leading: CircleAvatar(
                          backgroundColor: AppColors.primary.withValues(alpha: 0.16),
                          child: const Icon(Icons.two_wheeler_rounded, color: AppColors.primaryDark),
                        ),
                        title: Row(
                          children: [
                            Expanded(
                              child: Text(
                                trip.title,
                                style: const TextStyle(fontWeight: FontWeight.w800),
                              ),
                            ),
                            StatusBadge(status: trip.status),
                          ],
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            '${trip.startLocationName} ➔ ${trip.endLocationName}  •  Organizer: ${trip.organizerName}  •  ${trip.currentRiders}/${trip.maxRiders} riders  •  ${trip.minEngineCc}cc+  •  Pending: ${trip.pendingRequestsCount}',
                            style: AppTextStyles.caption,
                          ),
                        ),
                        trailing: Wrap(
                          spacing: 4,
                          children: [
                            IconButton(
                              tooltip: 'View Details',
                              icon: const Icon(Icons.visibility_outlined),
                              onPressed: () => _showTripDetails(trip),
                            ),
                            IconButton(
                              tooltip: trip.status == 'CANCELLED' ? 'Re-publish' : 'Cancel Trip',
                              icon: Icon(
                                trip.status == 'CANCELLED'
                                    ? Icons.restore_rounded
                                    : Icons.block_rounded,
                                color: trip.status == 'CANCELLED'
                                    ? AppColors.success
                                    : AppColors.warning,
                              ),
                              onPressed: () => _toggleCancelTrip(trip),
                            ),
                            IconButton(
                              tooltip: 'Delete Trip',
                              icon: const Icon(Icons.delete_outline, color: AppColors.error),
                              onPressed: () => _deleteTrip(trip),
                            ),
                          ],
                        ),
                        onTap: () => _showTripDetails(trip),
                      ),
                    )),
            ],
          ),
        );
      },
    );
  }
}
