import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../bloc/auth/admin_auth_cubit.dart';
import '../../bloc/auth/admin_auth_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../widgets/responsive_layout.dart';
import 'admin_sidebar.dart';
import 'widgets/change_password_dialog.dart';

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
