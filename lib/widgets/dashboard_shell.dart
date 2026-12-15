import 'package:material_ui/material_ui.dart';
import 'responsive_layout.dart';
import '../screens/shared/conduct_reports_screen.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';
import '../models/models.dart';
import '../providers/session_provider.dart';
import 'demerit_status_card.dart';
import 'isometric_parcel.dart';
import 'stocklink_icon_tile.dart';

class DashboardShell extends StatelessWidget {
  final UserRole role;
  final String userName;
  final String title;
  final String subtitle;
  final List<Color>? headerGradient;
  final List<Widget> stats;
  final Widget body;
  final int selectedNavIndex;
  final Function(int)? onNavTap;
  final Function(String route)? onNavigate;
  final VoidCallback? onLogout;

  const DashboardShell({
    super.key,
    required this.role,
    required this.userName,
    required this.title,
    required this.subtitle,
    this.headerGradient,
    required this.stats,
    required this.body,
    this.selectedNavIndex = 0,
    this.onNavTap,
    this.onNavigate,
    this.onLogout,
  });

  void _confirmLogout(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: const Row(
            children: [
              Icon(Icons.logout_rounded, color: AppTheme.error, size: 24),
              SizedBox(width: 8),
              Text(
                'Confirm Logout',
                style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: AppTheme.navy),
              ),
            ],
          ),
          content: const Text(
            'Are you sure you want to logout from your business account?',
            style: TextStyle(fontSize: 13.5, color: AppTheme.navy),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                'No',
                style: TextStyle(
                    color: AppTheme.textMuted, fontWeight: FontWeight.w700),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.error,
                minimumSize: const Size(90, 40),
              ),
              onPressed: () {
                Navigator.pop(context); // Close dialog
                if (onLogout != null) {
                  onLogout!();
                }
              },
              child: const Text(
                'Yes',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
              ),
            ),
          ],
        );
      },
    );
  }

  List<BottomNavigationBarItem> _getBottomNavItems() {
    if (role == UserRole.company) {
      return const [
        BottomNavigationBarItem(
          icon: StockLinkIconTile(icon: Icons.storefront_rounded, size: 28),
          label: 'Home',
        ),
        BottomNavigationBarItem(
          icon: StockLinkIconTile(icon: Icons.grid_view_rounded, size: 28),
          label: 'Catalog',
        ),
        BottomNavigationBarItem(
          icon: StockLinkIconTile(icon: Icons.receipt_long_rounded, size: 28),
          label: 'Orders',
        ),
        BottomNavigationBarItem(
          icon: StockLinkIconTile(icon: Icons.person_rounded, size: 28),
          label: 'Profile',
        ),
      ];
    }

    if (role == UserRole.transporter) {
      return const [
        BottomNavigationBarItem(
          icon: StockLinkIconTile(icon: Icons.local_shipping_rounded, size: 28),
          label: 'Jobs',
        ),
        BottomNavigationBarItem(
          icon: StockLinkIconTile(icon: Icons.map_rounded, size: 28),
          label: 'Route Map',
        ),
        BottomNavigationBarItem(
          icon: StockLinkIconTile(icon: Icons.receipt_long_rounded, size: 28),
          label: 'Orders',
        ),
        BottomNavigationBarItem(
          icon: StockLinkIconTile(icon: Icons.person_rounded, size: 28),
          label: 'Profile',
        ),
      ];
    }

    return const [
      BottomNavigationBarItem(
        icon: StockLinkIconTile(icon: Icons.storefront_rounded, size: 28),
        label: 'Home',
      ),
      BottomNavigationBarItem(
        icon: StockLinkIconTile(icon: Icons.grid_view_rounded, size: 28),
        label: 'Catalog',
      ),
      BottomNavigationBarItem(
        icon: StockLinkIconTile(icon: Icons.receipt_long_rounded, size: 28),
        label: 'Orders',
      ),
      BottomNavigationBarItem(
        icon: StockLinkIconTile(icon: Icons.person_rounded, size: 28),
        label: 'Profile',
      ),
    ];
  }

  Widget _buildDrawer(BuildContext context) {
    return Drawer(
      backgroundColor: AppTheme.surface,
      child: SafeArea(
        child: Column(
          children: [
            // Drawer Header Profile Banner
            UserAccountsDrawerHeader(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppTheme.navy, AppTheme.blue],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              currentAccountPicture: CircleAvatar(
                backgroundColor: Colors.white,
                child: Text(
                  userName.isNotEmpty ? userName[0].toUpperCase() : 'U',
                  style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                      color: AppTheme.blue),
                ),
              ),
              accountName: Text(userName,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w800)),
              accountEmail: Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0x40FFFFFF),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      role.displayName,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
            ),

            // ROLE-SPECIFIC DRAWER MENU ITEMS
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  if (role == UserRole.company) ...[
                    // COMPANY DRAWER ITEMS
                    ListTile(
                      leading: const StockLinkIconTile(
                          icon: Icons.post_add_rounded, size: 36),
                      title: const Text('Publish New Product',
                          style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppTheme.navy)),
                      subtitle: const Text(
                          'Create hardware product for wholesalers',
                          style: TextStyle(fontSize: 11)),
                      onTap: () {
                        Navigator.pop(context);
                        onNavigate?.call('/publish-product-company');
                      },
                    ),
                    ListTile(
                      leading: const StockLinkIconTile(
                          icon: Icons.warehouse_rounded, size: 36),
                      title: const Text('Inventory & Stock Control',
                          style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppTheme.navy)),
                      subtitle: const Text('Update hardware stock counts',
                          style: TextStyle(fontSize: 11)),
                      onTap: () {
                        Navigator.pop(context);
                        onNavigate?.call('/inventory');
                      },
                    ),
                    ListTile(
                      leading: const StockLinkIconTile(
                          icon: Icons.receipt_long_rounded, size: 36),
                      title: const Text('Wholesale Sales History',
                          style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppTheme.navy)),
                      subtitle: const Text('Sales to verified wholesalers',
                          style: TextStyle(fontSize: 11)),
                      onTap: () {
                        Navigator.pop(context);
                        onNavigate?.call('/order-history');
                      },
                    ),
                    ListTile(
                      leading: const StockLinkIconTile(
                          icon: Icons.person_rounded, size: 36),
                      title: const Text('Company Profile & Settings',
                          style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppTheme.navy)),
                      onTap: () {
                        Navigator.pop(context);
                        onNavigate?.call('/edit-profile');
                      },
                    ),
                  ] else if (role == UserRole.wholesaler) ...[
                    // WHOLESALER DRAWER ITEMS
                    ListTile(
                      leading: const StockLinkIconTile(
                          icon: Icons.shopping_bag_rounded, size: 36),
                      title: const Text('Buy from Companies (Bulk)',
                          style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppTheme.navy)),
                      subtitle: const Text('Browse manufacturer direct catalog',
                          style: TextStyle(fontSize: 11)),
                      onTap: () {
                        Navigator.pop(context);
                        onNavigate?.call('/catalog');
                      },
                    ),
                    ListTile(
                      leading: const StockLinkIconTile(
                          icon: Icons.post_add_rounded, size: 36),
                      title: const Text('Publish Product for Retailers',
                          style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppTheme.navy)),
                      subtitle: const Text('Publish stock for shopkeepers',
                          style: TextStyle(fontSize: 11)),
                      onTap: () {
                        Navigator.pop(context);
                        onNavigate?.call('/publish-product-wholesaler');
                      },
                    ),
                    ListTile(
                      leading: const StockLinkIconTile(
                          icon: Icons.warehouse_rounded, size: 36),
                      title: const Text('Warehouse Inventory Stock',
                          style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppTheme.navy)),
                      onTap: () {
                        Navigator.pop(context);
                        onNavigate?.call('/inventory');
                      },
                    ),
                    ListTile(
                      leading: const StockLinkIconTile(
                          icon: Icons.bar_chart_rounded, size: 36),
                      title: const Text('Compare Manufacturer Prices',
                          style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppTheme.navy)),
                      onTap: () {
                        Navigator.pop(context);
                        onNavigate?.call('/compare');
                      },
                    ),
                    ListTile(
                      leading: const StockLinkIconTile(
                          icon: Icons.receipt_long_rounded, size: 36),
                      title: const Text('Purchase & Sales History',
                          style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppTheme.navy)),
                      onTap: () {
                        Navigator.pop(context);
                        onNavigate?.call('/order-history');
                      },
                    ),
                    ListTile(
                      leading: const StockLinkIconTile(
                          icon: Icons.person_rounded, size: 36),
                      title: const Text('Store / Warehouse Profile & Settings',
                          style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppTheme.navy)),
                      onTap: () {
                        Navigator.pop(context);
                        onNavigate?.call('/edit-profile');
                      },
                    ),
                  ] else if (role == UserRole.shopkeeper) ...[
                    // SHOPKEEPER DRAWER ITEMS
                    ListTile(
                      leading: const StockLinkIconTile(
                          icon: Icons.grid_view_rounded, size: 36),
                      title: const Text('Browse Wholesalers Catalog',
                          style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppTheme.navy)),
                      subtitle: const Text('Buy tech hardware from wholesalers',
                          style: TextStyle(fontSize: 11)),
                      onTap: () {
                        Navigator.pop(context);
                        onNavigate?.call('/catalog');
                      },
                    ),
                    ListTile(
                      leading: const StockLinkIconTile(
                          icon: Icons.bar_chart_rounded, size: 36),
                      title: const Text('Compare Wholesaler Prices',
                          style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppTheme.navy)),
                      onTap: () {
                        Navigator.pop(context);
                        onNavigate?.call('/compare');
                      },
                    ),
                    ListTile(
                      leading: const StockLinkIconTile(
                          icon: Icons.map_rounded, size: 36),
                      title: const Text('Track Active Deliveries',
                          style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppTheme.navy)),
                      onTap: () {
                        Navigator.pop(context);
                        onNavigate?.call('/map');
                      },
                    ),
                    ListTile(
                      leading: const StockLinkIconTile(
                          icon: Icons.receipt_long_rounded, size: 36),
                      title: const Text('My Purchase History',
                          style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppTheme.navy)),
                      onTap: () {
                        Navigator.pop(context);
                        onNavigate?.call('/order-history');
                      },
                    ),
                    ListTile(
                      leading: const StockLinkIconTile(
                          icon: Icons.person_rounded, size: 36),
                      title: const Text('Shop Profile & Settings',
                          style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppTheme.navy)),
                      onTap: () {
                        Navigator.pop(context);
                        onNavigate?.call('/edit-profile');
                      },
                    ),
                  ] else if (role == UserRole.transporter) ...[
                    // TRANSPORTER DRAWER ITEMS
                    ListTile(
                      leading: const StockLinkIconTile(
                          icon: Icons.map_rounded, size: 36),
                      title: const Text('GPS Route & Active Cargo Map',
                          style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppTheme.navy)),
                      onTap: () {
                        Navigator.pop(context);
                        onNavigate?.call('/map');
                      },
                    ),
                    ListTile(
                      leading: const StockLinkIconTile(
                          icon: Icons.receipt_long_rounded, size: 36),
                      title: const Text('Completed Deliveries History',
                          style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppTheme.navy)),
                      onTap: () {
                        Navigator.pop(context);
                        onNavigate?.call('/order-history');
                      },
                    ),
                    ListTile(
                      leading: const StockLinkIconTile(
                          icon: Icons.person_rounded, size: 36),
                      title: const Text('Driver Profile & Vehicle Settings',
                          style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppTheme.navy)),
                      onTap: () {
                        Navigator.pop(context);
                        onNavigate?.call('/edit-profile');
                      },
                    ),
                  ],
                ],
              ),
            ),
            const Divider(),

            if (onNavigate != null)
              ListTile(
                leading: const StockLinkIconTile(
                    icon: Icons.notifications_outlined, size: 36),
                title: const Text('Notifications'),
                onTap: () {
                  Navigator.pop(context);
                  onNavigate?.call('/notifications');
                },
              ),
            if (role != UserRole.admin)
              ListTile(
                leading: const StockLinkIconTile(
                    icon: Icons.shield_outlined, size: 36),
                title: const Text('Demerits and reports'),
                onTap: () {
                  Navigator.pop(context);
                  openDemeritAccount(context);
                },
              ),

            // Logout Drawer Button
            ListTile(
              leading:
                  const StockLinkIconTile(icon: Icons.logout_rounded, size: 36),
              title: const Text('Logout',
                  style: TextStyle(
                      fontWeight: FontWeight.w800, color: AppTheme.error)),
              onTap: () {
                Navigator.pop(context);
                _confirmLogout(context);
              },
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionProvider>();
    final user = session.profile;
    final size = MediaQuery.sizeOf(context);
    final compact = size.width < 360 || size.height < 420;
    final scaledLabel = MediaQuery.textScalerOf(context).scale(12);
    final gutter = phoneGutter(context);

    return Scaffold(
      drawer: _buildDrawer(context),
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: NestedScrollView(
          headerSliverBuilder: (context, _) => [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
                child: Row(
                  children: [
                    Builder(
                      builder: (context) => IconButton(
                        tooltip: 'Open menu',
                        onPressed: () => Scaffold.of(context).openDrawer(),
                        icon: const Icon(Icons.menu_rounded),
                      ),
                    ),
                    const StockLinkIconTile(size: 29, iconSize: 22),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text('StockLink',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleLarge),
                    ),
                    if (onNavigate != null)
                      IconButton(
                        tooltip: 'Notifications',
                        onPressed: () => onNavigate!('/notifications'),
                        icon: const StockLinkIconTile(
                            icon: Icons.notifications_rounded,
                            accent: Icons.circle,
                            size: 32),
                      ),
                    if (onLogout != null)
                      IconButton(
                        tooltip: 'Sign out',
                        onPressed: () => _confirmLogout(context),
                        icon: const StockLinkIconTile(
                            icon: Icons.logout_rounded, size: 30),
                      ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(gutter, 4, gutter, 0),
                child: Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(compact ? 14 : 22),
                  decoration: AppTheme.headerGradientDecoration(
                    colors: [
                      AppTheme.navy,
                      headerGradient?.firstOrNull ?? AppTheme.blue
                    ],
                  ),
                  child: LayoutBuilder(
                    builder: (context, constraints) => Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                spacing: 8,
                                runSpacing: 5,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  StockLinkIconTile(
                                    size: 31,
                                    icon: switch (role) {
                                      UserRole.company => Icons.factory_rounded,
                                      UserRole.wholesaler =>
                                        Icons.warehouse_rounded,
                                      UserRole.shopkeeper =>
                                        Icons.storefront_rounded,
                                      UserRole.transporter =>
                                        Icons.local_shipping_rounded,
                                      UserRole.admin =>
                                        Icons.admin_panel_settings_rounded,
                                    },
                                  ),
                                  Text(role.shortTag,
                                      style: const TextStyle(
                                          color: Colors.white70,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 0.8)),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(title,
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineMedium
                                      ?.copyWith(color: Colors.white)),
                              if (subtitle.isNotEmpty && subtitle != title) ...[
                                const SizedBox(height: 4),
                                Text(subtitle,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyLarge
                                        ?.copyWith(color: Colors.white)),
                              ],
                            ],
                          ),
                        ),
                        if (constraints.maxWidth >= 260 * (scaledLabel / 12).clamp(1.0, 1.5) &&
                            MediaQuery.textScalerOf(context).scale(16) <=
                                22) ...[
                          const SizedBox(width: 12),
                          const IsometricParcel(),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Stat Cards Row
            if (stats.isNotEmpty) ...[
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(gutter, 12, gutter, 0),
                  child: ResponsiveTiles(children: stats),
                ),
              ),
            ],

            // Live Demerit Points & Account Ban Warning Card for Penalized Accounts
            if (user != null && (user.demeritPoints > 0 || user.isBanned)) ...[
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(gutter, 12, gutter, 0),
                  child: DemeritStatusCard(user: user, compact: true),
                ),
              ),
            ],
          ],
          body: Padding(
            padding: EdgeInsets.all(gutter),
            child: body,
          ),
        ),
      ),

      // Modern Bottom Navigation Bar
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppTheme.surface,
          border: Border(top: BorderSide(color: AppTheme.border, width: 1)),
        ),
        child: NavigationBar(
          height: size.height < 420 ? 56 : null,
          labelBehavior: size.height < 420 || scaledLabel > 16
              ? NavigationDestinationLabelBehavior.alwaysHide
              : compact
                  ? NavigationDestinationLabelBehavior.onlyShowSelected
                  : NavigationDestinationLabelBehavior.alwaysShow,
          selectedIndex: selectedNavIndex,
          onDestinationSelected: onNavTap,
          destinations: [
            for (final item in _getBottomNavItems())
              NavigationDestination(icon: item.icon, label: item.label ?? '', tooltip: item.label),
          ],
        ),
      ),
    );
  }
}

// Reusable Stat Card Component
class StatCard extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const StatCard({
    super.key,
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: AppTheme.cardDecoration(borderRadius: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppTheme.textMuted,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: valueColor ?? AppTheme.navy,
            ),
          ),
        ],
      ),
    );
  }
}
