import 'package:material_ui/material_ui.dart';
import '../../widgets/stocklink_icon_tile.dart';
import '../../widgets/responsive_layout.dart';
import '../../models/category_model.dart';
import '../../models/models.dart';
import '../../services/catalog_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/product_grid_card.dart';

class CatalogScreen extends StatefulWidget {
  final UserRole viewerRole;
  final Function(Product)? onSelectProduct;
  final Function(Product)? onAddToCart;
  final VoidCallback? onBack;

  const CatalogScreen({
    super.key,
    this.viewerRole = UserRole.shopkeeper,
    this.onSelectProduct,
    this.onAddToCart,
    this.onBack,
  });

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  final CatalogService _catalogService = CatalogService();
  String _searchQuery = '';
  CategoryItem? _selectedCategory;
  SubcategoryItem? _selectedSubcategory;

  String _getCatalogTitle() {
    switch (widget.viewerRole) {
      case UserRole.shopkeeper:
        return 'Wholesale Market (Supplied by Wholesalers)';
      case UserRole.wholesaler:
        return 'Manufacturer Market (Supplied by Companies)';
      case UserRole.company:
        return 'Company Published Hardware Catalog';
      default:
        return 'Electronics & Tech Marketplace';
    }
  }

  void _showCategoryPicker(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        String filterQuery = '';
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final categories = CategoryRepository.categories;
            final filtered = categories.where((cat) {
              final q = filterQuery.toLowerCase();
              return cat.name.toLowerCase().contains(q) ||
                  cat.subcategories
                      .any((sub) => sub.name.toLowerCase().contains(q));
            }).toList();

            return DraggableScrollableSheet(
              initialChildSize: 0.85,
              minChildSize: 0.5,
              maxChildSize: 0.95,
              builder: (context, scrollController) {
                return Container(
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius:
                        BorderRadius.vertical(top: Radius.circular(24)),
                  ),
                  child: Column(
                    children: [
                      const SizedBox(height: 12),
                      Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: OverflowBar(
                          alignment: MainAxisAlignment.spaceBetween,
                          spacing: 8,
                          overflowSpacing: 6,
                          children: [
                            const Text(
                              'Filter by Main Category',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.navy,
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.close_rounded),
                              onPressed: () => Navigator.pop(context),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: TextField(
                          onChanged: (val) =>
                              setSheetState(() => filterQuery = val),
                          decoration: AppTheme.inputDecoration(
                            hintText: 'Search 40 categories...',
                            prefixIcon: const Icon(Icons.search_rounded,
                                color: AppTheme.textMuted),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      ListTile(
                        leading: const Icon(Icons.apps_rounded,
                            color: AppTheme.blue),
                        title: const Text(
                          'All Categories',
                          style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppTheme.navy),
                        ),
                        trailing: _selectedCategory == null
                            ? const Icon(Icons.check_circle_rounded,
                                color: AppTheme.blue)
                            : null,
                        onTap: () {
                          setState(() {
                            _selectedCategory = null;
                            _selectedSubcategory = null;
                          });
                          Navigator.pop(context);
                        },
                      ),
                      const Divider(height: 1),
                      Expanded(
                        child: ListView.separated(
                          controller: scrollController,
                          itemCount: filtered.length,
                          separatorBuilder: (_, __) =>
                              const Divider(height: 1, indent: 64),
                          itemBuilder: (context, index) {
                            final cat = filtered[index];
                            final isSel = _selectedCategory?.id == cat.id;

                            return ListTile(
                              leading: Text(cat.icon,
                                  style: const TextStyle(fontSize: 22)),
                              title: Text(
                                cat.name,
                                style: TextStyle(
                                  fontWeight:
                                      isSel ? FontWeight.w900 : FontWeight.w700,
                                  color: isSel ? AppTheme.blue : AppTheme.navy,
                                ),
                              ),
                              subtitle: Text(
                                '${cat.subcategories.length} subcategories',
                                style: const TextStyle(
                                    fontSize: 12, color: AppTheme.textMuted),
                              ),
                              trailing: isSel
                                  ? const Icon(Icons.check_circle_rounded,
                                      color: AppTheme.blue)
                                  : const Icon(Icons.chevron_right_rounded,
                                      color: AppTheme.border),
                              onTap: () {
                                setState(() {
                                  _selectedCategory = cat;
                                  _selectedSubcategory = null;
                                });
                                Navigator.pop(context);
                              },
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  void _showSubcategoryPicker(BuildContext context) {
    if (_selectedCategory == null) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        String subFilterQuery = '';
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final subs = _selectedCategory!.subcategories;
            final filtered = subs.where((sub) {
              return sub.name
                  .toLowerCase()
                  .contains(subFilterQuery.toLowerCase());
            }).toList();

            return DraggableScrollableSheet(
              initialChildSize: 0.75,
              minChildSize: 0.4,
              maxChildSize: 0.9,
              builder: (context, scrollController) {
                return Container(
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius:
                        BorderRadius.vertical(top: Radius.circular(24)),
                  ),
                  child: Column(
                    children: [
                      const SizedBox(height: 12),
                      Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                '${_selectedCategory!.name} Subcategories',
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.navy,
                                ),
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.close_rounded),
                              onPressed: () => Navigator.pop(context),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: TextField(
                          onChanged: (val) =>
                              setSheetState(() => subFilterQuery = val),
                          decoration: AppTheme.inputDecoration(
                            hintText: 'Search subcategories...',
                            prefixIcon: const Icon(Icons.search_rounded,
                                color: AppTheme.textMuted),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      ListTile(
                        leading: const Icon(Icons.clear_all_rounded,
                            color: AppTheme.teal),
                        title: const Text('All Subcategories',
                            style: TextStyle(fontWeight: FontWeight.bold)),
                        trailing: _selectedSubcategory == null
                            ? const Icon(Icons.check_circle_rounded,
                                color: AppTheme.teal)
                            : null,
                        onTap: () {
                          setState(() {
                            _selectedSubcategory = null;
                          });
                          Navigator.pop(context);
                        },
                      ),
                      const Divider(height: 1),
                      Expanded(
                        child: ListView.separated(
                          controller: scrollController,
                          itemCount: filtered.length,
                          separatorBuilder: (_, __) =>
                              const Divider(height: 1, indent: 20),
                          itemBuilder: (context, index) {
                            final sub = filtered[index];
                            final isSel = _selectedSubcategory?.id == sub.id;

                            return ListTile(
                              title: Text(
                                sub.name,
                                style: TextStyle(
                                  fontWeight:
                                      isSel ? FontWeight.w800 : FontWeight.w600,
                                  color: isSel ? AppTheme.teal : AppTheme.navy,
                                ),
                              ),
                              trailing: isSel
                                  ? const Icon(Icons.check_circle_rounded,
                                      color: AppTheme.teal)
                                  : null,
                              onTap: () {
                                setState(() {
                                  _selectedSubcategory = sub;
                                });
                                Navigator.pop(context);
                              },
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {

    return Scaffold(
      appBar: AppBar(
        title: StockLinkScreenTitle(_getCatalogTitle(), icon: Icons.grid_view_rounded),
        leading: widget.onBack != null
            ? IconButton(
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: widget.onBack,
              )
            : null,
      ),
      body: StreamBuilder<List<Product>>(
        stream: _catalogService.watchProducts(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text('Could not load catalog: ${snapshot.error}',
                    style: const TextStyle(color: AppTheme.error)),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final dbProducts = snapshot.data!;

          final filteredProducts = dbProducts.where((p) {
            final query = _searchQuery.toLowerCase();
            final matchesQuery = p.title.toLowerCase().contains(query) ||
                p.supplierName.toLowerCase().contains(query) ||
                p.brand.toLowerCase().contains(query) ||
                p.modelNumber.toLowerCase().contains(query) ||
                p.categoryName.toLowerCase().contains(query) ||
                p.subcategoryName.toLowerCase().contains(query);

            bool matchesCategory = true;
            if (_selectedCategory != null) {
              matchesCategory = p.categoryId == _selectedCategory!.id ||
                  p.categoryName.toLowerCase() ==
                      _selectedCategory!.name.toLowerCase() ||
                  p.category.toLowerCase() ==
                      _selectedCategory!.name.toLowerCase();
            }

            bool matchesSubcategory = true;
            if (_selectedSubcategory != null) {
              matchesSubcategory =
                  p.subcategoryId == _selectedSubcategory!.id ||
                      p.subcategoryName.toLowerCase() ==
                          _selectedSubcategory!.name.toLowerCase();
            }

            return matchesQuery && matchesCategory && matchesSubcategory;
          }).toList();

          return SafeArea(
            child: Padding(
              padding: EdgeInsets.all(phoneGutter(context)),
              child: CustomScrollView(
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                slivers: [
                  SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Search Input
                        TextField(
                          onChanged: (val) {
                            setState(() {
                              _searchQuery = val;
                            });
                          },
                          decoration: AppTheme.inputDecoration(
                            hintText:
                                'Search products, brands, model numbers, or suppliers...',
                            prefixIcon: const Icon(Icons.search_rounded,
                                color: AppTheme.textMuted),
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Category & Subcategory Filter Bar
                        ResponsiveTiles(
                          minimumTileWidth: 160,
                          children: [
                            // Main category
                            InkWell(
                                onTap: () => _showCategoryPicker(context),
                                borderRadius: BorderRadius.circular(12),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 10),
                                  decoration: BoxDecoration(
                                    color: _selectedCategory != null
                                        ? AppTheme.blue.withValues(alpha: 0.1)
                                        : AppTheme.surfaceElevated,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: _selectedCategory != null
                                          ? AppTheme.blue
                                          : AppTheme.border,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Text(_selectedCategory?.icon ?? '📦',
                                          style: const TextStyle(fontSize: 16)),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          _selectedCategory?.name ?? 'All Categories',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.bold,
                                            color: _selectedCategory != null
                                                ? AppTheme.blue
                                                : AppTheme.navy,
                                          ),
                                        ),
                                      ),
                                      const Icon(Icons.arrow_drop_down_rounded,
                                          color: AppTheme.navy),
                                    ],
                                  ),
                                ),
                              ),
                            // Subcategory
                            InkWell(
                                onTap: _selectedCategory == null
                                    ? null
                                    : () => _showSubcategoryPicker(context),
                                borderRadius: BorderRadius.circular(12),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 10),
                                  decoration: BoxDecoration(
                                    color: _selectedSubcategory != null
                                        ? AppTheme.teal.withValues(alpha: 0.1)
                                        : (_selectedCategory == null
                                            ? Colors.grey.shade100
                                            : AppTheme.surfaceElevated),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: _selectedSubcategory != null
                                          ? AppTheme.teal
                                          : AppTheme.border,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.subdirectory_arrow_right_rounded,
                                        size: 16,
                                        color: _selectedCategory != null
                                            ? AppTheme.teal
                                            : AppTheme.textMuted,
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          _selectedSubcategory?.name ??
                                              (_selectedCategory == null
                                                  ? 'Subcategory'
                                                  : 'All Subcategories'),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.bold,
                                            color: _selectedSubcategory != null
                                                ? AppTheme.teal
                                                : (_selectedCategory != null
                                                    ? AppTheme.navy
                                                    : AppTheme.textMuted),
                                          ),
                                        ),
                                      ),
                                      const Icon(Icons.arrow_drop_down_rounded,
                                          color: AppTheme.navy),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 14),

                        // Active Filter Badges (if selected)
                        if (_selectedCategory != null ||
                            _selectedSubcategory != null) ...[
                          Row(
                            children: [
                              const Text('Active filter:',
                                  style: TextStyle(
                                      fontSize: 12, color: AppTheme.textMuted)),
                              const SizedBox(width: 6),
                              Expanded(
                                child: SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  child: Row(
                                    children: [
                                      if (_selectedCategory != null)
                                        Padding(
                                          padding: const EdgeInsets.only(right: 6),
                                          child: Chip(
                                            label: Text(
                                                'Category: ${_selectedCategory!.name}',
                                                style: const TextStyle(fontSize: 11)),
                                            deleteIcon:
                                                const Icon(Icons.close, size: 14),
                                            onDeleted: () {
                                              setState(() {
                                                _selectedCategory = null;
                                                _selectedSubcategory = null;
                                              });
                                            },
                                          ),
                                        ),
                                      if (_selectedSubcategory != null)
                                        Chip(
                                          label: Text(
                                              'Sub: ${_selectedSubcategory!.name}',
                                              style: const TextStyle(fontSize: 11)),
                                          deleteIcon:
                                              const Icon(Icons.close, size: 14),
                                          onDeleted: () {
                                            setState(() {
                                              _selectedSubcategory = null;
                                            });
                                          },
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                        ],
                      ],
                    ),
                  ),
                  if (filteredProducts.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24.0),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.storefront_outlined,
                                      size: 64, color: AppTheme.textMuted),
                                  const SizedBox(height: 16),
                                  Text(
                                    _selectedCategory != null
                                        ? 'No products available in ${_selectedCategory!.name}${_selectedSubcategory != null ? " (${_selectedSubcategory!.name})" : ""} yet.'
                                        : 'No products available in catalogue yet.',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: AppTheme.navy),
                                  ),
                                  const SizedBox(height: 8),
                                  const Text(
                                    'Approved company and wholesaler sellers will publish genuine wholesale listings here.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                        color: AppTheme.textMuted,
                                        fontSize: 13),
                                  ),
                                ],
                              ),
                            ),
                      ),
                    )
                  else
                    SliverGrid.builder(
                            itemCount: filteredProducts.length,
                            gridDelegate:
                                ProductGridLayout(
                              textScaler: MediaQuery.textScalerOf(context),
                              spacing: 14,
                              baseHeight: 292,
                            ),
                            itemBuilder: (context, index) {
                              final product = filteredProducts[index];

                              return ProductGridCard(
                                product: product,
                                onTap: () {
                                  if (widget.onSelectProduct != null) {
                                    widget.onSelectProduct!(product);
                                  }
                                },
                                onAddToCart: () {
                                  if (widget.onAddToCart != null) {
                                    widget.onAddToCart!(product);
                                  }
                                },
                              );
                            },
                          ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
