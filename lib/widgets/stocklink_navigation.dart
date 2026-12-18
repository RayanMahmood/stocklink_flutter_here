import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

class StockLinkNavigation extends StatelessWidget {
  const StockLinkNavigation({
    super.key,
    required this.index,
    required this.onSelected,
    this.driver = false,
  });

  final int index;
  final ValueChanged<int>? onSelected;
  final bool driver;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final scale = MediaQuery.textScalerOf(context).scale(12);
    final short = size.height < 420 || scale > 16;
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppTheme.surface,
        border: Border(top: BorderSide(color: AppTheme.border)),
      ),
      child: NavigationBar(
        backgroundColor: Colors.transparent,
        height: short ? 56 : 72,
        labelBehavior: short
            ? NavigationDestinationLabelBehavior.alwaysHide
            : size.width < 360 || scale > 13
                ? NavigationDestinationLabelBehavior.onlyShowSelected
                : NavigationDestinationLabelBehavior.alwaysShow,
        selectedIndex: index,
        onDestinationSelected: onSelected,
        destinations: [
          NavigationDestination(
            icon: Icon(
                driver ? Icons.local_shipping_outlined : Icons.home_outlined),
            selectedIcon: Icon(
                driver ? Icons.local_shipping_rounded : Icons.home_rounded),
            label: driver ? 'Jobs' : 'Home',
          ),
          NavigationDestination(
            icon: Icon(driver ? Icons.map_outlined : Icons.grid_view_outlined),
            selectedIcon:
                Icon(driver ? Icons.map_rounded : Icons.grid_view_rounded),
            label: driver ? 'Route Map' : 'Catalog',
          ),
          const NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long_rounded),
            label: 'Orders',
          ),
          const NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
