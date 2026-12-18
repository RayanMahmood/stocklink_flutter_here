import 'stocklink_navigation.dart';
import 'profile_photo_button.dart';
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
              currentAccountPicture: const ProfilePhotoButton(radius: 30),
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
                    if (!compact && scaledLabel <= 16) ...[
                      const StockLinkIconTile(size: 34, iconSize: 26),
                      const SizedBox(width: 10),
                    ],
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
                        icon: const Icon(Icons.notifications_none_rounded),
                      ),
                    if (user != null) const ProfilePhotoButton(),
                    if (onLogout != null && !compact && scaledLabel <= 16)
                      IconButton(
                        tooltip: 'Sign out',
                        onPressed: () => _confirmLogout(context),
                        icon: const Icon(Icons.logout_rounded, size: 21),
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
                    colors: headerGradient,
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
                                  Icon(
                                    switch (role) {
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
                                    size: 19,
                                    color: const Color(0xFF93EADB),
                                  ),
                                  Text(role.shortTag,
                                      style: const TextStyle(
                                          color: Color(0xFFB8F1E7),
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 0.8)),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(title,
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineMedium
                                      ?.copyWith(
                                          color: Colors.white,
                                          fontSize: compact ? 22 : 26,
                                          height: 1.15)),
                              if (subtitle.isNotEmpty && subtitle != title) ...[
                                const SizedBox(height: 4),
                                Text(subtitle,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.copyWith(
                                            color: Colors.white, height: 1.4)),
                              ],
                            ],
                          ),
                        ),
                        if (constraints.maxWidth >=
                                282 * (scaledLabel / 12).clamp(1.0, 1.5) &&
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
                  child: Container(
                    decoration: AppTheme.cardDecoration(),
                    padding:
                        const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
                    child: LayoutBuilder(builder: (context, box) {
                      if (box.maxWidth < stats.length * scaledLabel * 7.4) {
                        return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (final (i, stat) in stats.indexed) ...[
                                if (i > 0)
                                  const Divider(
                                      height: 20, indent: 12, endIndent: 12),
                                stat,
                              ],
                            ]);
                      }
                      return IntrinsicHeight(
                        child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (final (i, stat) in stats.indexed) ...[
                                if (i > 0) const VerticalDivider(width: 1),
                                Expanded(child: stat),
                              ],
                            ]),
                      );
                    }),
                  ),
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
      bottomNavigationBar: StockLinkNavigation(
        index: selectedNavIndex,
        driver: role == UserRole.transporter,
        onSelected: onNavTap,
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
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppTheme.textMuted,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            value,
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: valueColor ?? AppTheme.navy,
            ),
          ),
        ],
      ),
    );
  }
}
