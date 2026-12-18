import '../../widgets/empty_state.dart';
import '../../widgets/marketplace_search.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import '../../widgets/stocklink_icon_tile.dart';
import 'package:provider/provider.dart';

import '../../theme/app_theme.dart';
import '../../models/models.dart';
import '../../providers/cart_provider.dart';
import '../../services/catalog_service.dart';

class PriceComparisonScreen extends StatefulWidget {
  final VoidCallback? onBack;
  final Function(String supplierName)? onSelectSupplier;

  const PriceComparisonScreen({
    super.key,
    this.onBack,
    this.onSelectSupplier,
  });

  @override
  State<PriceComparisonScreen> createState() => _PriceComparisonScreenState();
}

class _PriceComparisonScreenState extends State<PriceComparisonScreen> {
  final CatalogService _catalogService = CatalogService();
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const StockLinkScreenTitle('Compare prices',
            icon: Icons.sell_rounded),
        leading: widget.onBack != null
            ? IconButton(
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: widget.onBack,
              )
            : null,
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Search Header
            Container(
              padding: const EdgeInsets.all(16),
              color: AppTheme.surface,
              child: MarketplaceSearch(
                hint: 'Search products or brands',
                onChanged: (value) => setState(() => _searchQuery = value),
              ),
            ),
            const Divider(height: 1),

