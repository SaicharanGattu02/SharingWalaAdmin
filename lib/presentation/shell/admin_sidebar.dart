import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_colors.dart';

class AdminSidebarItem {
  final String title;
  final IconData icon;
  final IconData activeIcon;
  final String route;

  /// One line shown under the page title in the header.
  final String description;
  final bool danger;

  const AdminSidebarItem({
    required this.title,
    required this.icon,
    required this.activeIcon,
    required this.route,
    required this.description,
    this.danger = false,
  });
}

class AdminSidebarSection {
  final String label;
  final List<AdminSidebarItem> items;
  const AdminSidebarSection(this.label, this.items);
}

/// Dark navigation rail with grouped sections.
///
/// - The active page gets a soft highlight and an indigo marker, not a solid
///   colour block.
/// - Inside the mobile/tablet drawer, picking a page closes the drawer.
/// - On desktop it can collapse to icons only ([isCollapsed] / [onToggleCollapse]).
class AdminSidebar extends StatelessWidget {
  final String currentRoute;
  final bool isCollapsed;
  final VoidCallback? onToggleCollapse;

  /// True when shown inside a Drawer.
  final bool inDrawer;

  const AdminSidebar({
    super.key,
    required this.currentRoute,
    this.isCollapsed = false,
    this.onToggleCollapse,
    this.inDrawer = false,
  });

  static const List<AdminSidebarSection> sections = [
    AdminSidebarSection('OVERVIEW', [
      AdminSidebarItem(
        title: 'Dashboard',
        icon: Icons.space_dashboard_outlined,
        activeIcon: Icons.space_dashboard_rounded,
        route: '/dashboard',
        description: 'Platform health at a glance',
      ),
      AdminSidebarItem(
        title: 'Emergency SOS',
        icon: Icons.emergency_outlined,
        activeIcon: Icons.emergency_rounded,
        route: '/sos',
        description: 'Live safety incidents that need a response',
        danger: true,
      ),
    ]),
    AdminSidebarSection('PEOPLE', [
      AdminSidebarItem(
        title: 'Users',
        icon: Icons.people_outline_rounded,
        activeIcon: Icons.people_rounded,
        route: '/users',
        description: 'Search, review and manage member accounts',
      ),
      AdminSidebarItem(
        title: 'Driver Verification',
        icon: Icons.verified_user_outlined,
        activeIcon: Icons.verified_user_rounded,
        route: '/drivers',
        description: 'Review licences and approve drivers',
      ),
      AdminSidebarItem(
        title: 'Parking KYC',
        icon: Icons.badge_outlined,
        activeIcon: Icons.badge_rounded,
        route: '/parking-kyc',
        description: 'Verify Aadhaar photo, selfie & phone for parking',
      ),
      AdminSidebarItem(
        title: 'Vehicles',
        icon: Icons.directions_car_outlined,
        activeIcon: Icons.directions_car_rounded,
        route: '/vehicles',
        description: 'Verify vehicles and insurance documents',
      ),
    ]),
    AdminSidebarSection('OPERATIONS', [
      AdminSidebarItem(
        title: 'Rides & Trips',
        icon: Icons.alt_route_outlined,
        activeIcon: Icons.alt_route_rounded,
        route: '/rides',
        description: 'Every ride posted, with full details',
      ),
      AdminSidebarItem(
        title: 'Bookings',
        icon: Icons.confirmation_number_outlined,
        activeIcon: Icons.confirmation_number_rounded,
        route: '/bookings',
        description: 'Seat requests and their status',
      ),
      AdminSidebarItem(
        title: 'Communities',
        icon: Icons.corporate_fare_outlined,
        activeIcon: Icons.corporate_fare_rounded,
        route: '/communities',
        description: 'Office, campus and neighbourhood groups',
      ),
      AdminSidebarItem(
        title: 'Stranger Section',
        icon: Icons.explore_outlined,
        activeIcon: Icons.explore_rounded,
        route: '/stranger',
        description: 'Trips, meetups, plans and reels',
      ),
      AdminSidebarItem(
        title: 'Bikers Club',
        icon: Icons.two_wheeler_outlined,
        activeIcon: Icons.two_wheeler_rounded,
        route: '/bikers',
        description: 'Group bike trips, gear rules and rider moderation',
      ),
      AdminSidebarItem(
        title: 'Parking Spaces',
        icon: Icons.local_parking_outlined,
        activeIcon: Icons.local_parking_rounded,
        route: '/parking',
        description: 'Monitor listed parking spaces, live occupancy and bookings',
      ),
      AdminSidebarItem(
        title: 'HomelyStay',
        icon: Icons.cottage_outlined,
        activeIcon: Icons.cottage_rounded,
        route: '/homestays',
        description: 'Moderate homestay listings and guest bookings',
      ),
      AdminSidebarItem(
        title: 'Wala Rewards',
        icon: Icons.redeem_outlined,
        activeIcon: Icons.redeem_rounded,
        route: '/rewards',
        description: 'Driver streaks, scratch cards, wallets and payouts',
      ),
    ]),
    AdminSidebarSection('SAFETY', [
      AdminSidebarItem(
        title: 'Trust & Safety',
        icon: Icons.shield_outlined,
        activeIcon: Icons.shield_rounded,
        route: '/reports',
        description: 'User reports and app update controls',
      ),
    ]),
    AdminSidebarSection('SETTINGS', [
      AdminSidebarItem(
        title: 'Pricing Rules',
        icon: Icons.price_change_outlined,
        activeIcon: Icons.price_change_rounded,
        route: '/pricing',
        description: 'Per-km rates and contribution caps',
      ),
      AdminSidebarItem(
        title: 'Banners & themes',
        icon: Icons.view_carousel_outlined,
        activeIcon: Icons.view_carousel_rounded,
        route: '/banners',
        description: 'Manage promotions and festival themes',
      ),
      AdminSidebarItem(
        title: 'Staff & Audit Log',
        icon: Icons.manage_accounts_outlined,
        activeIcon: Icons.manage_accounts_rounded,
        route: '/staff',
        description: 'Admin accounts, roles and activity history',
      ),
    ]),
  ];

