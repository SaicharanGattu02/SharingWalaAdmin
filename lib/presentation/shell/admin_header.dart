import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;
import '../../bloc/auth/admin_auth_cubit.dart';
import '../../bloc/auth/admin_auth_state.dart';
import '../../core/api_config/admin_endpoints.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../services/admin_auth_service.dart';
import '../../services/api_client.dart';
import '../../widgets/responsive_layout.dart';
import 'admin_sidebar.dart';
import 'admin_search.dart';
import 'widgets/change_password_dialog.dart';
import 'package:sharingwalaadmin/widgets/view_revision.dart';

class AdminHeader extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final String currentRoute;
  final bool showMenuButton;
  final VoidCallback? onOpenDrawer;

  const AdminHeader({
    super.key,
    required this.title,
    this.currentRoute = '',
    this.showMenuButton = false,
    this.onOpenDrawer,
  });

  @override
  Size get preferredSize => const Size.fromHeight(68);

  /// "SUPER_ADMIN" -> "Super admin".
  static String _prettyRole(String role) {
    if (role.isEmpty) return 'Admin';
    final w = role.replaceAll('_', ' ').toLowerCase();
    return w[0].toUpperCase() + w.substring(1);
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveLayout.isMobile(context);
    final description = AdminSidebar.itemFor(currentRoute)?.description;

    return Container(
      height: 68,
      padding: EdgeInsets.symmetric(horizontal: isMobile ? 8 : 24),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: AppColors.lightBorder)),
      ),
      child: Row(
        children: [
          if (showMenuButton) ...[
            IconButton(
              tooltip: 'Menu',
              icon: const Icon(Icons.menu_rounded, color: AppColors.textDark),
              onPressed: onOpenDrawer,
            ),
            const SizedBox(width: 4),
          ],
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.h3.copyWith(fontSize: isMobile ? 16 : 18),
                ),
                if (description != null && !isMobile)
                  Text(
                    description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.caption,
                  ),
              ],
            ),
          ),
          IconButton(tooltip:'Find a page or task',onPressed:()=>AdminSearch.open(context),icon:const Icon(Icons.search_rounded)),
          const _AdminNotificationBell(),
          const SizedBox(width: 8),
          BlocBuilder<AdminAuthCubit, AdminAuthState>(
            builder: (context, state) {
              String name = 'Admin';
              String role = 'ADMIN';
              String email = '';
              if (state is AdminAuthAuthenticated) {
                name = state.admin.name.isNotEmpty ? state.admin.name : 'Admin';
                role = state.admin.roles.isNotEmpty ? state.admin.roles.first : 'ADMIN';
                email = state.admin.email;
              }
              final initial = name.isNotEmpty ? name[0].toUpperCase() : 'A';

              return PopupMenuButton<String>(
                tooltip: 'Account',
                offset: const Offset(0, 52),
                onSelected: (value) {
                  if (value == 'password') {
                    ChangePasswordDialog.show(context);
                  } else if (value == 'logout') {
                    _confirmAndLogout(context);
                  }
                },
                itemBuilder: (_) => [
                  PopupMenuItem<String>(
                    enabled: false,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name, style: AppTextStyles.bodyBold),
                        if (email.isNotEmpty) Text(email, style: AppTextStyles.caption),
                        const SizedBox(height: 4),
                        Text(_prettyRole(role), style: AppTextStyles.caption.copyWith(color: AppColors.primary)),
                      ],
                    ),
                  ),
                  const PopupMenuDivider(),
                  const PopupMenuItem<String>(
                    value: 'password',
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.key_rounded),
                      title: Text('Change password'),
                    ),
                  ),
                  const PopupMenuItem<String>(
                    value: 'logout',
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.logout_rounded, color: AppColors.error),
                      title: Text('Log out', style: TextStyle(color: AppColors.error)),
                    ),
                  ),
                ],
                child: Container(
                  padding: EdgeInsets.fromLTRB(4, 4, isMobile ? 4 : 10, 4),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: AppColors.lightBorder),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircleAvatar(
                        radius: 16,
                        backgroundColor: AppColors.primarySoft,
                        child: Text(initial,
                            style: const TextStyle(color: AppColors.primaryDark, fontWeight: FontWeight.w700, fontSize: 13)),
                      ),
                      if (!isMobile) ...[
                        const SizedBox(width: 10),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(name, style: AppTextStyles.bodyBold.copyWith(fontSize: 13)),
                            Text(_prettyRole(role), style: AppTextStyles.caption.copyWith(fontSize: 11)),
                          ],
                        ),
                        const SizedBox(width: 6),
                        const Icon(Icons.expand_more_rounded, size: 18, color: AppColors.textMuted),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _confirmAndLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        icon: const Icon(Icons.logout_rounded, color: AppColors.error),
        title: const Text('Log out?'),
        content: const Text('You will need your password and a verification code to sign in again.'),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error, foregroundColor: Colors.white),
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      await context.read<AdminAuthCubit>().logout();
      if (context.mounted) context.go('/login');
    }
  }
}

