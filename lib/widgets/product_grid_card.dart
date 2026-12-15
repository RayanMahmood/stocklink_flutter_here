import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';
import '../models/models.dart';
import '../providers/cart_provider.dart';

class ProductGridCard extends StatefulWidget {
  final Product product;
  final VoidCallback? onTap;
  final VoidCallback? onAddToCart;

  const ProductGridCard({
    super.key,
    required this.product,
    this.onTap,
    this.onAddToCart,
  });

  @override
  State<ProductGridCard> createState() => _ProductGridCardState();
}

class _ProductGridCardState extends State<ProductGridCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final canAdd = product.isAvailable &&
        product.stockCount >= product.minimumQuantity.clamp(1, 1 << 31);
    return AnimatedScale(
      scale: _pressed && !reduceMotion ? 0.98 : 1,
      duration:
          reduceMotion ? Duration.zero : const Duration(milliseconds: 140),
      curve: Curves.easeOutCubic,
      child: Container(
        decoration: AppTheme.cardDecoration(
          borderRadius: 20,
          shadows: const [
            BoxShadow(
                color: Color(0x14254779), offset: Offset(0, 5), blurRadius: 12),
            BoxShadow(
                color: Color(0x0D254779), offset: Offset(0, 2), blurRadius: 2),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            onTap: widget.onTap,
            onHighlightChanged: (pressed) {
              if (_pressed != pressed) setState(() => _pressed = pressed);
            },
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: EdgeInsets.all(MediaQuery.sizeOf(context).width < 360 ? 9 : 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Product Image / Emoji Box
                  Expanded(
                    child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        gradient: const RadialGradient(
                          center: Alignment(-0.35, -0.55),
                          radius: 1.25,
                          colors: [
                            Colors.white,
                            Color(0xFFE9F1FB),
                            Color(0xFFD9E5F4)
                          ],
                        ),
                        border: Border.all(color: const Color(0xFFDCE7F5)),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: product.imageUrl.isEmpty
                          ? Center(
                              child: Text(
                                product.emoji,
                                style: const TextStyle(fontSize: 42),
                              ),
                            )
                          : product.imageUrl.length <= 4 ||
                                  !product.imageUrl.startsWith('http')
                              ? Center(
                                  child: Text(
                                    product.imageUrl,
                                    style: const TextStyle(fontSize: 42),
                                  ),
                                )
                              : CachedNetworkImage(
                                  imageUrl: product.imageUrl,
                                  fit: BoxFit.contain,
                                  placeholder: (_, __) => const Center(
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2),
                                  ),
                                  errorWidget: (_, __, ___) => Center(
                                    child: Text(
                                      product.emoji,
                                      style: const TextStyle(fontSize: 42),
                                    ),
                                  ),
                                ),
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Category / Stock Chip
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE7F4F1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            product.category,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.blue,
                            ),
                          ),
                        ),
                      ),
                      Flexible(
                        child: Text(
                          canAdd
                              ? '${product.stockCount} in stock'
                              : 'Unavailable',
                          maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.end,
                          style: const TextStyle(
                            fontSize: 10.5,
                            color: AppTheme.textMuted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),

                  // Title
                  Text(
                    product.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.navy,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 4),

                  // Supplier
                  Text(
                    product.supplierName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppTheme.textMuted,
                    ),
                  ),
                  const SizedBox(height: 10),

                  OverflowBar(
                    alignment: MainAxisAlignment.spaceBetween,
                    spacing: 8,
                    overflowSpacing: 6,
                    children: [
                      Text(
                        'Rs ${product.price.toStringAsFixed(0)}',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: AppTheme.navy,
                        ),
                      ),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(64, 34),
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                        ),
                        onPressed: !canAdd
                            ? null
                            : () {
                                context.read<CartProvider>().add(product);
                                widget.onAddToCart?.call();
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content:
                                        Text('Added ${product.title} to cart'),
                                    duration: const Duration(seconds: 1),
                                  ),
                                );
                              },
                        child: const Text('+ Add',
                            style: TextStyle(
                                fontSize: 12, fontWeight: FontWeight.w800)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
