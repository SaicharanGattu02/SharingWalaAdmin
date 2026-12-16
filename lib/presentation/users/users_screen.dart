import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../bloc/users/users_cubit.dart';
import '../../bloc/users/users_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../models/admin_models.dart';
import '../../widgets/confirmation_dialog.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/list_toolbar.dart';
import '../../widgets/pagination_bar.dart';
import '../../widgets/responsive_layout.dart';
import '../../widgets/status_badge.dart';
import 'widgets/user_details_view.dart';
import 'package:sharingwalaadmin/widgets/view_revision.dart';

class UsersScreen extends StatefulWidget {
  const UsersScreen({super.key});

  @override
  State<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends State<UsersScreen> {
  final _viewRevision = ViewRevision();

  final _searchKey = GlobalKey<SearchFieldState>();
  String _search = '';
  String _selectedRole = 'ALL';
  String _selectedStatus = 'ALL';

  static const _roles = {'ALL': 'All', 'USER': 'Passengers', 'RIDER': 'Drivers'};
  static const _statuses = {'ALL': 'All', 'ACTIVE': 'Active', 'SUSPENDED': 'Suspended', 'BLOCKED': 'Blocked'};

  @override
  void initState() {
    super.initState();
    // Coming back to this page keeps the search and filters the admin had.
    final cubit = context.read<UsersCubit>();
    _search = cubit.search ?? '';
    _selectedRole = cubit.role ?? 'ALL';
    _selectedStatus = cubit.status ?? 'ALL';
    _applyFilter();
  }

  bool get _hasFilters => _search.isNotEmpty || _selectedRole != 'ALL' || _selectedStatus != 'ALL';

  void _applyFilter() {
    context.read<UsersCubit>().fetchUsers(
          search: _search,
          role: _selectedRole == 'ALL' ? null : _selectedRole,
          status: _selectedStatus == 'ALL' ? null : _selectedStatus,
        );
  }

  void _clearFilters() {
    _searchKey.currentState?.clear();
    _viewRevision.update(() {
      _search = '';
      _selectedRole = 'ALL';
      _selectedStatus = 'ALL';
    });
    _applyFilter();
  }

  static String _statusLabel(String s) => _statuses[s] ?? s;

  Future<void> _launchUrl(String url) async {
    final uri = Uri.parse(url);
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {}
  }

  Future<void> _handleStatusChange(AdminUserItem user, String newStatus) async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => ConfirmationDialog(
        title: newStatus == 'ACTIVE' ? 'Reactivate ${user.displayName}?' : '${_statusLabel(newStatus)} ${user.displayName}?',
        message: newStatus == 'ACTIVE'
            ? 'They will be able to sign in and use the app again.'
            : newStatus == 'BLOCKED'
                ? 'They will be signed out and blocked from the app until reactivated.'
                : 'They will be signed out and unable to use the app until reactivated.',
        confirmText: newStatus == 'ACTIVE' ? 'Reactivate' : _statusLabel(newStatus),
        confirmColor: newStatus == 'ACTIVE' ? AppColors.success : AppColors.error,
        requireReason: newStatus != 'ACTIVE',
        reasonHint: 'Reason for suspension or block...',
      ),
    );

