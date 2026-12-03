import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../bloc/auth/admin_auth_cubit.dart';
import '../../bloc/auth/admin_auth_state.dart';
import '../../widgets/responsive_layout.dart';
import 'admin_header.dart';
import 'admin_sidebar.dart';

class AdminShell extends StatefulWidget {
  final Widget child;
  final String currentRoute;
  final String title;

  const AdminShell({
    super.key,
    required this.child,
    required this.currentRoute,
    required this.title,
  });

  /// Desktop sidebar collapsed / expanded; kept for the whole session so it
  /// doesn't reset on every page change.
  static final ValueNotifier<bool> sidebarCollapsed = ValueNotifier(false);

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  Widget build(BuildContext context) {
    final isDesktop = ResponsiveLayout.isDesktop(context);

    return BlocListener<AdminAuthCubit, AdminAuthState>(
      listener: (context, state) {
        if (state is AdminAuthUnauthenticated) {
          context.go('/login');
        }
      },
      child: Scaffold(
        key: _scaffoldKey,
        // Below desktop width the sidebar lives in a drawer opened from the
        // header's menu button (phones *and* tablets).
        drawer: isDesktop
            ? null
            : Drawer(
                width: 272,
                child: AdminSidebar(currentRoute: widget.currentRoute, inDrawer: true),
              ),
        body: Row(
          children: [
            if (isDesktop)
              ValueListenableBuilder<bool>(
                valueListenable: AdminShell.sidebarCollapsed,
                builder: (context, collapsed, _) => AdminSidebar(
                  currentRoute: widget.currentRoute,
                  isCollapsed: collapsed,
                  onToggleCollapse: () => AdminShell.sidebarCollapsed.value = !collapsed,
                ),
              ),
            Expanded(
              child: Column(
                children: [
                  AdminHeader(
                    title: widget.title,
                    currentRoute: widget.currentRoute,
                    showMenuButton: !isDesktop,
                    onOpenDrawer: () => _scaffoldKey.currentState?.openDrawer(),
                  ),
                  Expanded(child: widget.child),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
