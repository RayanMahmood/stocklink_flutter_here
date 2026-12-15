import 'package:material_ui/material_ui.dart';
import '../../widgets/stocklink_icon_tile.dart';
import '../shared/orders_screen.dart';
import 'package:provider/provider.dart';

import '../../models/models.dart';
import '../../providers/session_provider.dart';
import '../../services/catalog_service.dart';
import '../../services/order_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/dashboard_shell.dart';
import '../../widgets/product_grid_card.dart';
import '../../widgets/responsive_layout.dart';
import '../shared/conduct_reports_screen.dart';

class WholesalerDashboard extends StatefulWidget {
  final Function(String route)? onNavigate;
  final Function(Product product)? onSelectProduct;
  final VoidCallback? onLogout;

  const WholesalerDashboard({
    super.key,
    this.onNavigate,
    this.onSelectProduct,
    this.onLogout,
  });

  @override
  State<WholesalerDashboard> createState() => _WholesalerDashboardState();
}

class _WholesalerDashboardState extends State<WholesalerDashboard> {
  final CatalogService _catalogService = CatalogService();
  final OrderService _orderService = OrderService();

  void _removeProduct(String id, String name) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Delete Product Listing',
          style: TextStyle(fontWeight: FontWeight.w900, color: AppTheme.navy),
        ),
        content: Text(
          'Are you sure you want to remove "$name" from your wholesale inventory?',
          style: const TextStyle(fontSize: 13.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: AppTheme.textMuted)),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await _catalogService.deleteProduct(id);
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Removed "$name" from listing.')),
                );
              } catch (e) {
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Could not delete product: $e'),
                    backgroundColor: AppTheme.error,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.error,
              foregroundColor: Colors.white,
              minimumSize: const Size(90, 40),
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionProvider>();
    final profile = session.profile;
    final wholesalerName = profile?.businessName.isNotEmpty == true
        ? profile!.businessName
        : (profile?.displayName.isNotEmpty == true
            ? profile!.displayName
            : 'Wholesale Depot');

    final wholesalerUid = profile?.uid ?? '';

    return StreamBuilder<List<Product>>(
      stream: _catalogService.watchSellerProducts(wholesalerUid),
      builder: (context, sellerProductsSnapshot) {
        final sellerProducts = sellerProductsSnapshot.data ?? [];
        final lowStockItems = sellerProducts.where((p) => p.stockCount < 30).toList();

        return StreamBuilder<List<MarketOrder>>(
          stream: profile != null
              ? _orderService.watchOrdersForUser(profile)
              : const Stream.empty(),
          builder: (context, salesOrdersSnapshot) {
            final salesOrders = salesOrdersSnapshot.data ?? [];

            return StreamBuilder<List<MarketOrder>>(
              stream: wholesalerUid.isNotEmpty
                  ? _orderService.watchPurchaseOrders(wholesalerUid)
                  : const Stream.empty(),
              builder: (context, purchaseOrdersSnapshot) {
                final purchaseOrders = purchaseOrdersSnapshot.data ?? [];

                final totalSalesRevenue = salesOrders.fold<double>(
                  0.0,
                  (sum, order) => sum + (order.isDelivered ? order.subtotal : 0.0),
                );

                return DashboardShell(
                  role: UserRole.wholesaler,
                  userName: wholesalerName,
                  title: 'Welcome Back,',
                  subtitle: wholesalerName,
                  headerGradient: const [AppTheme.navy, AppTheme.blue, AppTheme.teal],
                  onNavigate: widget.onNavigate,
                  onLogout: widget.onLogout,
                  stats: [
                    StatCard(
                      label: 'Listings',
                      value: sellerProductsSnapshot.hasError ? '--' : '${sellerProducts.length}',
                    ),
                    StatCard(
                      label: 'Sales Orders',
                      value: salesOrdersSnapshot.hasError ? '--' : '${salesOrders.length}',
                      valueColor: AppTheme.teal,
                    ),
                    StatCard(
                      label: 'Factory Orders',
                      value: purchaseOrdersSnapshot.hasError ? '--' : '${purchaseOrders.length}',
                      valueColor: AppTheme.purple,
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

                        // Low Stock Warning Banner
                        if (lowStockItems.isNotEmpty) ...[
                          _buildLowStockWarning(lowStockItems.length),
                          const SizedBox(height: 16),
                        ],

                        // Quick Financial Summary Banner
                        _buildFinancialSummaryCard(totalSalesRevenue, salesOrders.length, purchaseOrders.length),
                        const SizedBox(height: 18),

                        // Primary Action Hub
                        _buildPrimaryActionButtons(),
                        const SizedBox(height: 22),

                        // Top Manufacturers / Suppliers Section
                        _buildSectionHeader(
                          'Recent Factory Suppliers',
                          'View Catalog',
                          () => widget.onNavigate?.call('/catalog'),
                        ),
                        const SizedBox(height: 12),
                        _buildRecentSuppliers(purchaseOrders),
                        const SizedBox(height: 22),

                        // Recent Incoming Sales Orders (From Shopkeepers)
                        _buildSectionHeader(
                          'Recent Retail Sales Orders',
                          'View All',
                          () => widget.onNavigate?.call('/orders'),
                        ),
                        const SizedBox(height: 12),
                        if (salesOrdersSnapshot.hasError)
                          _buildMessageCard(Icons.error_outline_rounded, 'Unable to load sales orders.')
                        else if (salesOrdersSnapshot.connectionState == ConnectionState.waiting && salesOrders.isEmpty)
                          _buildMessageCard(Icons.hourglass_empty_rounded, 'Loading sales orders...')
                        else if (salesOrders.isEmpty)
                          _buildMessageCard(
                            Icons.shopping_bag_outlined,
                            'No sales orders received yet. Shopkeeper orders will appear here.',
                          )
                        else
                          ...salesOrders.take(3).map((order) => _buildOrderCard(order, isSales: true)),
                        const SizedBox(height: 22),

                        // Recent Factory Purchase Orders (To Manufacturers)
                        if (purchaseOrders.isNotEmpty) ...[
                          _buildSectionHeader(
                            'Bulk Factory Purchases',
                            'View All',
                            () => Navigator.of(context).push<void>(
                              MaterialPageRoute(builder: (_) => const OrdersScreen(purchasesOnly: true)),
                            ),
                          ),
                          const SizedBox(height: 12),
                          ...purchaseOrders.take(2).map((order) => _buildOrderCard(order, isSales: false)),
                          const SizedBox(height: 22),
                        ],

                        // Wholesale Operations Options
                        _buildOperationsSection(),
                        const SizedBox(height: 22),

                        // Listed Wholesale Products Section
                        _buildSectionHeader(
                          'My Wholesale Listings',
                          'Manage Stock',
                          () => widget.onNavigate?.call('/inventory'),
                        ),
                        const SizedBox(height: 12),
                        if (sellerProductsSnapshot.hasError)
                          _buildMessageCard(Icons.error_outline_rounded, 'Unable to load listed products.')
                        else if (sellerProductsSnapshot.connectionState == ConnectionState.waiting && sellerProducts.isEmpty)
                          _buildMessageCard(Icons.hourglass_empty_rounded, 'Loading wholesale products...')
                        else if (sellerProducts.isEmpty)
                          _buildMessageCard(
                            Icons.inventory_2_outlined,
                            'No wholesale listings published yet. Publish stock to start selling!',
                          )
                        else
                          Builder(
                            builder: (context) {
                              return GridView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: sellerProducts.length,
                                gridDelegate: ProductGridLayout(
                                  textScaler: MediaQuery.textScalerOf(context),
                                  spacing: 12,
                                  baseHeight: 338,
                                ),
                                itemBuilder: (context, index) {
                                  final product = sellerProducts[index];
                                  return Column(
                                    children: [
                                      Expanded(
                                        child: ProductGridCard(
                                          product: product,
                                          onTap: () {
                                            if (widget.onSelectProduct != null) {
                                              widget.onSelectProduct!(product);
                                            } else {
                                              widget.onNavigate?.call('/catalog');
                                            }
                                          },
                                          onAddToCart: () {
                                            widget.onNavigate?.call('/cart');
                                          },
                                        ),
                                      ),
                                      const SizedBox(height: 5),
                                      SizedBox(
                                        width: double.infinity,
                                        height: 30,
                                        child: OutlinedButton.icon(
                                          style: OutlinedButton.styleFrom(
                                            foregroundColor: AppTheme.error,
                                            side: const BorderSide(color: AppTheme.error),
                                            padding: EdgeInsets.zero,
                                          ),
                                          onPressed: () => _removeProduct(product.id, product.title),
                                          icon: const Icon(Icons.delete_outline_rounded, size: 15),
                                          label: const Text(
                                            'Delete Listing',
                                            style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold),
                                          ),
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              );
                            },
                          ),
                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildFinancialSummaryCard(double revenue, int salesCount, int purchaseCount) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.navy, AppTheme.teal],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Delivered Sales Value',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.white70),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0x33FFFFFF),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.trending_up_rounded, color: AppTheme.teal, size: 14),
                    SizedBox(width: 4),
                    Text('Active', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Rs. ${revenue.toStringAsFixed(0)}',
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: -0.5),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _buildMetricBadge(Icons.shopping_bag_rounded, '$salesCount Sales Received', AppTheme.teal),
              const SizedBox(width: 10),
              _buildMetricBadge(Icons.factory_rounded, '$purchaseCount Factory Purchases', AppTheme.purple),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetricBadge(IconData icon, String label, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withValues(alpha: 0.4)),
        ),
        child: Row(
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPrimaryActionButtons() {
    return Column(
      children: [
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.teal,
            minimumSize: const Size.fromHeight(52),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
          onPressed: () => widget.onNavigate?.call('/publish-product-wholesaler'),
          icon: const Icon(Icons.add_rounded, size: 22),
          label: const Text('+ Add Wholesale Listing', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(46),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: () => widget.onNavigate?.call('/inventory'),
                icon: const Icon(Icons.inventory_2_outlined, size: 18, color: AppTheme.blue),
                label: const Text('Inventory', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(46),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: () => widget.onNavigate?.call('/catalog'),
                icon: const Icon(Icons.storefront_rounded, size: 18, color: AppTheme.teal),
                label: const Text('Factory Market', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildRecentSuppliers(List<MarketOrder> purchases) {
    final seen = <String>{};
    final recent = purchases.where((order) =>
        order.sellerId.isNotEmpty && seen.add(order.sellerId)).take(3);
    if (purchases.isEmpty) {
      return _buildMessageCard(
        Icons.factory_outlined,
        'Factory suppliers appear here after you place an order.',
      );
    }
    return Column(
      children: [
        for (final order in recent)
          Card(
            child: ListTile(
              leading: const Icon(Icons.factory_outlined),
              title: Text(order.sellerName.isEmpty ? 'Factory supplier' : order.sellerName),
              subtitle: const Text('View latest purchase'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push<void>(
                MaterialPageRoute(builder: (_) => OrdersScreen(
                  initialOrder: order,
                  purchasesOnly: true,
                )),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildOperationsSection() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: AppTheme.cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Wholesale Management & Operations',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppTheme.navy),
          ),
          const SizedBox(height: 14),
          _buildOpTile(
            Icons.post_add_rounded,
            'Publish Stock for Retailers',
            'Publish new items for shopkeepers to buy',
            AppTheme.teal,
            () => widget.onNavigate?.call('/publish-product-wholesaler'),
          ),
          const SizedBox(height: 10),
          _buildOpTile(
            Icons.warehouse_rounded,
            'Warehouse Inventory Stock Control',
            'Update product quantities and availability',
            AppTheme.blue,
            () => widget.onNavigate?.call('/inventory'),
          ),
          const SizedBox(height: 10),
          _buildOpTile(
            Icons.bar_chart_rounded,
            'Compare Factory Wholesale Prices',
            'Analyze prices across multiple manufacturers',
            AppTheme.purple,
            () => widget.onNavigate?.call('/compare'),
          ),
          const SizedBox(height: 10),
          _buildOpTile(
            Icons.map_rounded,
            'Live Order & Delivery Map',
            'Track active shipments on live map',
            AppTheme.cyan,
            () => widget.onNavigate?.call('/map'),
          ),
        ],
      ),
    );
  }

  Widget _buildOpTile(IconData icon, String title, String subtitle, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: color.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(10)),
              child: StockLinkIconTile(icon: icon, size: 36),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.navy)),
                  Text(subtitle, style: const TextStyle(fontSize: 11, color: AppTheme.textMuted)),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: color, size: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildOrderCard(MarketOrder order, {required bool isSales}) {
    final orderNumber = order.id.substring(0, order.id.length > 8 ? 8 : order.id.length).toUpperCase();
    final isPending = order.isPending;
    final isDelivered = order.isDelivered;

    final Color statusColor = isPending ? AppTheme.warning : (isDelivered ? AppTheme.success : AppTheme.teal);
    final Color statusBg = isPending ? const Color(0xFFFEF3C7) : (isDelivered ? const Color(0xFFECFDF5) : const Color(0xFFCCFBF1));

    return InkWell(
      onTap: () => Navigator.of(context).push<void>(
        MaterialPageRoute(builder: (_) => OrdersScreen(
          initialOrder: order,
          purchasesOnly: !isSales,
        )),
      ),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        margin: const EdgeInsets.only(bottom: 9),
        padding: const EdgeInsets.all(13),
        decoration: AppTheme.cardDecoration(borderRadius: 16),
        child: Row(
          children: [
            Container(
              height: 44,
              width: 44,
              decoration: BoxDecoration(
                color: isSales ? const Color(0xFFE7F4F1) : const Color(0xFFF3E8FF),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                isSales ? Icons.shopping_bag_outlined : Icons.factory_outlined,
                color: isSales ? AppTheme.blue : AppTheme.purple,
                size: 22,
              ),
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
                    isSales
                        ? (order.buyerBusinessName.isNotEmpty ? order.buyerBusinessName : order.buyerName)
                        : (order.sellerName.isNotEmpty ? order.sellerName : 'Manufacturer'),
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
                order.status.toUpperCase(),
                style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: statusColor),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLowStockWarning(int count) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7E6),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.amber.shade300),
      ),
      child: Row(
        children: [
          const Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Low Stock Warning: $count wholesale item(s) have fewer than 30 units.',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF92400E)),
            ),
          ),
          IconButton(
            tooltip: 'Restock inventory',
            onPressed: () => widget.onNavigate?.call('/inventory'),
            icon: const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Colors.orange),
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
