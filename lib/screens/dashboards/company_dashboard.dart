
import 'package:material_ui/material_ui.dart';
import '../../widgets/stocklink_icon_tile.dart';
import '../shared/conduct_reports_screen.dart';
import '../../widgets/responsive_layout.dart';
import 'package:provider/provider.dart';

import '../../theme/app_theme.dart';
import '../../widgets/dashboard_shell.dart';
import '../../models/models.dart';
import '../../widgets/product_grid_card.dart';
import '../../providers/session_provider.dart';
import '../../services/catalog_service.dart';
import '../../services/order_service.dart';

class CompanyDashboard extends StatefulWidget {
  final Function(String route)? onNavigate;
  final Function(Product product)? onSelectProduct;
  final VoidCallback? onLogout;

  const CompanyDashboard({
    super.key,
    this.onNavigate,
    this.onSelectProduct,
    this.onLogout,
  });

  @override
  State<CompanyDashboard> createState() => _CompanyDashboardState();
}

class _CompanyDashboardState extends State<CompanyDashboard> {
  final CatalogService _catalogService = CatalogService();
  final OrderService _orderService = OrderService();

  // Delete product with confirmation
  void _removeProduct(String id, String name) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Product'),
        content: Text(
          'Are you sure you want to remove "$name" from your company catalog?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);

              try {
                await _catalogService.deleteProduct(id);

                if (!mounted) return;

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Removed "$name" from catalog.'),
                  ),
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

    final companyName = profile?.businessName.isNotEmpty == true
        ? profile!.businessName
        : 'Your Company';

    final sellerUid = profile?.uid ?? '';

    return StreamBuilder<List<Product>>(
      stream: _catalogService.watchSellerProducts(sellerUid),
      builder: (context, snapshot) {
        final products = snapshot.data ?? [];

        final lowStockItems = products
            .where((product) => product.stockCount < 50)
            .toList();

        return StreamBuilder<List<MarketOrder>>(
          stream: profile != null
              ? _orderService.watchOrdersForUser(profile)
              : const Stream.empty(),
          builder: (context, orderSnapshot) {
            final orders = orderSnapshot.data ?? [];

            return DashboardShell(
              role: UserRole.company,
              userName: companyName,

              // Main blue dashboard header
              title: 'Hello, $companyName',
              subtitle: 'Grow Your Business',
              headerGradient: const [
                AppTheme.navy,
                AppTheme.blue,
              ],

              onNavigate: widget.onNavigate,
              onLogout: widget.onLogout,

              // Live Firebase statistics
              stats: [
                StatCard(
                  label: 'Products',
                  value: snapshot.hasError
                      ? '--'
                      : '${products.length}',
                ),
                StatCard(
                  label: 'Orders',
                  value: orderSnapshot.hasError
                      ? '--'
                      : '${orders.length}',
                  valueColor: AppTheme.blue,
                ),
              ],

              selectedNavIndex: 0,

              // Existing bottom navigation
              onNavTap: (index) {
                if (widget.onNavigate == null) return;

                switch (index) {
                  case 1:
                    widget.onNavigate!('/catalog');
                    break;
                  case 2:
                    widget.onNavigate!('/orders');
                    break;
                  case 3:
                    widget.onNavigate!('/profile');
                    break;
                }
              },

              // Dashboard content
              body: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [

                    // ==========================================
                    // 1. LOW STOCK WARNING
                    // ==========================================

                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () => openDemeritAccount(context),
                        icon: const Icon(Icons.flag_outlined),
                        label: const Text('Demerits and submitted reports'),
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (lowStockItems.isNotEmpty) ...[
                      _buildLowStockWarning(lowStockItems.length),
                      const SizedBox(height: 16),
                    ],

                    // ==========================================
                    // 2. SALES OVERVIEW
                    // ==========================================

                    _buildSalesOverview(),

                    const SizedBox(height: 16),

                    // ==========================================
                    // 3. PUBLISH NEW PRODUCT BUTTON
                    // ==========================================

                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          widget.onNavigate?.call(
                            '/publish-product-company',
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.blue,
                          foregroundColor: Colors.white,
                          elevation: 2,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                        ),
                        icon: const Icon(
                          Icons.add_rounded,
                          size: 23,
                        ),
                        label: const Text(
                          'Publish New Product',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 22),

                    // ==========================================
                    // 4. RECENT ORDERS
                    // ==========================================

                    _buildSectionHeader(
                      'Recent Orders',
                      'View All',
                          () => widget.onNavigate?.call('/orders'),
                    ),

                    const SizedBox(height: 12),

                    if (orderSnapshot.hasError)
                      _buildMessageCard(
                        Icons.error_outline_rounded,
                        'Unable to load orders.',
                      )
                    else if (orderSnapshot.connectionState ==
                        ConnectionState.waiting &&
                        orders.isEmpty)
                      _buildMessageCard(
                        Icons.hourglass_empty_rounded,
                        'Loading recent orders...',
                      )
                    else if (orders.isEmpty)
                        _buildMessageCard(
                          Icons.shopping_bag_outlined,
                          'No orders yet. Your new orders will appear here.',
                        )
                      else
                        ...orders.take(3).map(
                              (order) => _buildOrderCard(order),
                        ),

                    const SizedBox(height: 22),

                    // ==========================================
                    // 5. COMPANY BRANDING
                    // ==========================================

                    _buildCompanyInformation(
                      profile?.companyLogoUrl ?? '',
                      companyName,
                      profile?.city ?? 'Not specified',
                    ),

                    const SizedBox(height: 22),

                    // ==========================================
                    // 6. MANUFACTURER OPERATIONS
                    // ==========================================

                    _buildOperationsSection(),

                    const SizedBox(height: 22),

                    // ==========================================
                    // 7. PUBLISHED PRODUCTS
                    // ==========================================

                    _buildSectionHeader(
                      'Company Published Products',
                      'See All',
                          () => widget.onNavigate?.call('/catalog'),
                    ),

                    const SizedBox(height: 12),

                    if (snapshot.hasError)
                      _buildMessageCard(
                        Icons.error_outline_rounded,
                        'Unable to load products.',
                      )
                    else if (snapshot.connectionState ==
                        ConnectionState.waiting &&
                        products.isEmpty)
                      _buildMessageCard(
                        Icons.hourglass_empty_rounded,
                        'Loading products...',
                      )
                    else if (products.isEmpty)
                        _buildMessageCard(
                          Icons.inventory_2_outlined,
                          'No published products yet. Publish your first product!',
                        )
                      else Builder(
                        builder: (context) {

                          return GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: products.length,
                            gridDelegate:
                            ProductGridLayout(
                              textScaler: MediaQuery.textScalerOf(context),
                              spacing: 12,
                              baseHeight: 338,
                            ),
                          itemBuilder: (context, index) {
                            final product = products[index];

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
                                      side: const BorderSide(
                                        color: AppTheme.error,
                                      ),
                                      padding: EdgeInsets.zero,
                                    ),
                                    onPressed: () {
                                      _removeProduct(
                                        product.id,
                                        product.title,
                                      );
                                    },
                                    icon: const Icon(
                                      Icons.delete_outline_rounded,
                                      size: 15,
                                    ),
                                    label: const Text(
                                      'Delete Product',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            );
                          },
                        );
                      },
                    ),

                    const SizedBox(height: 15),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // ==========================================
  // SALES OVERVIEW
  // ==========================================

  Widget _buildSalesOverview() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppTheme.navy.withValues(alpha: 0.055),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          OverflowBar(
            alignment: MainAxisAlignment.spaceBetween,
            spacing: 8,
            overflowSpacing: 6,
            children: [
              const Text(
                'Sales Overview',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                  color: AppTheme.navy,
                ),
              ),

              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFECFDF5),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.trending_up_rounded,
                      color: AppTheme.success,
                      size: 16,
                    ),
                    SizedBox(width: 4),
                    Text(
                      '+24%',
                      style: TextStyle(
                        color: AppTheme.success,
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          // Chart grid and bars
          SizedBox(
            height: 155,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [

                // Y-axis labels
                const SizedBox(
                  width: 30,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '60',
                        style: TextStyle(
                          fontSize: 9,
                          color: AppTheme.textMuted,
                        ),
                      ),
                      Text(
                        '45',
                        style: TextStyle(
                          fontSize: 9,
                          color: AppTheme.textMuted,
                        ),
                      ),
                      Text(
                        '30',
                        style: TextStyle(
                          fontSize: 9,
                          color: AppTheme.textMuted,
                        ),
                      ),
                      Text(
                        '15',
                        style: TextStyle(
                          fontSize: 9,
                          color: AppTheme.textMuted,
                        ),
                      ),
                      Text(
                        '0',
                        style: TextStyle(
                          fontSize: 9,
                          color: AppTheme.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),

                // Chart bars
                Expanded(
                  child: Column(
                    children: [
                      Expanded(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          mainAxisAlignment:
                          MainAxisAlignment.spaceEvenly,
                          children: [
                            _buildBarItem('Jan', 0.35),
                            _buildBarItem('Feb', 0.50),
                            _buildBarItem('Mar', 0.65),
                            _buildBarItem('Apr', 0.78),
                            _buildBarItem('May', 0.67),
                            _buildBarItem('Jun', 0.82),
                            _buildBarItem('Jul', 0.98),
                          ],
                        ),
                      ),

                      const SizedBox(height: 8),

                      Container(
                        height: 1,
                        color: AppTheme.border,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

        ],
      ),
    );
  }

  // Individual chart bar
  Widget _buildBarItem(String month, double ratio) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Flexible(
              child: FractionallySizedBox(
                heightFactor: ratio,
                child: Container(
                  width: double.infinity,
                  constraints: const BoxConstraints(
                    minHeight: 8,
                  ),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Color(0xFF006D69),
                        Color(0xFF14465A),
                      ],
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                    ),
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(5),
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 5),

            Text(
              month,
              style: const TextStyle(
                fontSize: 9,
                color: AppTheme.textMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // RECENT ORDER CARD
  // ==========================================

  Widget _buildOrderCard(MarketOrder order) {
    final isPending = order.isPending;
    final isDelivered = order.isDelivered;

    final Color statusColor = isPending
        ? AppTheme.warning
        : isDelivered
        ? AppTheme.success
        : AppTheme.teal;

    final Color statusBackground = isPending
        ? const Color(0xFFFEF3C7)
        : isDelivered
        ? const Color(0xFFECFDF5)
        : const Color(0xFFCCFBF1);

    final orderNumber = order.id
        .substring(0, order.id.length > 8 ? 8 : order.id.length)
        .toUpperCase();

    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppTheme.border.withValues(alpha: 0.65),
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.navy.withValues(alpha: 0.035),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [

          Container(
            height: 45,
            width: 45,
            decoration: BoxDecoration(
              color: const Color(0xFFFFF7ED),
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(
              Icons.shopping_bag_outlined,
              color: Colors.orange,
              size: 24,
            ),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '#SL$orderNumber',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    color: AppTheme.navy,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  'Rs. ${order.total.toStringAsFixed(0)}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.blue,
                  ),
                ),
              ],
            ),
          ),

          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 7,
            ),
            decoration: BoxDecoration(
              color: statusBackground,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              order.status.toUpperCase(),
              style: TextStyle(
                color: statusColor,
                fontSize: 10,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // LOW STOCK WARNING
  // ==========================================

  Widget _buildLowStockWarning(int count) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7E6),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: Colors.amber.shade300,
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.warning_amber_rounded,
            color: Colors.orange,
            size: 23,
          ),

          const SizedBox(width: 10),

          Expanded(
            child: Text(
              'Low Stock Warning: $count product(s) have fewer than 50 units.',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Color(0xFF92400E),
              ),
            ),
          ),

          IconButton(
            tooltip: 'Manage inventory',
            onPressed: () {
              widget.onNavigate?.call('/inventory');
            },
            icon: const Icon(
              Icons.arrow_forward_ios_rounded,
              size: 15,
              color: Colors.orange,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // COMPANY INFORMATION / BRANDING
  // ==========================================

  Widget _buildCompanyInformation(
      String logoUrl,
      String companyName,
      String city,
      ) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        children: [
          Container(
            height: 54,
            width: 54,
            decoration: BoxDecoration(
              color: const Color(0xFFE7F4F1),
              shape: BoxShape.circle,
              border: Border.all(
                color: AppTheme.teal,
                width: 2,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: logoUrl.isNotEmpty
                ? Image.network(
              logoUrl,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) {
                return const Icon(
                  Icons.factory_rounded,
                  color: AppTheme.teal,
                  size: 28,
                );
              },
            )
                : const Icon(
              Icons.factory_rounded,
              color: AppTheme.teal,
              size: 28,
            ),
          ),

          const SizedBox(width: 13),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        companyName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppTheme.navy,
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    const SizedBox(width: 5),
                    const Icon(
                      Icons.verified_rounded,
                      color: AppTheme.teal,
                      size: 17,
                    ),
                  ],
                ),

                const SizedBox(height: 5),

                Text(
                  'Registered City: $city',
                  style: const TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 11,
                  ),
                ),

                const SizedBox(height: 2),

                const Text(
                  'Manufacturing & Industrial Area',
                  style: TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // MANUFACTURER OPERATIONS
  // ==========================================

  Widget _buildOperationsSection() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          const Text(
            'Manufacturer Operations',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: AppTheme.navy,
            ),
          ),

          const SizedBox(height: 15),

          _buildOperationButton(
            icon: Icons.receipt_long_rounded,
            title: 'Customer Orders & Package Dispatch',
            color: AppTheme.blue,
            onTap: () {
              widget.onNavigate?.call('/orders');
            },
          ),

          const SizedBox(height: 10),

          _buildOperationButton(
            icon: Icons.post_add_rounded,
            title: 'Publish New Product',
            color: AppTheme.teal,
            onTap: () {
              widget.onNavigate?.call('/publish-product-company');
            },
          ),

          const SizedBox(height: 10),

          _buildOperationButton(
            icon: Icons.warehouse_outlined,
            title: 'Inventory & Stock Control',
            color: AppTheme.navy,
            outlined: true,
            onTap: () {
              widget.onNavigate?.call('/inventory');
            },
          ),

          const SizedBox(height: 10),

          _buildOperationButton(
            icon: Icons.location_on_rounded,
            title: 'Track Orders on Live GPS Map',
            color: AppTheme.blue,
            outlined: true,
            onTap: () {
              widget.onNavigate?.call('/map');
            },
          ),
        ],
      ),
    );
  }

  Widget _buildOperationButton({
    required IconData icon,
    required String title,
    required Color color,
    required VoidCallback onTap,
    bool outlined = false,
  }) {
    if (outlined) {
      return SizedBox(
        width: double.infinity,
        height: 46,
        child: OutlinedButton.icon(
          onPressed: onTap,
          icon: StockLinkIconTile(icon: icon, size: 26),
          label: Text(
            title,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          style: OutlinedButton.styleFrom(
            alignment: Alignment.centerLeft,
            side: BorderSide(
              color: color.withValues(alpha: 0.35),
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(11),
            ),
          ),
        ),
      );
    }

    return SizedBox(
      width: double.infinity,
      height: 46,
      child: ElevatedButton.icon(
        onPressed: onTap,
        icon: StockLinkIconTile(icon: icon, size: 26),
        label: Text(
          title,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          elevation: 0,
          alignment: Alignment.centerLeft,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(11),
          ),
        ),
      ),
    );
  }

  // ==========================================
  // SECTION HEADER
  // ==========================================

  Widget _buildSectionHeader(
      String title,
      String action,
      VoidCallback onTap,
      ) {
    return OverflowBar(
      alignment: MainAxisAlignment.spaceBetween,
      spacing: 8,
      children: [
        Text(title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: AppTheme.navy,
            ),
        ),

        TextButton(
          onPressed: onTap,
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 5),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(child: Text(action,
                style: const TextStyle(
                  color: AppTheme.blue,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              )),
              const SizedBox(width: 3),
              const Icon(
                Icons.chevron_right_rounded,
                size: 17,
                color: AppTheme.blue,
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ==========================================
  // EMPTY / MESSAGE CARD
  // ==========================================

  Widget _buildMessageCard(IconData icon, String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            color: AppTheme.textMuted,
            size: 34,
          ),
          const SizedBox(height: 9),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppTheme.textMuted,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