  /// The item for a route (used by the header for its subtitle).
  static AdminSidebarItem? itemFor(String route) {
    for (final s in sections) {
      for (final i in s.items) {
        if (route.startsWith(i.route)) return i;
      }
    }
    return null;
  }

  void _go(BuildContext context, AdminSidebarItem item, bool isActive) {
    if (inDrawer) Navigator.of(context).maybePop();
    if (!isActive) context.go(item.route);
  }

  @override
  Widget build(BuildContext context) {
    final collapsed = isCollapsed && !inDrawer;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      width: collapsed ? 76 : 256,
      color: AppColors.sidebarDark,
      child: SafeArea(
        right: false,
        child: Column(
          children: [
            _brand(collapsed),
            const Divider(height: 1, color: Color(0xFF1E293B)),
            Expanded(
              child: ListView(
                padding: EdgeInsets.symmetric(vertical: 12, horizontal: collapsed ? 10 : 12),
                children: [
                  for (final section in sections) ...[
                    if (!collapsed)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 14, 12, 6),
                        child: Text(
                          section.label,
                          style: const TextStyle(
                            color: Color(0xFF64748B),
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.1,
                          ),
                        ),
                      )
                    else
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: Divider(height: 1, color: Color(0xFF1E293B)),
                      ),
                    for (final item in section.items)
                      _NavTile(
                        item: item,
                        collapsed: collapsed,
                        isActive: currentRoute.startsWith(item.route),
                        onTap: () => _go(context, item, currentRoute.startsWith(item.route)),
                      ),
                  ],
                ],
              ),
            ),
            if (onToggleCollapse != null && !inDrawer) ...[
              const Divider(height: 1, color: Color(0xFF1E293B)),
              Padding(
                padding: const EdgeInsets.all(10),
                child: Tooltip(
                  message: collapsed ? 'Expand menu' : 'Collapse menu',
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: onToggleCollapse,
                    child: Container(
                      height: 40,
                      alignment: collapsed ? Alignment.center : Alignment.centerLeft,
                      padding: EdgeInsets.symmetric(horizontal: collapsed ? 0 : 12),
                      child: Row(
                        mainAxisSize: collapsed ? MainAxisSize.min : MainAxisSize.max,
                        children: [
                          Icon(
                            collapsed ? Icons.keyboard_double_arrow_right_rounded : Icons.keyboard_double_arrow_left_rounded,
                            color: const Color(0xFF94A3B8),
                            size: 20,
                          ),
                          if (!collapsed) ...[
                            const SizedBox(width: 12),
                            const Text('Collapse', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 13)),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _brand(bool collapsed) {
    final logo = ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Image.asset(
        'assets/images/app_logo.png',
        width: 36,
        height: 36,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) => Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(color: AppColors.brand, borderRadius: BorderRadius.circular(10)),
          child: const Icon(Icons.bolt_rounded, color: AppColors.textDark, size: 20),
        ),
      ),
    );

    return SizedBox(
      height: 72,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: collapsed ? 0 : 20),
        child: Row(
          mainAxisAlignment: collapsed ? MainAxisAlignment.center : MainAxisAlignment.start,
          children: [
            logo,
            if (!collapsed) ...[
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'SharingWala',
                      style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Admin Console',
                      style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11.5, fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _NavTile extends StatefulWidget {
  final AdminSidebarItem item;
  final bool collapsed;
  final bool isActive;
  final VoidCallback onTap;

  const _NavTile({required this.item, required this.collapsed, required this.isActive, required this.onTap});

  @override
  State<_NavTile> createState() => _NavTileState();
}

class _NavTileState extends State<_NavTile> {
  final _hover = ValueNotifier<bool>(false);

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: _hover,
    builder: (context, _, _) => _buildContent(context),
  );

  Widget _buildContent(BuildContext context) {
    final item = widget.item;
    final active = widget.isActive;
    final fg = active
        ? Colors.white
        : (item.danger ? const Color(0xFFF87171) : (_hover.value ? Colors.white : const Color(0xFFCBD5E1)));

    final tile = MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => _hover.value = true,
      onExit: (_) => _hover.value = false,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          margin: const EdgeInsets.symmetric(vertical: 2),
          height: 42,
          decoration: BoxDecoration(
            color: active
                ? AppColors.primary.withValues(alpha: 0.22)
                : (_hover.value ? const Color(0xFF1E293B) : Colors.transparent),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              // Active marker
              AnimatedContainer(
                duration: const Duration(milliseconds: 120),
                width: 3,
                height: active ? 20 : 0,
                decoration: BoxDecoration(
                  color: const Color(0xFF818CF8),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              Expanded(
                child: Row(
                  mainAxisAlignment: widget.collapsed ? MainAxisAlignment.center : MainAxisAlignment.start,
                  children: [
                    if (!widget.collapsed) const SizedBox(width: 10),
                    Icon(active ? item.activeIcon : item.icon, size: 20, color: fg),
                    if (!widget.collapsed) ...[
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: fg,
                            fontSize: 13.5,
                            fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (!widget.collapsed) const SizedBox(width: 3),
            ],
          ),
        ),
      ),
    );

    return widget.collapsed ? Tooltip(message: item.title, preferBelow: false, child: tile) : tile;
  }

  @override
  void dispose() {
    _hover.dispose();
    super.dispose();
  }
}
