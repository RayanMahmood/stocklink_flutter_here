import 'package:material_ui/material_ui.dart';
import '../../widgets/stocklink_icon_tile.dart';
import '../../widgets/responsive_layout.dart';
import 'package:provider/provider.dart';

import '../../providers/session_provider.dart';
import '../../services/catalog_service.dart';
import '../../theme/app_theme.dart';
import '../../models/models.dart';
import '../../widgets/add_product_modal.dart';

class InventoryScreen extends StatefulWidget {
  final VoidCallback? onBack;
  final VoidCallback? onNavigateToPublish;
  final bool autoOpenAddDialog;
  final Function(Product)? onSelectProduct;

  const InventoryScreen({
    super.key,
    this.onBack,
    this.onNavigateToPublish,
    this.autoOpenAddDialog = false,
    this.onSelectProduct,
  });

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  final CatalogService _catalogService = CatalogService();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    if (widget.autoOpenAddDialog) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _openPublishProduct();
      });
    }
  }

  void _openPublishProduct() {
    if (widget.onNavigateToPublish != null) {
      widget.onNavigateToPublish!();
    } else {
      final session = context.read<SessionProvider>();
      final profile = session.profile;
      final supplierName = profile?.businessName.isNotEmpty == true
          ? profile!.businessName
          : 'StockLink Company';
      showAddProductModal(context, supplierName: supplierName);
    }
  }

  void _showEditProductDialog(Product product) {
    final titleController = TextEditingController(text: product.title);
    final priceController =
        TextEditingController(text: product.price.toStringAsFixed(0));
    final stockController =
        TextEditingController(text: product.stockCount.toString());

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: Text('Edit ${product.title}',
              style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: AppTheme.navy)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Product Title',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textMuted)),
              const SizedBox(height: 4),
              TextField(
                controller: titleController,
                decoration: AppTheme.inputDecoration(hintText: 'Product title'),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Price (Rs)',
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.textMuted)),
                        const SizedBox(height: 4),
                        TextField(
                          controller: priceController,
                          keyboardType: TextInputType.number,
                          decoration:
                              AppTheme.inputDecoration(hintText: '45000'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Stock Units',
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.textMuted)),
                        const SizedBox(height: 4),
                        TextField(
                          controller: stockController,
                          keyboardType: TextInputType.number,
                          decoration: AppTheme.inputDecoration(hintText: '500'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel',
                  style: TextStyle(color: AppTheme.textMuted)),
            ),
            ElevatedButton(
              onPressed: () async {
                final price =
                    double.tryParse(priceController.text) ?? product.price;
                final stock =
                    int.tryParse(stockController.text) ?? product.stockCount;
                final title = titleController.text.trim().isEmpty
                    ? product.title
                    : titleController.text.trim();

                final updated = Product(
                  id: product.id,
                  title: title,
                  supplierName: product.supplierName,
                  price: price,
                  stockCount: stock,
                  category: product.category,
                  categoryId: product.categoryId,
                  categoryName: product.categoryName,
                  subcategoryId: product.subcategoryId,
                  subcategoryName: product.subcategoryName,
                  brand: product.brand,
                  modelNumber: product.modelNumber,
                  isAvailable: product.isAvailable,
                  emoji: product.emoji,
                  description: product.description,
                  sellerId: product.sellerId,
                  sellerRole: product.sellerRole,
                  sellerLogoUrl: product.sellerLogoUrl,
                  minimumQuantity: product.minimumQuantity,
                  unit: product.unit,
                );

                try {
                  await _catalogService.updateProduct(updated);
                  if (context.mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                          content: Text('Updated details for "$title"'),
                          backgroundColor: AppTheme.blue),
                    );
                  }
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                          content: Text('Error updating product: $e'),
                          backgroundColor: AppTheme.error),
                    );
                  }
                }
              },
              child: const Text('Save Changes'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionProvider>();
    final sellerUid = session.profile?.uid ?? '';

    return Scaffold(
      appBar: AppBar(
        title: const StockLinkScreenTitle('Inventory Control',
            icon: Icons.warehouse_rounded),
        leading: widget.onBack != null
            ? IconButton(
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: widget.onBack,
              )
            : null,
      ),
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(phoneGutter(context)),
          child: NestedScrollView(
            headerSliverBuilder: (context, _) => [
              SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Search Bar
                    TextField(
                      onChanged: (val) {
                        setState(() {
                          _searchQuery = val;
                        });
                      },
                      decoration: AppTheme.inputDecoration(
                        hintText:
                            'Search inventory items by title, category, brand...',
                        prefixIcon: const Icon(Icons.search_rounded,
                            color: AppTheme.textMuted),
                      ),
                    ),
                    const SizedBox(height: 16),

                    OverflowBar(
                      alignment: MainAxisAlignment.spaceBetween,
                      spacing: 8,
                      overflowSpacing: 6,
                      children: [
                        const Text(
                          'Active Stock Items',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.navy,
                          ),
                        ),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(130, 40),
                            backgroundColor: AppTheme.blue,
                          ),
                          onPressed: _openPublishProduct,
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text('+ Publish Product',
                              style: TextStyle(
                                  fontSize: 12.5, fontWeight: FontWeight.w800)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ],
            body: StreamBuilder<List<Product>>(
              stream: sellerUid.isNotEmpty
                  ? _catalogService.watchSellerProducts(sellerUid)
                  : _catalogService.watchProducts(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Text(
                      'Error loading inventory: ${snapshot.error}',
                      style: const TextStyle(color: AppTheme.error),
                    ),
                  );
                }

                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final inventory = snapshot.data!;
                final filteredInventory = inventory.where((item) {
                  final q = _searchQuery.toLowerCase();
                  return item.title.toLowerCase().contains(q) ||
                      item.categoryName.toLowerCase().contains(q) ||
                      item.subcategoryName.toLowerCase().contains(q) ||
                      item.brand.toLowerCase().contains(q) ||
                      item.modelNumber.toLowerCase().contains(q);
                }).toList();

                if (filteredInventory.isEmpty) {
                  return const Center(
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.inventory_2_outlined,
                              size: 56, color: AppTheme.textMuted),
                          SizedBox(height: 12),
                          Text(
                            'No inventory items found.',
                            style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.navy),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Click "+ Publish Product" to add items to your catalogue.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                fontSize: 12, color: AppTheme.textMuted),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return GridView.builder(
                  itemCount: filteredInventory.length,
                  gridDelegate: ProductGridLayout(
                    textScaler: MediaQuery.textScalerOf(context),
                    spacing: 14,
                    baseHeight: 260,
                  ),
                  itemBuilder: (context, index) {
                    final item = filteredInventory[index];
                    final isLowStock = item.stockCount < 50;

                    return Container(
                      padding: const EdgeInsets.all(12),
                      decoration: AppTheme.cardDecoration(borderRadius: 20),
                      child: InkWell(
                        onTap: () {
                          if (widget.onSelectProduct != null) {
                            widget.onSelectProduct!(item);
                          }
                        },
                        borderRadius: BorderRadius.circular(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Icon / Image Box
                            Expanded(
                              child: Container(
                                width: double.infinity,
                                decoration: BoxDecoration(
                                  color: AppTheme.surfaceElevated,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Center(
                                  child: Text(item.emoji,
                                      style: const TextStyle(fontSize: 34)),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),

                            // Status Badge
                            OverflowBar(
                              alignment: MainAxisAlignment.spaceBetween,
                              spacing: 8,
                              overflowSpacing: 6,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: isLowStock
                                        ? const Color(0xFFFEF3C7)
                                        : const Color(0xFFECFDF5),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    isLowStock ? 'LOW STOCK' : 'IN STOCK',
                                    style: TextStyle(
                                      fontSize: 9,
                                      fontWeight: FontWeight.w800,
                                      color: isLowStock
                                          ? AppTheme.warning
                                          : AppTheme.success,
                                    ),
                                  ),
                                ),
                                Text(
                                  '${item.stockCount} ${item.unit}s',
                                  style: const TextStyle(
                                      fontSize: 10,
                                      color: AppTheme.textMuted,
                                      fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),

                            Text(
                              item.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.navy,
                              ),
                            ),
                            if (item.subcategoryName.isNotEmpty)
                              Text(
                                item.subcategoryName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: AppTheme.textMuted,
                                ),
                              ),
                            const SizedBox(height: 2),

                            Text(
                              'Rs ${item.price.toStringAsFixed(0)}',
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w900,
                                color: AppTheme.blue,
                              ),
                            ),
                            const SizedBox(height: 6),

                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton(
                                    style: OutlinedButton.styleFrom(
                                      minimumSize: const Size.fromHeight(30),
                                      padding: EdgeInsets.zero,
                                    ),
                                    onPressed: () =>
                                        _showEditProductDialog(item),
                                    child: const Text('Edit',
                                        style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w700)),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: OutlinedButton(
                                    style: OutlinedButton.styleFrom(
                                      minimumSize: const Size.fromHeight(30),
                                      padding: EdgeInsets.zero,
                                    ),
                                    onPressed: () async {
                                      await _catalogService.updateStock(
                                          item.id, item.stockCount + 50);
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                              content: Text(
                                                  'Added +50 ${item.unit}s to ${item.title}')),
                                        );
                                      }
                                    },
                                    child: const Text('+ Stock',
                                        style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w700)),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