    if (result != null && mounted) {
      final success = await context.read<UsersCubit>().updateUserStatus(
            user.id,
            newStatus,
            reason: result['reason'] as String?,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(success
                ? '${user.displayName} is now ${_statusLabel(newStatus).toLowerCase()}.'
                : 'Could not update the status. Please try again.'),
            backgroundColor: success ? AppColors.success : AppColors.error,
          ),
        );
      }
    }
  }

  void _showUserDetailsDialog(AdminUserItem user) {
    showUserDetails(
      context,
      user: user,
      cubit: context.read<UsersCubit>(),
      onStatusChange: (status) => _handleStatusChange(user, status),
      onLaunch: _launchUrl,
    );
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: _viewRevision,
    builder: (context, _, _) => _buildContent(context),
  );

  Widget _buildContent(BuildContext context) {
    final isMobile = ResponsiveLayout.isMobile(context);

    return Scaffold(
      backgroundColor: AppColors.lightBg,
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            BlocBuilder<UsersCubit, UsersState>(
              builder: (context, state) {
                final total = state is UsersLoaded ? state.pageInfo.total : null;
                final busy = state is UsersLoading || (state is UsersLoaded && state.refreshing);
                return ListToolbar(
                  title: 'Users',
                  subtitle: total == null
                      ? 'Everyone registered on SharingWala'
                      : '$total user${total == 1 ? '' : 's'}${_hasFilters ? ' match your filters' : ''} • click a row for full details',
                  search: SearchField(
                    key: _searchKey,
                    initialValue: _search,
                    hintText: 'Search name, phone, email or username',
                    onSearch: (q) {
                      _viewRevision.update(() => _search = q);
                      _applyFilter();
                    },
                  ),
                  actions: [RefreshAction(busy: busy, onPressed: () => context.read<UsersCubit>().refresh())],
                  filters: [
                    FilterSelect<String>(
                      label: 'Role',
                      icon: Icons.badge_outlined,
                      value: _selectedRole,
                      defaultValue: 'ALL',
                      options: _roles,
                      onChanged: (v) {
                        _viewRevision.update(() => _selectedRole = v);
                        _applyFilter();
                      },
                    ),
                    FilterSelect<String>(
                      label: 'Status',
                      icon: Icons.toggle_on_outlined,
                      value: _selectedStatus,
                      defaultValue: 'ALL',
                      options: _statuses,
                      onChanged: (v) {
                        _viewRevision.update(() => _selectedStatus = v);
                        _applyFilter();
                      },
                    ),
                  ],
                  showClear: _hasFilters,
                  onClear: _clearFilters,
                );
              },
            ),
            const SizedBox(height: 16),

            // Users List View
            Expanded(
              child: BlocBuilder<UsersCubit, UsersState>(
                builder: (context, state) {
                  if (state is UsersLoading) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (state is UsersError) {
                    return EmptyState(
                      title: 'Couldn\'t load users',
                      message: state.message,
                      icon: Icons.cloud_off_rounded,
                      onRetry: () => context.read<UsersCubit>().refresh(),
                    );
                  }

                  if (state is UsersLoaded) {
                    final users = state.users;
                    if (users.isEmpty) {
                      return _hasFilters
                          ? Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const EmptyState(
                                    title: 'No matching users',
                                    message: 'Nobody matches this search or filter. Check the spelling or try fewer filters.',
                                    icon: Icons.person_search_outlined,
                                  ),
                                  OutlinedButton.icon(
                                    onPressed: _clearFilters,
                                    icon: const Icon(Icons.filter_alt_off_outlined, size: 16),
                                    label: const Text('Clear filters'),
                                  ),
                                ],
                              ),
                            )
                          : const EmptyState(
                              title: 'No users yet',
                              message: 'People appear here as soon as they sign up in the app.',
                              icon: Icons.people_outline_rounded,
                            );
                    }

                    if (isMobile) {
                      return RefreshIndicator(
                        color: AppColors.primary,
                        onRefresh: () => context.read<UsersCubit>().refresh(),
                        child: ListView.separated(
                        physics: const AlwaysScrollableScrollPhysics(),
                        itemCount: users.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, index) => _buildMobileUserCard(users[index]),
                        ),
                      );
                    }

                    return RefreshIndicator(
                      onRefresh: () => context.read<UsersCubit>().refresh(),
                      child: Card(
                      margin: EdgeInsets.zero,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: AnimatedOpacity(
                        duration: const Duration(milliseconds: 150),
                        opacity: state.refreshing ? 0.55 : 1,
                        child: LayoutBuilder(
                        builder: (context, constraints) => SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: ConstrainedBox(
                            constraints: BoxConstraints(minWidth: constraints.maxWidth),
                            child: DataTable(
                              showCheckboxColumn: false,
                              columns: const [
                                DataColumn(label: Text('USER')),
                                DataColumn(label: Text('PHONE')),
                                DataColumn(label: Text('ROLE')),
                                DataColumn(label: Text('STATUS')),
                                DataColumn(label: Text('GENDER')),
                                DataColumn(label: Text('')),
                              ],
                              rows: users.map((u) {
                                return DataRow(
                                  onSelectChanged: (_) => _showUserDetailsDialog(u),
                                  cells: [
                                  DataCell(
                                    Row(
                                      children: [
                                        CircleAvatar(
                                          radius: 16,
                                          backgroundColor: AppColors.primarySoft,
                                          child: Text(
                                            u.displayName.isNotEmpty ? u.displayName[0].toUpperCase() : 'U',
                                            style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.primaryDark),
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            Text(u.displayName, style: AppTextStyles.bodyBold),
                                            Text(u.email ?? '@${u.username}', style: AppTextStyles.caption),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  DataCell(Text(u.phone, style: AppTextStyles.body)),
                                  DataCell(StatusBadge(status: u.isDriver ? 'DRIVER' : 'COMMUTER')),
                                  DataCell(StatusBadge(status: u.status)),
                                  DataCell(Text(_genderLabel(u.gender), style: AppTextStyles.caption)),
                                  DataCell(
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton(
                                          icon: const Icon(Icons.visibility_outlined, size: 20),
                                          tooltip: 'View details',
                                          onPressed: () => _showUserDetailsDialog(u),
                                        ),
                                        _statusMenu(u),
                                      ],
                                    ),
                                  ),
                                ]);
                              }).toList(),
                            ),
                          ),
                        ),
                        ),
                        ),
                        ),
                      ),
                      ),
                    );
                  }

                  return const SizedBox.shrink();
                },
              ),
            ),
            BlocBuilder<UsersCubit, UsersState>(
              builder: (context, state) {
                if (state is! UsersLoaded) return const SizedBox.shrink();
                final cubit = context.read<UsersCubit>();
                return PagedFooter(
                  info: state.pageInfo,
                  refreshing: state.refreshing,
                  error: state.refreshError,
                  itemLabel: 'users',
                  onPageChanged: cubit.goToPage,
                  onLimitChanged: cubit.setPageSize,
                  onRetry: cubit.refresh,
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  static String _genderLabel(String g) => switch (g) {
        'MALE' => 'Male',
        'FEMALE' => 'Female',
        'OTHER' => 'Other',
        _ => 'Not specified',
      };

  /// Account actions for a user; only shows the changes that make sense.
  Widget _statusMenu(AdminUserItem u) {
    PopupMenuItem<String> item(String value, IconData icon, String text, Color color) => PopupMenuItem(
          value: value,
          child: Row(children: [Icon(icon, size: 18, color: color), const SizedBox(width: 10), Text(text)]),
        );
    return PopupMenuButton<String>(
      tooltip: 'Account actions',
      icon: const Icon(Icons.more_vert_rounded, size: 20),
      onSelected: (val) => _handleStatusChange(u, val),
      itemBuilder: (context) => [
        if (u.status != 'ACTIVE') item('ACTIVE', Icons.check_circle_outline_rounded, 'Reactivate account', AppColors.success),
        if (u.status != 'SUSPENDED') item('SUSPENDED', Icons.pause_circle_outline_rounded, 'Suspend account', AppColors.warning),
        if (u.status != 'BLOCKED') item('BLOCKED', Icons.block_rounded, 'Block account', AppColors.error),
      ],
    );
  }

  Widget _buildMobileUserCard(AdminUserItem user) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
      onTap: () => _showUserDetailsDialog(user),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: AppColors.primarySoft,
                  child: Text(
                    user.displayName.isNotEmpty ? user.displayName[0].toUpperCase() : 'U',
                    style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.primaryDark),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(user.displayName, style: AppTextStyles.bodyBold),
                      Text(user.phone, style: AppTextStyles.caption),
                    ],
                  ),
                ),
                StatusBadge(status: user.status),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                StatusBadge(status: user.isDriver ? 'DRIVER' : 'COMMUTER'),
                const Spacer(),
                OutlinedButton.icon(
                  icon: const Icon(Icons.visibility_outlined, size: 16),
                  label: const Text('Details'),
                  onPressed: () => _showUserDetailsDialog(user),
                ),
                _statusMenu(user),
              ],
            ),
          ],
        ),
      ),
      ),
    );
  }

  @override
  void dispose() {
    _viewRevision.dispose();
    super.dispose();
  }
}
