import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../bloc/communities/communities_cubit.dart';
import '../../bloc/communities/communities_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../models/admin_models.dart';
import '../../widgets/confirmation_dialog.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/pagination_bar.dart';
import '../../widgets/responsive_layout.dart';
import '../../widgets/status_badge.dart';
import '../staff/widgets/form_error_box.dart';
import 'widgets/community_form_dialog.dart';
import 'package:sharingwalaadmin/widgets/view_revision.dart';

class CommunitiesScreen extends StatefulWidget {
  const CommunitiesScreen({super.key});

  @override
  State<CommunitiesScreen> createState() => _CommunitiesScreenState();
}

class _CommunitiesScreenState extends State<CommunitiesScreen> {
  final _viewRevision = ViewRevision();

  /// Communities currently being deleted (shows a spinner on that card).
  final _deleting = ValueNotifier<Set<String>>(<String>{});
  final _searchController = TextEditingController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    final cubit = context.read<CommunitiesCubit>();
    _searchController.text = cubit.search ?? '';
    cubit.fetchCommunities(search: cubit.search);
  }

  @override
  void dispose() {
    _viewRevision.dispose();
    _debounce?.cancel();
    _searchController.dispose();
    _deleting.dispose();
    super.dispose();
  }

  void _search() {
    _debounce?.cancel();
    context.read<CommunitiesCubit>().fetchCommunities(search: _searchController.text);
  }

  void _onSearchChanged(String _) {
    _viewRevision.refresh(); // show / hide the clear button
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), _search);
  }

  Widget _searchField() => TextField(
        controller: _searchController,
        onChanged: _onSearchChanged,
        onSubmitted: (_) => _search(),
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          isDense: true,
          hintText: 'Search communities',
          prefixIcon: const Icon(Icons.search, size: 20),
          suffixIcon: _searchController.text.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Clear search',
                  icon: const Icon(Icons.close, size: 16),
                  onPressed: () {
                    _searchController.clear();
                    _viewRevision.refresh();
                    _search();
                  },
                ),
        ),
      );

  Future<void> _openForm({AdminCommunityItem? community}) async {
    final message = await CommunityFormDialog.show(context, community: community);
    if (message != null && mounted) showResultSnack(context, true, message);
  }

  Future<void> _delete(AdminCommunityItem c) async {
    final confirm = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => ConfirmationDialog(
        title: 'Delete “${c.name}”?',
        message: c.membersCount > 0
            ? 'Its ${c.membersCount} members will lose access to this community. This cannot be undone.'
            : 'This cannot be undone.',
        confirmText: 'Delete',
        confirmColor: AppColors.error,
      ),
    );
    if (confirm == null || !mounted) return;
    _deleting.value = {..._deleting.value, c.id};
    final result = await context.read<CommunitiesCubit>().deleteCommunity(c.id);
    if (!mounted) return;
    _deleting.value = {..._deleting.value}..remove(c.id);
    showResultSnack(context, result.ok, result.message);
  }

  String _typeLabel(String type) => CommunityFormDialog.types[type] ?? type;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: _viewRevision,
    builder: (context, _, _) => _buildContent(context),
  );

  Widget _buildContent(BuildContext context) {
    final isMobile = ResponsiveLayout.isMobile(context);
    final width = MediaQuery.sizeOf(context).width;
    final columns = isMobile ? 1 : (width < 1300 ? 2 : 3);

    return Scaffold(
      backgroundColor: AppColors.lightBg,
      body: Padding(
        padding: EdgeInsets.all(isMobile ? 16 : 24),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Communities', style: AppTextStyles.h3),
                      Text('Verified office, campus and neighbourhood groups', style: AppTextStyles.caption),
                    ],
                  ),
                ),
                if (!isMobile) ...[
                  SizedBox(width: 280, child: _searchField()),
                  const SizedBox(width: 12),
                ],
                ElevatedButton.icon(
                  onPressed: () => _openForm(),
                  icon: const Icon(Icons.add, size: 18),
                  label: Text(isMobile ? 'New' : 'New community'),
                ),
              ],
            ),
            if (isMobile) ...[
              const SizedBox(height: 12),
              _searchField(),
            ],
            const SizedBox(height: 16),
            Expanded(
              child: BlocBuilder<CommunitiesCubit, CommunitiesState>(
                builder: (context, state) {
                  if (state is CommunitiesLoading) {
                    return const Center(child: CircularProgressIndicator(color: AppColors.primary));
                  }

                  if (state is CommunitiesError) {
                    return EmptyState(
                      title: 'Could not load communities',
                      message: state.message,
                      onRetry: () => context.read<CommunitiesCubit>().refresh(),
                    );
                  }

                  if (state is CommunitiesLoaded) {
                    final list = state.communities;
                    return RefreshIndicator(
                      color: AppColors.primary,
                      onRefresh: () => context.read<CommunitiesCubit>().refresh(),
                      child: list.isEmpty
                          ? ListView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              children: [
                                (_searchController.text.trim().isNotEmpty)
                                    ? const EmptyState(
                                        title: 'No matching communities',
                                        message: 'No community matches this search. Try a different name.',
                                        icon: Icons.search_off_rounded,
                                      )
                                    : const EmptyState(
                                        title: 'No communities yet',
                                        message: 'Tap “New community” to create the first office, campus or neighbourhood group.',
                                        icon: Icons.corporate_fare_outlined,
                                      ),
                              ],
                            )
                          : ValueListenableBuilder<Set<String>>(
                              valueListenable: _deleting,
                              builder: (context, deleting, _) => GridView.builder(
                                physics: const AlwaysScrollableScrollPhysics(),
                                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: columns,
                                  crossAxisSpacing: 16,
                                  mainAxisSpacing: 16,
                                  mainAxisExtent: 220,
                                ),
                                itemCount: list.length,
                                itemBuilder: (context, i) =>
                                    _buildCard(list[i], deleting.contains(list[i].id)),
                              ),
                            ),
                    );
                  }

                  return const SizedBox.shrink();
                },
              ),
            ),
            BlocBuilder<CommunitiesCubit, CommunitiesState>(
              builder: (context, state) {
                if (state is! CommunitiesLoaded) return const SizedBox.shrink();
                final cubit = context.read<CommunitiesCubit>();
                return PagedFooter(
                  info: state.pageInfo,
                  refreshing: state.refreshing,
                  error: state.refreshError,
                  itemLabel: 'communities',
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

  Widget _buildCard(AdminCommunityItem c, bool isDeleting) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 12, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.business, color: AppColors.textDark, size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    c.name,
                    style: AppTextStyles.bodyBold.copyWith(fontSize: 15),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                StatusBadge(status: c.isActive ? 'ACTIVE' : 'INACTIVE'),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              (c.description ?? '').trim().isEmpty ? 'No description added.' : c.description!,
              style: AppTextStyles.caption,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            if ((c.domainRestriction ?? '').isNotEmpty) ...[
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(Icons.alternate_email, size: 14, color: AppColors.textMuted),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      c.domainRestriction!,
                      style: AppTextStyles.caption,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
            const Spacer(),
            Row(
              children: [
                Expanded(
                  child: Text(
                    _typeLabel(c.type),
                    style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.w600, color: AppColors.textDark),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.lightDivider,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '${c.membersCount} ${c.membersCount == 1 ? 'member' : 'members'}',
                    style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.bold, color: AppColors.textDark),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  onPressed: isDeleting ? null : () => _openForm(community: c),
                  icon: const Icon(Icons.edit_outlined, size: 16),
                  label: const Text('Edit'),
                ),
                isDeleting
                    ? const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16),
                        child: SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.error),
                        ),
                      )
                    : TextButton.icon(
                        style: TextButton.styleFrom(foregroundColor: AppColors.error),
                        onPressed: () => _delete(c),
                        icon: const Icon(Icons.delete_outline, size: 16),
                        label: const Text('Delete'),
                      ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