            // Live Products Stream & Grouping
            Expanded(
              child: StreamBuilder<List<Product>>(
                stream: _catalogService.watchProducts(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (snapshot.hasError) {
                    return const EmptyState(
                        icon: Icons.cloud_off_rounded,
                        title: 'Prices unavailable',
                        message: 'Check your connection and try again.');
                  }
                  final allProducts = snapshot.data ?? [];

                  // Group products by normalized title or model number
                  final groups = <String, List<Product>>{};
                  for (final p in allProducts) {
                    final key = p.modelNumber.isNotEmpty
                        ? p.modelNumber.toLowerCase()
                        : p.title.toLowerCase();
                    groups.putIfAbsent(key, () => []).add(p);
                  }

                  // Filter groups by search query
                  final filteredKeys = groups.keys.where((k) {
                    if (_searchQuery.isEmpty) return true;
                    final groupProducts = groups[k]!;
                    return groupProducts.any((p) =>
                        p.title
                            .toLowerCase()
                            .contains(_searchQuery.toLowerCase()) ||
                        p.brand
                            .toLowerCase()
                            .contains(_searchQuery.toLowerCase()) ||
                        p.categoryName
                            .toLowerCase()
                            .contains(_searchQuery.toLowerCase()));
                  }).toList();

                  if (filteredKeys.isEmpty) {
                    return EmptyState(
                      icon: Icons.compare_arrows_rounded,
                      title: _searchQuery.isEmpty
                          ? 'No offers to compare'
                          : 'No matching offers',
                      message: _searchQuery.isEmpty
                          ? 'Supplier prices will appear here when products are listed.'
                          : 'Try another product name or brand.',
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: filteredKeys.length,
                    itemBuilder: (context, index) {
                      final groupKey = filteredKeys[index];
                      final sellerOffers = groups[groupKey]!;

                      // Sort seller offers by lowest price ascending
                      sellerOffers.sort((a, b) => a.price.compareTo(b.price));

                      final sampleProduct = sellerOffers.first;
                      final lowestPrice = sampleProduct.price;

                      return Container(
                        margin: const EdgeInsets.only(bottom: 20),
                        padding: const EdgeInsets.all(16),
                        decoration: AppTheme.cardDecoration(),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Group Header Title & Brand
                            Row(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: Container(
                                    width: 44,
                                    height: 44,
                                    color: AppTheme.surfaceElevated,
                                    child: sampleProduct.imageUrl
                                            .startsWith('http')
                                        ? CachedNetworkImage(
                                            imageUrl: sampleProduct.imageUrl,
                                            fit: BoxFit.cover,
                                            errorWidget: (_, __, ___) => Center(
                                              child: Text(sampleProduct.emoji,
                                                  style: const TextStyle(
                                                      fontSize: 22)),
                                            ),
                                          )
                                        : Center(
                                            child: Text(sampleProduct.emoji,
                                                style: const TextStyle(
                                                    fontSize: 22)),
                                          ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        sampleProduct.title,
                                        style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w800,
                                            color: AppTheme.navy),
                                      ),
                                      Text(
                                        'Category: ${sampleProduct.categoryName}${sampleProduct.brand.isNotEmpty ? " • Brand: ${sampleProduct.brand}" : ""}',
                                        style: const TextStyle(
                                            fontSize: 11.5,
                                            color: AppTheme.textMuted),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            const Divider(height: 1),
                            const SizedBox(height: 12),

                            Text(
                              'Compare ${sellerOffers.length} Verified Supplier Offer(s):',
                              style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.navy),
                            ),
                            const SizedBox(height: 10),

                            // List of Seller Offers sorted by price
                            ...sellerOffers.map((offer) {
                              final isBestPrice = offer.price == lowestPrice;

                              return Container(
                                margin: const EdgeInsets.only(bottom: 10),
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: isBestPrice
                                      ? const Color(0xFFECFDF5)
                                      : AppTheme.surfaceElevated,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: isBestPrice
                                        ? AppTheme.success
                                        : AppTheme.border,
                                    width: isBestPrice ? 1.5 : 1,
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    OverflowBar(
                                      alignment: MainAxisAlignment.spaceBetween,
                                      spacing: 8,
                                      overflowSpacing: 6,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: isBestPrice
                                                ? const Color(0xFFA7F3D0)
                                                : const Color(0xFFE3F4F0),
                                            borderRadius:
                                                BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            isBestPrice
                                                ? 'Lowest price'
                                                : 'Supplier offer',
                                            style: TextStyle(
                                              color: isBestPrice
                                                  ? const Color(0xFF065F46)
                                                  : AppTheme.blue,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                              letterSpacing: 0.5,
                                            ),
                                          ),
                                        ),
                                        Text(
                                          'Stock: ${offer.stockCount} ${offer.unit}s',
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: AppTheme.textMuted,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      offer.supplierName,
                                      style: const TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w800,
                                        color: AppTheme.navy,
                                      ),
                                    ),
                                    Text(
                                      'MOQ: ${offer.minimumQuantity} ${offer.unit}',
                                      style: const TextStyle(
                                          fontSize: 11,
                                          color: AppTheme.textMuted),
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: FittedBox(
                                            fit: BoxFit.scaleDown,
                                            alignment: Alignment.centerLeft,
                                            child: RichText(
                                              text: TextSpan(
                                                text:
                                                    'Rs ${offer.price.toStringAsFixed(0)} ',
                                                style: TextStyle(
                                                  fontSize: 18,
                                                  fontWeight: FontWeight.w900,
                                                  color: isBestPrice
                                                      ? AppTheme.success
                                                      : AppTheme.navy,
                                                ),
                                                children: [
                                                  TextSpan(
                                                    text: '/ ${offer.unit}',
                                                    style: const TextStyle(
                                                      fontSize: 11,
                                                      fontWeight:
                                                          FontWeight.normal,
                                                      color: AppTheme.textMuted,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        ElevatedButton.icon(
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: isBestPrice
                                                ? AppTheme.success
                                                : AppTheme.blue,
                                            minimumSize: const Size(90, 36),
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 10),
                                          ),
                                          onPressed: () {
                                            context
                                                .read<CartProvider>()
                                                .add(offer);
                                            if (widget.onSelectSupplier !=
                                                null) {
                                              widget.onSelectSupplier!(
                                                  offer.supplierName);
                                            }
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                              SnackBar(
                                                content: Text(
                                                    'Added offer from ${offer.supplierName} (Rs ${offer.price.toStringAsFixed(0)}) to cart'),
                                                backgroundColor: AppTheme.blue,
                                              ),
                                            );
                                          },
                                          icon: const Icon(
                                              Icons.add_shopping_cart_rounded,
                                              size: 14),
                                          label: const Text('Add to Cart',
                                              style: TextStyle(
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.bold)),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              );
                            }),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