class _AdminNotificationBell extends StatefulWidget {
  const _AdminNotificationBell();

  @override
  State<_AdminNotificationBell> createState() => _AdminNotificationBellState();
}

class _AdminNotificationBellState extends State<_AdminNotificationBell> {
  final _viewRevision = ViewRevision();

  Timer? _timer;
  io.Socket? _socket;
  int _unreadCount = 0;
  List<Map<String, dynamic>> _items = const [];
  final Set<String> _seenIds = {};
  bool _initialLoaded = false;

  @override
  void initState() {
    super.initState();
    _fetchNotifications();
    _connectSocket();
    _timer = Timer.periodic(
      const Duration(seconds: 20),
      (_) => _fetchNotifications(),
    );
  }

  @override
  void dispose() {
    _viewRevision.dispose();
    _timer?.cancel();
    _socket?.clearListeners();
    _socket?.disconnect();
    _socket?.dispose();
    super.dispose();
  }

  Future<void> _connectSocket() async {
    try {
      final token = await AdminAuthService.getAccessToken();
      if (token == null || token.isEmpty || !mounted) return;
      final socketUrl = AdminEndpoints.baseUrl.replaceFirst(RegExp(r'/api/v1/admin/?$'), '');
      final socket = io.io(
        socketUrl,
        io.OptionBuilder()
            .setTransports(['websocket'])
            .setAuth({'token': token})
            .enableAutoConnect()
            .enableReconnection()
            .build(),
      );
      socket.on('admin:kyc_submitted', (data) {
        if (!mounted) return;
        final map = data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{};
        final isDriver = map['type']?.toString() == 'DRIVER_KYC';
        final who = map['userName']?.toString();
        final label = isDriver
            ? 'New Driver / Rider KYC Submitted'
            : 'New Parking KYC Submitted';
        _showLiveToast(
          title: who != null && who.isNotEmpty ? '$label ($who)' : label,
          route: isDriver ? '/drivers' : '/parking-kyc',
        );
        _fetchNotifications();
      });
      socket.on('admin:sos_alert', (data) {
        if (!mounted) return;
        final map = data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{};
        final who = map['userName']?.toString() ?? 'User';
        final addr = map['address']?.toString() ?? '';
        _showLiveToast(
          title: addr.isNotEmpty
              ? 'SOS Alert: $who near $addr'
              : 'SOS Alert triggered by $who',
          route: '/sos',
          isEmergency: true,
        );
        _fetchNotifications();
      });
      _socket = socket;
    } catch (_) {}
  }

