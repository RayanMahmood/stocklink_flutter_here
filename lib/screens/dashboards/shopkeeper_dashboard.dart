import '../../widgets/order_insights.dart';
import 'package:material_ui/material_ui.dart';
import '../../widgets/stocklink_icon_tile.dart';
import '../shared/orders_screen.dart';
import 'package:provider/provider.dart';

import '../../models/models.dart';
import '../../providers/cart_provider.dart';
import '../../providers/session_provider.dart';
import '../../services/catalog_service.dart';
import '../../services/order_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/dashboard_shell.dart';
import '../../widgets/product_grid_card.dart';
import '../../widgets/responsive_layout.dart';
import '../shared/conduct_reports_screen.dart';

class ShopkeeperDashboard extends StatefulWidget {
  final Function(String route)? onNavigate;
  final Function(Product product)? onSelectProduct;
  final VoidCallback? onLogout;

  const ShopkeeperDashboard({
    super.key,
    this.onNavigate,
    this.onSelectProduct,
    this.onLogout,
  });

  @override
  State<ShopkeeperDashboard> createState() => _ShopkeeperDashboardState();
}

class _ShopkeeperDashboardState extends State<ShopkeeperDashboard> {
  final CatalogService _catalogService = CatalogService();
  final OrderService _orderService = OrderService();

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionProvider>();
    final cart = context.watch<CartProvider>();
    final profile = session.profile;
    final shopName = profile?.businessName.isNotEmpty == true
        ? profile!.businessName
        : (profile?.displayName.isNotEmpty == true
            ? profile!.displayName
            : 'Shopkeeper');

