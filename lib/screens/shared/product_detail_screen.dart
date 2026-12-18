import '../../widgets/empty_state.dart';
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
  int get _minimum =>
      (widget.product?.minimumQuantity ?? 1).clamp(1, 1 << 31).toInt();
  late int _quantity = _minimum;

  @override
  void didUpdateWidget(covariant ProductDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.product?.id != widget.product?.id ||
        _quantity < _minimum ||
        _quantity > (widget.product?.stockCount ?? 0)) {
      _quantity = _minimum;
    }
  }

  @override
  Widget build(BuildContext context) {
    final targetProduct = widget.product;
    final available = targetProduct != null &&
        targetProduct.isAvailable &&
        targetProduct.stockCount >= _minimum;
    final session = context.watch<SessionProvider>();
    final userRole = session.profile?.role;
    final userId = session.profile?.uid;

    return Scaffold(
      appBar: AppBar(
        title: const StockLinkScreenTitle('Product Details',
            icon: Icons.inventory_2_rounded),
        leading: widget.onBack != null
            ? IconButton(
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: widget.onBack,
              )
            : null,
      ),
      body: targetProduct == null
          ? EmptyState(
              icon: Icons.shopping_bag_outlined,
              title: 'No product selected',
              message: 'Choose a product in the catalog to see its details.',
              action: widget.onBack == null
                  ? null
                  : OutlinedButton(
                      onPressed: widget.onBack,
                      child: const Text('Back to catalog'),
                    ),
            )
          : SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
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
                                        fit: BoxFit.contain,
                                        placeholder: (_, __) => const Center(
                                          child: CircularProgressIndicator(
                                              strokeWidth: 2),
                                        ),
                                        errorWidget: (_, __, ___) => Center(
                                          child: Text(
                                            targetProduct.emoji,
                                            style:
                                                const TextStyle(fontSize: 64),
                                          ),
                                        ),
                                      ),
                          ),
                          const SizedBox(height: 20),

                          Wrap(spacing: 8, runSpacing: 8, children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 5),
                              decoration: AppTheme.badgeDecoration(available
                                  ? AppTheme.success
                                  : AppTheme.error),
                              child: Text(
                                  available
                                      ? '${targetProduct.stockCount} in stock'
                                      : 'Unavailable',
                                  style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: available
                                          ? AppTheme.success
                                          : AppTheme.error)),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 5),
                              child: Text('Min. order $_minimum',
                                  style: const TextStyle(
                                      color: AppTheme.textMuted,
                                      fontWeight: FontWeight.w600)),
                            ),
                          ]),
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
                            Wrap(
                              runSpacing: 4,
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
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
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
                          if ((userRole == 'company' ||
                                  userRole == 'wholesaler') &&
                              targetProduct.sellerId != userId) ...[
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE7F4F1),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                    color:
                                        AppTheme.blue.withValues(alpha: 0.3)),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Row(
                                    children: [
                                      Icon(Icons.bolt_rounded,
                                          color: AppTheme.blue, size: 22),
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
                                    style: const TextStyle(
                                        fontSize: 12,
                                        color: AppTheme.textMuted),
                                  ),
                                  const SizedBox(height: 12),
                                  SizedBox(
                                    width: double.infinity,
                                    height: 42,
                                    child: ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(
                                          backgroundColor: AppTheme.blue),
                                      onPressed: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) => ProductFormScreen(
                                                initialProduct: targetProduct),
                                          ),
                                        );
                                      },
                                      icon: const Icon(Icons.sell_outlined,
                                          size: 18),
                                      label: const Text(
                                        'Sell Similar Item at Lower Price ➔',
                                        style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                          ],

                          const Text(
                            'Description and specifications',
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
                                child: Wrap(
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    IconButton(
                                      tooltip: 'Decrease quantity',
                                      icon: const Icon(Icons.remove_rounded),
                                      onPressed: _quantity > _minimum
                                          ? () => setState(() => _quantity--)
                                          : null,
                                    ),
                                    Text('$_quantity',
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium),
                                    IconButton(
                                      tooltip: 'Increase quantity',
                                      icon: const Icon(Icons.add_rounded),
                                      onPressed: available &&
                                              _quantity <
                                                  targetProduct.stockCount
                                          ? () => setState(() => _quantity++)
                                          : null,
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
                      onPressed: !available
                          ? null
                          : () {
                              context
                                  .read<CartProvider>()
                                  .add(targetProduct, quantity: _quantity);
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
                        !available
                            ? 'Unavailable'
                            : 'Add to cart (Rs ${(targetProduct.price * _quantity).toStringAsFixed(0)})',
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