  void _showLiveToast({
    required String title,
    required String route,
    bool isEmergency = false,
  }) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    messenger?.hideCurrentSnackBar();
    messenger?.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isEmergency ? AppColors.error : AppColors.textDark,
        duration: Duration(seconds: isEmergency ? 10 : 6),
        content: Row(
          children: [
            Icon(
              isEmergency
                  ? Icons.warning_amber_rounded
                  : Icons.notifications_active_rounded,
              color: isEmergency ? Colors.white : AppColors.brand,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                    fontWeight: FontWeight.w600, color: Colors.white),
              ),
            ),
          ],
        ),
        action: SnackBarAction(
          label: isEmergency ? 'Open SOS' : 'Review',
          textColor: isEmergency ? Colors.white : AppColors.brand,
          onPressed: () {
            if (mounted) context.go(route);
          },
        ),
      ),
    );
  }

  Future<void> _fetchNotifications() async {
    try {
      final res = await ApiClient.dio.get(AdminEndpoints.notifications);
      if (!mounted) return;
      final data = res.data is Map ? res.data['data'] : null;
      if (data is Map) {
        final rawItems = (data['items'] as List? ?? [])
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        final count = int.tryParse(data['unreadCount']?.toString() ?? '') ??
            rawItems.length;

        if (_initialLoaded) {
          for (final item in rawItems) {
            final id = item['id']?.toString() ?? '';
            if (id.isNotEmpty && !_seenIds.contains(id)) {
              final isSos = item['type']?.toString() == 'SOS_EMERGENCY';
              _showLiveToast(
                title: item['title']?.toString() ?? 'New Alert',
                route: item['route']?.toString() ?? '/drivers',
                isEmergency: isSos,
              );
              break;
            }
          }
        }
        _seenIds
          ..clear()
          ..addAll(rawItems.map((e) => e['id']?.toString() ?? '').where((e) => e.isNotEmpty));
        _initialLoaded = true;

        _viewRevision.update(() {
          _unreadCount = count;
          _items = rawItems;
        });
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: _viewRevision,
    builder: (context, _, _) => _buildContent(context),
  );

  Widget _buildContent(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: 'KYC & Admin Notifications',
      offset: const Offset(0, 48),
      onOpened: _fetchNotifications,
      onSelected: (route) {
        if (route.isNotEmpty) {
          context.go(route);
        }
      },
      itemBuilder: (_) {
        if (_items.isEmpty) {
          return [
            PopupMenuItem<String>(
              enabled: false,
              child: SizedBox(
                width: 280,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Row(
                    children: [
                      const Icon(Icons.check_circle_outline,
                          color: AppColors.success, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'No pending KYC notifications',
                          style: AppTextStyles.body,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ];
        }
        return [
          PopupMenuItem<String>(
            enabled: false,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Pending KYC Alerts', style: AppTextStyles.bodyBold),
                Text('$_unreadCount pending',
                    style: AppTextStyles.caption
                        .copyWith(color: AppColors.warning)),
              ],
            ),
          ),
          const PopupMenuDivider(),
          ..._items.take(8).map((item) {
            final type = item['type']?.toString() ?? '';
            final isSos = type == 'SOS_EMERGENCY';
            final isDriver = type == 'DRIVER_KYC';
            final route = item['route']?.toString() ??
                (isSos ? '/sos' : (isDriver ? '/drivers' : '/parking-kyc'));
            return PopupMenuItem<String>(
              value: route,
              child: SizedBox(
                width: 310,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Icon(
                        isSos
                            ? Icons.sos_rounded
                            : (isDriver
                                ? Icons.badge_outlined
                                : Icons.local_parking_rounded),
                        size: 18,
                        color: isSos
                            ? AppColors.error
                            : (isDriver ? AppColors.info : AppColors.warning),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item['title']?.toString() ?? 'KYC Pending',
                            style: AppTextStyles.bodyBold
                                .copyWith(fontSize: 13),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            item['subtitle']?.toString() ?? '',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.caption,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ];
      },
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.lightBg,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.lightBorder),
            ),
            child: Icon(
              _unreadCount > 0
                  ? Icons.notifications_active_rounded
                  : Icons.notifications_none_rounded,
              size: 20,
              color: _unreadCount > 0 ? AppColors.primary : AppColors.textDark,
            ),
          ),
          if (_unreadCount > 0)
            Positioned(
              top: -3,
              right: -3,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.error,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
                constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                child: Text(
                  _unreadCount > 99 ? '99+' : '$_unreadCount',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
