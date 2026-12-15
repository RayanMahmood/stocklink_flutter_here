import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import '../../widgets/stocklink_icon_tile.dart';
import 'package:provider/provider.dart';
import '../../theme/app_theme.dart';
import '../../models/models.dart';
import '../../providers/cart_provider.dart';
import '../../providers/session_provider.dart';
import '../company/product_form_screen.dart';

class ProductDetailScreen extends StatefulWidget {
  final Product? product;
  final String? productId;
  final Function(Product, int)? onAddToCart;
  final VoidCallback? onBack;

  const ProductDetailScreen({
    super.key,
    this.product,
    this.productId,
    this.onAddToCart,
    this.onBack,
  });

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  int _quantity = 1;

  @override
  Widget build(BuildContext context) {
    final targetProduct = widget.product;
    final session = context.watch<SessionProvider>();
    final userRole = session.profile?.role;
    final userId = session.profile?.uid;

    return Scaffold(
      appBar: AppBar(
        title: const StockLinkScreenTitle('Product Details', icon: Icons.inventory_2_rounded),
        leading: widget.onBack != null
            ? IconButton(
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: widget.onBack,
              )
            : null,
      ),
      body: targetProduct == null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.shopping_bag_outlined,
                        size: 64, color: AppTheme.textMuted),
                    const SizedBox(height: 16),
                    const Text(
                      'No product selected',
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.navy),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Select a product from the marketplace catalogue to view details.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppTheme.textMuted, fontSize: 13),
                    ),
                    const SizedBox(height: 20),
                    if (widget.onBack != null)
                      ElevatedButton(
                        onPressed: widget.onBack,
                        child: const Text('Return to Catalogue'),
                      ),
                  ],
                ),
              ),
            )
          : SafeArea(
              child: Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Product Banner Box
                          Container(
                            height: 180,
                            width: double.infinity,
                            decoration: BoxDecoration(
                              color: AppTheme.surfaceElevated,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: AppTheme.border),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: targetProduct.imageUrl.isEmpty
                                ? Center(
                                    child: Text(
                                      targetProduct.emoji,
                                      style: const TextStyle(fontSize: 64),
                                    ),
                                  )
                                : targetProduct.imageUrl.length <= 4 ||
                                        !targetProduct.imageUrl
                                            .startsWith('http')
                                    ? Center(
                                        child: Text(
                                          targetProduct.imageUrl,
                                          style: const TextStyle(fontSize: 64),
                                        ),
                                      )
                                    : CachedNetworkImage(
                                        imageUrl: targetProduct.imageUrl,
                                        fit: BoxFit.cover,
                                        placeholder: (_, __) => const Center(
                                          child: CircularProgressIndicator(
                                              strokeWidth: 2),
                                        ),
                                        errorWidget: (_, __, ___) => Center(
                                          child: Text(
                                            targetProduct.emoji,
                                            style: const TextStyle(fontSize: 64),
                                          ),
                                        ),
                                      ),
                          ),
                          const SizedBox(height: 20),

                          // Stock Tag & Availability
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: targetProduct.isAvailable
                                      ? const Color(0xFFECFDF5)
                                      : const Color(0xFFFEF2F2),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  targetProduct.isAvailable
                                      ? 'IN STOCK (${targetProduct.stockCount} ${targetProduct.unit.toUpperCase()}S AVAILABLE)'
                                      : 'OUT OF STOCK',
                                  style: TextStyle(
                                    color: targetProduct.isAvailable
                                        ? AppTheme.success
                                        : AppTheme.error,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),

                          // Title
                          Text(
                            targetProduct.title,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              color: AppTheme.navy,
                              letterSpacing: -0.4,
                            ),
                          ),
                          const SizedBox(height: 4),

                          // Category & Brand Tag
                          if (targetProduct.categoryName.isNotEmpty ||
                              targetProduct.brand.isNotEmpty) ...[
                            Row(
                              children: [
                                if (targetProduct.categoryName.isNotEmpty)
                                  Text(
                                    targetProduct.categoryName +
                                        (targetProduct
                                                .subcategoryName.isNotEmpty
                                            ? ' › ${targetProduct.subcategoryName}'
                                            : ''),
                                    style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: AppTheme.blue),
                                  ),
                                if (targetProduct.brand.isNotEmpty) ...[
                                  const Text(' • ',
                                      style:
                                          TextStyle(color: AppTheme.textMuted)),
                                  Text(
                                    'Brand: ${targetProduct.brand}',
                                    style: const TextStyle(
                                        fontSize: 12,
                                        color: AppTheme.textMuted),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 12),
                          ],

                          // Supplier Profile Tile
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: AppTheme.cardDecoration(),
                            child: Row(
                              children: [
                                const CircleAvatar(
                                  backgroundColor: AppTheme.blue,
                                  child: Icon(Icons.business_rounded,
                                      color: Colors.white, size: 20),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        targetProduct.supplierName,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 13.5,
                                          color: AppTheme.navy,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const Text(
                                        'Verified StockLink Supplier',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          color: AppTheme.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Competitor Price Matching & Listing Section for Companies / Wholesalers
                          if ((userRole == 'company' || userRole == 'wholesaler') &&
                              targetProduct.sellerId != userId) ...[
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE7F4F1),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: AppTheme.blue.withValues(alpha: 0.3)),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Row(
                                    children: [
                                      Icon(Icons.bolt_rounded, color: AppTheme.blue, size: 22),
                                      SizedBox(width: 8),
                                      Text(
                                        'Compete & Sell This Item at Lower Price',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 14,
                                          color: AppTheme.navy,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Published by ${targetProduct.supplierName} at Rs ${targetProduct.price.toStringAsFixed(0)} / ${targetProduct.unit}. Offer a lower price to attract more marketplace buyers!',
                                    style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
                                  ),
                                  const SizedBox(height: 12),
                                  SizedBox(
                                    width: double.infinity,
                                    height: 42,
                                    child: ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(backgroundColor: AppTheme.blue),
                                      onPressed: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) => ProductFormScreen(initialProduct: targetProduct),
                                          ),
                                        );
                                      },
                                      icon: const Icon(Icons.sell_outlined, size: 18),
                                      label: const Text(
                                        'Sell Similar Item at Lower Price ➔',
                                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                          ],

                          const Text(
                            'Product Description & Specs',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.navy,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            targetProduct.description.isNotEmpty
                                ? targetProduct.description
                                : 'No description provided by supplier.',
                            style: const TextStyle(
                              fontSize: 13.5,
                              color: AppTheme.textMuted,
                              height: 1.5,
                            ),
                          ),
                          const SizedBox(height: 20),

                          // Price Display
                          OverflowBar(
                            alignment: MainAxisAlignment.spaceBetween,
                            spacing: 8,
                            overflowSpacing: 6,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Wholesale Price per ${targetProduct.unit}',
                                    style: const TextStyle(
                                        fontSize: 12,
                                        color: AppTheme.textMuted),
                                  ),
                                  Text(
                                    'Rs ${targetProduct.price.toStringAsFixed(0)}',
                                    style: const TextStyle(
                                      fontSize: 26,
                                      fontWeight: FontWeight.w900,
                                      color: AppTheme.navy,
                                    ),
                                  ),
                                ],
                              ),

                              // Quantity Stepper Controls
                              Container(
                                decoration: BoxDecoration(
                                  color: AppTheme.surfaceElevated,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: AppTheme.border),
                                ),
                                child: Row(
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.remove_rounded,
                                          size: 18),
                                      onPressed: () {
                                        if (_quantity >
                                            targetProduct.minimumQuantity) {
                                          setState(() {
                                            _quantity--;
                                          });
                                        }
                                      },
                                    ),
                                    Text(
                                      '$_quantity',
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800,
                                        color: AppTheme.navy,
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.add_rounded,
                                          size: 18),
                                      onPressed: () {
                                        if (_quantity <
                                            targetProduct.stockCount) {
                                          setState(() {
                                            _quantity++;
                                          });
                                        }
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Bottom Add to Cart Bar
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: ElevatedButton(
                      onPressed: !targetProduct.isAvailable
                          ? null
                          : () {
                              context.read<CartProvider>().add(targetProduct, quantity: _quantity);
                              if (widget.onAddToCart != null) {
                                widget.onAddToCart!(targetProduct, _quantity);
                              }
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                      'Added $_quantity x ${targetProduct.title} to cart'),
                                  backgroundColor: AppTheme.blue,
                                ),
                              );
                            },
                      child: Text(
                        !targetProduct.isAvailable
                            ? 'Currently Unavailable'
                            : 'Add to Cart (Rs ${(targetProduct.price * _quantity).toStringAsFixed(0)})',
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