    return StreamBuilder<List<MarketOrder>>(
      stream: profile != null
          ? _orderService.watchOrdersForUser(profile)
          : const Stream.empty(),
      builder: (context, ordersSnapshot) {
        final orders = ordersSnapshot.data ?? [];
        final activeDeliveries = orders
            .where((o) => o.fulfillment == 'delivery' && (o.isDispatched || o.isConfirmed))
            .toList();

        final totalSpent = orders.fold<double>(
          0.0,
          (sum, o) => sum + (o.isDelivered ? o.total : 0.0),
        );

        return StreamBuilder<List<Product>>(
          stream: _catalogService.watchProducts(),
          builder: (context, productsSnapshot) {
            final products = productsSnapshot.data ?? [];

            return DashboardShell(
              role: UserRole.shopkeeper,
              userName: shopName,
              title: 'Welcome Back,',
              subtitle: shopName,
              headerGradient: const [AppTheme.purple, AppTheme.blue, AppTheme.cyan],
              onNavigate: widget.onNavigate,
              onLogout: widget.onLogout,
              stats: [
                StatCard(
                  label: 'Orders',
                  value: ordersSnapshot.hasError ? '--' : '${orders.length}',
                ),
                StatCard(
                  label: 'Active Deliveries',
                  value: ordersSnapshot.hasError ? '--' : '${activeDeliveries.length}',
                  valueColor: AppTheme.teal,
                ),
                StatCard(
                  label: 'Delivered Order Value',
                  value: ordersSnapshot.hasError
                      ? '--'
                      : 'Rs. ${totalSpent > 99999 ? "${(totalSpent / 1000).toStringAsFixed(0)}k" : totalSpent.toStringAsFixed(0)}',
                  valueColor: AppTheme.blue,
                ),
              ],
              selectedNavIndex: 0,
              onNavTap: (index) {
                if (widget.onNavigate == null) return;
                if (index == 1) widget.onNavigate!('/catalog');
                if (index == 2) widget.onNavigate!('/orders');
                if (index == 3) widget.onNavigate!('/profile');
              },
              body: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Demerits & Conduct Report Action Button
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () => openDemeritAccount(context),
                        icon: const Icon(Icons.shield_outlined, size: 18),
                        label: const Text('Demerits & Submitted Reports'),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Active Live Delivery Tracker Card
                    if (activeDeliveries.isNotEmpty) ...[
                      _buildActiveDeliveryBanner(activeDeliveries.first),
                      const SizedBox(height: 16),
                    ],

                    OrderOverview(uid: profile?.uid ?? '', purchases: ordersSnapshot, openOrders: (_) => widget.onNavigate?.call('/orders')),
                    const SizedBox(height: 16),
                    // Best Prices Compare & Save Promo Banner Card
                    _buildWholesalePromoBanner(),
                    const SizedBox(height: 18),

                    // Popular Categories Section
                    _buildSectionHeader(
                      'Popular Categories',
                      'View Catalog',
                      () => widget.onNavigate?.call('/catalog'),
                    ),
                    const SizedBox(height: 12),
                    _buildCategoriesRow(),
                    const SizedBox(height: 20),

                    // Featured Wholesale Products Section (Live Market)
                    _buildSectionHeader(
                      'Featured products',
                      'See All Marketplace',
                      () => widget.onNavigate?.call('/catalog'),
                    ),
                    const SizedBox(height: 12),
                    if (productsSnapshot.hasError)
                      _buildMessageCard(Icons.error_outline_rounded, 'Unable to load wholesale products.')
                    else if (productsSnapshot.connectionState == ConnectionState.waiting && products.isEmpty)
                      _buildMessageCard(Icons.hourglass_empty_rounded, 'Loading wholesale products...')
                    else if (products.isEmpty)
                      _buildMessageCard(
                        Icons.storefront_outlined,
                        'No wholesale products available in catalogue yet.',
                      )
                    else
                      Builder(
                        builder: (context) {
                          return GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: products.length > 4 ? 4 : products.length,
                            gridDelegate: ProductGridLayout(
                              textScaler: MediaQuery.textScalerOf(context),
                              spacing: 12,
                              baseHeight: 338,
                            ),
                            itemBuilder: (context, index) {
                              final product = products[index];
                              return ProductGridCard(
                                product: product,
                                onTap: () {
                                  if (widget.onSelectProduct != null) {
                                    widget.onSelectProduct!(product);
                                  } else {
                                    widget.onNavigate?.call('/catalog');
                                  }
                                },
                                onAddToCart: () {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Added ${product.title} to cart'),
                                      duration: const Duration(seconds: 1),
                                    ),
                                  );
                                },
                              );
                            },
                          );
                        },
                      ),
                    const SizedBox(height: 22),

                    // Recent Purchase Orders
                    _buildSectionHeader(
                      'Recent Orders & History',
                      'View All Orders',
                      () => widget.onNavigate?.call('/orders'),
                    ),
                    const SizedBox(height: 12),
                    if (ordersSnapshot.hasError)
                      _buildMessageCard(Icons.error_outline_rounded, 'Unable to load order history.')
                    else if (ordersSnapshot.connectionState == ConnectionState.waiting && orders.isEmpty)
                      _buildMessageCard(Icons.hourglass_empty_rounded, 'Loading order history...')
                    else if (orders.isEmpty)
                      _buildMessageCard(
                        Icons.receipt_long_outlined,
                        'No orders placed yet. Browse catalogue and place your first wholesale order!',
                      )
                    else
                      ...orders.take(3).map((order) => _buildRecentOrderTile(order)),
                    const SizedBox(height: 22),

                    // Retailer Operations Hub
                    _buildRetailerOperations(),
                    const SizedBox(height: 18),

                    // Quick Cart Preview Bar
                    _buildCartSummaryCard(cart),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildActiveDeliveryBanner(MarketOrder order) {
    final orderNumber = order.id.substring(0, order.id.length > 8 ? 8 : order.id.length).toUpperCase();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FDF4),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFF86EFAC), width: 1.5),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFDCFCE7),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.local_shipping_rounded, color: AppTheme.teal, size: 28),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppTheme.teal,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text(
                        'IN TRANSIT',
                        style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w900, color: Colors.white),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '#SL$orderNumber',
                      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: AppTheme.navy),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Delivering to: ${order.deliveryCity}',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.navy),
                ),
                const SizedBox(height: 2),
                Text(
                  'Supplier: ${order.sellerName.isNotEmpty ? order.sellerName : "Wholesaler"}',
                  style: const TextStyle(fontSize: 11, color: AppTheme.textMuted),
                ),
              ],
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.teal,
              minimumSize: const Size(84, 38),
              padding: const EdgeInsets.symmetric(horizontal: 10),
            ),
            onPressed: () => widget.onNavigate?.call('/map'),
            child: const Text('Track Map', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _buildWholesalePromoBanner() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.navy, AppTheme.teal],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppTheme.blue.withValues(alpha: 0.25),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Best Prices Wholesale',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white70),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Compare & Save More',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Colors.white),
                ),
                const SizedBox(height: 8),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppTheme.blue,
                    minimumSize: const Size(120, 36),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                  onPressed: () => widget.onNavigate?.call('/compare'),
                  child: const Text('Compare Prices ➔', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          const StockLinkIconTile(icon: Icons.shopping_cart_rounded, size: 54),
        ],
      ),
    );
  }

  Widget _buildCategoriesRow() {
    return Row(
      children: [
        _buildCategoryCard('Electronics', Icons.laptop_mac_rounded, AppTheme.blue),
        const SizedBox(width: 10),
        _buildCategoryCard('Hardware', Icons.build_rounded, AppTheme.teal),
        const SizedBox(width: 10),
        _buildCategoryCard('Building', Icons.home_rounded, AppTheme.purple),
      ],
    );
  }

  Widget _buildCategoryCard(String title, IconData icon, Color color) {
    return Expanded(
      child: InkWell(
        onTap: () => widget.onNavigate?.call('/catalog'),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          decoration: AppTheme.cardDecoration(),
          child: Column(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: StockLinkIconTile(icon: icon, size: 38),
              ),
              const SizedBox(height: 8),
              Text(
                title,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.navy),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRetailerOperations() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: AppTheme.cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Retailer Operations & Tools',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppTheme.navy,
            ),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: () => widget.onNavigate?.call('/catalog'),
            icon: const Text('🏪', style: TextStyle(fontSize: 18)),
            label: const Text('Browse Wholesale Catalogue'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => widget.onNavigate?.call('/compare'),
            icon: const Text('📊', style: TextStyle(fontSize: 18)),
            label: const Text('Compare Supplier Wholesale Prices'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => widget.onNavigate?.call('/map'),
            icon: const Text('🗺️', style: TextStyle(fontSize: 18)),
            label: const Text('Live Delivery Tracking Map'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => widget.onNavigate?.call('/orders'),
            icon: const Text('🚚', style: TextStyle(fontSize: 18)),
            label: const Text('My Purchase Orders & History'),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentOrderTile(MarketOrder order) {
    final orderNumber = order.id.substring(0, order.id.length > 8 ? 8 : order.id.length).toUpperCase();
    final isPending = order.isPending;
    final isDelivered = order.isDelivered;

    final Color statusColor = isPending ? AppTheme.warning : (isDelivered ? AppTheme.success : AppTheme.teal);
    final Color statusBg = isPending ? const Color(0xFFFEF3C7) : (isDelivered ? const Color(0xFFECFDF5) : const Color(0xFFCCFBF1));

    return InkWell(
      onTap: () => Navigator.of(context).push<void>(
        MaterialPageRoute(builder: (_) => OrdersScreen(initialOrder: order)),
      ),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        margin: const EdgeInsets.only(bottom: 9),
        padding: const EdgeInsets.all(13),
        decoration: AppTheme.cardDecoration(borderRadius: 16),
        child: Row(
          children: [
            Container(
              height: 42,
              width: 42,
              decoration: BoxDecoration(
                color: const Color(0xFFE7F4F1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.receipt_long_rounded, color: AppTheme.blue, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '#SL$orderNumber',
                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: AppTheme.navy),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    order.sellerName.isNotEmpty ? order.sellerName : 'Wholesale Supplier',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11.5, color: AppTheme.textMuted),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Rs. ${order.total.toStringAsFixed(0)}',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppTheme.blue),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(color: statusBg, borderRadius: BorderRadius.circular(8)),
              child: Text(
                order.trackingLabel,
                style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: statusColor),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCartSummaryCard(CartProvider cart) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppTheme.cardDecoration(
        color: const Color(0xFFE7F4F1),
        borderColor: const Color(0xFFB7DFD9),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Ready to checkout?',
                  style: TextStyle(fontWeight: FontWeight.w800, color: AppTheme.navy, fontSize: 14),
                ),
                Text(
                  cart.isEmpty
                      ? 'Your shopping cart is empty'
                      : '${cart.count} item(s) in cart (Rs. ${cart.subtotal.toStringAsFixed(0)})',
                  style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(100, 40),
            ),
            onPressed: () => widget.onNavigate?.call('/cart'),
            child: const Text('View Cart'),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, String actionLabel, VoidCallback onTap) {
    return OverflowBar(
      alignment: MainAxisAlignment.spaceBetween,
      spacing: 8,
      overflowSpacing: 6,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppTheme.navy),
        ),
        GestureDetector(
          onTap: onTap,
          child: Text(
            '$actionLabel >',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.blue),
          ),
        ),
      ],
    );
  }

  Widget _buildMessageCard(IconData icon, String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: AppTheme.cardDecoration(borderRadius: 16),
      child: Row(
        children: [
          Icon(icon, color: AppTheme.textMuted, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(fontSize: 13, color: AppTheme.textMuted, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}
