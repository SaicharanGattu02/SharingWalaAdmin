import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../../bloc/staff/staff_cubit.dart';
import '../../bloc/staff/staff_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../models/admin_models.dart';
import '../../widgets/confirmation_dialog.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/pagination_bar.dart';
import '../../widgets/responsive_layout.dart';
import '../../widgets/status_badge.dart';
import 'widgets/form_error_box.dart';
import 'widgets/staff_form_dialog.dart';

class StaffScreen extends StatefulWidget {
  const StaffScreen({super.key});

  @override
  State<StaffScreen> createState() => _StaffScreenState();
}

class _StaffScreenState extends State<StaffScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _busyStaffIds = ValueNotifier<Set<String>>(<String>{});

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    context.read<StaffCubit>().fetchStaffAndLogs();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _busyStaffIds.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveLayout.isMobile(context);

    return Scaffold(
      backgroundColor: AppColors.lightBg,
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Card(
              child: TabBar(
                controller: _tabController,
                labelColor: AppColors.textDark,
                unselectedLabelColor: AppColors.textMuted,
                indicatorColor: AppColors.primary,
                tabs: const [
                  Tab(text: 'Staff Accounts & Roles'),
                  Tab(text: 'Audit Activity Log Trail'),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: BlocBuilder<StaffCubit, StaffState>(
                builder: (context, state) {
                  if (state is StaffLoading) {
                    return const Center(child: CircularProgressIndicator(color: AppColors.primary));
                  }

                  if (state is StaffError) {
                    return EmptyState(
                      title: 'Error loading staff data',
                      message: state.message,
                      onRetry: () => context.read<StaffCubit>().fetchStaffAndLogs(),
                    );
                  }

                  if (state is StaffLoaded) {
                    return TabBarView(
                      controller: _tabController,
                      children: [
                        // Tab 1: Staff Users
                        _buildStaffList(state.staff, isMobile),

                        // Tab 2: Audit Logs Trail
                        _buildAuditLogsList(state, isMobile),
                      ],
                    );
                  }

                  return const SizedBox.shrink();
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _addStaff() async {
    final message = await StaffFormDialog.show(context);
    if (message != null && mounted) showResultSnack(context, true, message);
  }

  Future<void> _editStaff(AdminStaffItem s) async {
    final message = await StaffFormDialog.show(context, staff: s);
    if (message != null && mounted) showResultSnack(context, true, message);
  }

  Future<void> _toggleActive(AdminStaffItem s, bool makeActive) async {
    if (!makeActive) {
      final confirm = await showDialog<Map<String, dynamic>>(
        context: context,
        builder: (_) => ConfirmationDialog(
          title: 'Deactivate ${s.name}?',
          message: 'They will no longer be able to sign in to the admin portal. You can reactivate them any time.',
          confirmText: 'Deactivate',
          confirmColor: AppColors.error,
        ),
      );
      if (confirm == null || !mounted) return;
    }
    if (_busyStaffIds.value.contains(s.id)) return;
    _busyStaffIds.value = {..._busyStaffIds.value, s.id};
    final result = await context.read<StaffCubit>().updateStaff(s.id, {'isActive': makeActive});
    if (!mounted) return;
    _busyStaffIds.value = {..._busyStaffIds.value}..remove(s.id);
    showResultSnack(
      context,
      result.ok,
      result.ok ? '${s.name} is now ${makeActive ? 'active' : 'inactive'}' : result.message,
    );
  }

  Widget _buildStaffList(List<AdminStaffItem> staff, bool isMobile) {
    final header = Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '${staff.length} staff ${staff.length == 1 ? 'member' : 'members'}',
              style: AppTextStyles.subtitle,
            ),
          ),
          ElevatedButton.icon(
            onPressed: _addStaff,
            icon: const Icon(Icons.person_add_alt_1, size: 18),
            label: const Text('Add staff'),
          ),
        ],
      ),
    );

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () => context.read<StaffCubit>().fetchStaffAndLogs(),
      child: ValueListenableBuilder<Set<String>>(
        valueListenable: _busyStaffIds,
        builder: (context, busy, _) {
          return ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            itemCount: staff.isEmpty ? 2 : staff.length + 1,
            separatorBuilder: (_, i) => SizedBox(height: i == 0 ? 0 : 12),
            itemBuilder: (context, i) {
              if (i == 0) return header;
              if (staff.isEmpty) {
                return const EmptyState(
                  title: 'No staff yet',
                  message: 'Add your first team member with “Add staff”.',
                  icon: Icons.manage_accounts_outlined,
                );
              }
              final s = staff[i - 1];
              final isBusy = busy.contains(s.id);
              final identity = Row(
                children: [
                  CircleAvatar(
                    backgroundColor: s.isActive ? AppColors.primary : AppColors.lightBorder,
                    child: Text(
                      s.name.isNotEmpty ? s.name[0].toUpperCase() : 'S',
                      style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.textDark),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s.name, style: AppTextStyles.bodyBold, overflow: TextOverflow.ellipsis),
                        Text(s.email, style: AppTextStyles.caption, overflow: TextOverflow.ellipsis),
                      ],
                    ),
                  ),
                ],
              );
              final roles = Wrap(
                spacing: 6,
                runSpacing: 6,
                children: s.roles.isEmpty
                    ? [Text('No role', style: AppTextStyles.caption)]
                    : s.roles.map((r) => StatusBadge(status: r)).toList(),
              );
              final actions = Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(s.isActive ? 'Active' : 'Inactive', style: AppTextStyles.caption),
                  isBusy
                      ? const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 14),
                          child: SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
                          ),
                        )
                      : Switch(
                          value: s.isActive,
                          activeThumbColor: AppColors.primary,
                          onChanged: (v) => _toggleActive(s, v),
                        ),
                  IconButton(
                    tooltip: 'Edit',
                    icon: const Icon(Icons.edit_outlined, size: 20),
                    onPressed: isBusy ? null : () => _editStaff(s),
                  ),
                ],
              );
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: isMobile
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            identity,
                            const SizedBox(height: 10),
                            roles,
                            const SizedBox(height: 4),
                            Align(alignment: Alignment.centerRight, child: actions),
                          ],
                        )
                      : Row(
                          children: [
                            Expanded(flex: 3, child: identity),
                            const SizedBox(width: 12),
                            Expanded(flex: 2, child: roles),
                            const SizedBox(width: 12),
                            actions,
                          ],
                        ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildAuditLogsList(StaffLoaded state, bool isMobile) {
    final cubit = context.read<StaffCubit>();
    final logs = state.auditLogs;

    final footer = PagedFooter(
      info: state.logsPage,
      refreshing: state.logsRefreshing,
      error: state.logsError,
      itemLabel: 'log entries',
      onPageChanged: cubit.goToLogsPage,
      onLimitChanged: cubit.setLogsPageSize,
      onRetry: cubit.refreshLogs,
    );

    if (logs.isEmpty) {
      return Column(
        children: [
          const Expanded(
            child: EmptyState(
              title: 'No audit logs recorded',
              message: 'Activity logs will appear as admin actions occur.',
              icon: Icons.history_toggle_off_rounded,
            ),
          ),
          footer,
        ],
      );
    }

    return Column(
      children: [
        Expanded(
          child: Card(
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: RefreshIndicator(
              color: AppColors.primary,
              onRefresh: cubit.refreshLogs,
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 150),
                opacity: state.logsRefreshing ? 0.5 : 1,
                child: ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  itemCount: logs.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final l = logs[i];
                    return ListTile(
                      leading: const Icon(Icons.history, color: AppColors.primaryDark),
                      title: Text(_prettyAction(l.action), style: AppTextStyles.bodyBold),
                      subtitle: Text(
                        'By ${l.adminName} • ${_prettyAction(l.entityType)} #${l.entityId}${l.ipAddress != null && l.ipAddress!.isNotEmpty ? ' • IP ${l.ipAddress}' : ''}',
                        style: AppTextStyles.caption,
                      ),
                      trailing: Text(_formatLogTime(l.createdAt), style: AppTextStyles.caption),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
        footer,
      ],
    );
  }

  /// "RIDE_CANCELLED_BY_ADMIN" -> "Ride cancelled by admin".
  static String _prettyAction(String raw) {
    if (raw.isEmpty) return '—';
    final words = raw.replaceAll('_', ' ').toLowerCase();
    return words[0].toUpperCase() + words.substring(1);
  }

  static String _formatLogTime(String iso) {
    final dt = DateTime.tryParse(iso);
    if (dt == null) return iso.replaceFirst('T', ' ').split('.').first;
    return DateFormat('d MMM yyyy, h:mm a').format(dt.toLocal());
  }
}

