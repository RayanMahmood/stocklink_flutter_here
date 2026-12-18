import 'responsive_layout.dart';
import 'package:material_ui/material_ui.dart';
import '../models/category_model.dart';
import '../models/models.dart';
import '../services/catalog_service.dart';
import '../theme/app_theme.dart';
import 'category_picker_field.dart';

void showAddProductModal(
  BuildContext context, {
  required String supplierName,
  Function(Product product)? onProductAdded,
}) {
  final catalogService = CatalogService();
  final titleController = TextEditingController();
  final brandController = TextEditingController();
  final modelController = TextEditingController();
  final priceController = TextEditingController(text: '45000');
  final stockController = TextEditingController(text: '100');
  final minQtyController = TextEditingController(text: '1');
  final descController = TextEditingController();

  CategoryItem? selectedCategory;
  SubcategoryItem? selectedSubcategory;
  String selectedUnit = 'piece';
  bool isAvailable = true;
  bool isSubmitting = false;

  final units = [
    'piece',
    'carton',
    'box',
    'pack',
    'kg',
    'litre',
    'sack',
    'set',
    'unit',
    'pair',
    'pallet'
  ];

  showDialog(
    context: context,
    builder: (context) {
      return StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            insetPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            title: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back_rounded,
                      color: AppTheme.navy),
                  onPressed: () => Navigator.pop(context),
                  tooltip: 'Back',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.post_add_rounded,
                    color: AppTheme.blue, size: 24),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'New listing',
                        style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            color: AppTheme.navy),
                      ),
                      Text(
                        'Supplier: $supplierName',
                        style: const TextStyle(
                            fontSize: 11.5,
                            color: AppTheme.textMuted,
                            fontWeight: FontWeight.normal),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            content: SizedBox(
              width: 480,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Product Title *',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textMuted)),
                    const SizedBox(height: 4),
                    TextField(
                      controller: titleController,
                      decoration: AppTheme.inputDecoration(
                          hintText: 'e.g. NVidia RTX 4080 GPU or iPhone 15'),
                    ),
                    const SizedBox(height: 12),

                    // 40-Category Picker
                    CategoryPickerField(
                      selectedCategory: selectedCategory,
                      selectedSubcategory: selectedSubcategory,
                      enabled: !isSubmitting,
                      onCategorySelected: (cat) {
                        setDialogState(() {
                          selectedCategory = cat;
                          selectedSubcategory = null;
                        });
                      },
                      onSubcategorySelected: (sub) {
                        setDialogState(() {
                          selectedSubcategory = sub;
                        });
                      },
                    ),
                    const SizedBox(height: 12),

                    ResponsiveTiles(
                      minimumTileWidth: 165,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Brand',
                                style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.textMuted)),
                            const SizedBox(height: 4),
                            TextField(
                              controller: brandController,
                              decoration: AppTheme.inputDecoration(
                                  hintText: 'e.g. Asus'),
                            ),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Model Number',
                                style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.textMuted)),
                            const SizedBox(height: 4),
                            TextField(
                              controller: modelController,
                              decoration: AppTheme.inputDecoration(
                                  hintText: 'e.g. RTX-4080'),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    ResponsiveTiles(
                      minimumTileWidth: 165,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Price (Rs) *',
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
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Stock Quantity *',
                                style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.textMuted)),
                            const SizedBox(height: 4),
                            TextField(
                              controller: stockController,
                              keyboardType: TextInputType.number,
                              decoration:
                                  AppTheme.inputDecoration(hintText: '100'),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    ResponsiveTiles(
                      minimumTileWidth: 165,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Min Order Qty *',
                                style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.textMuted)),
                            const SizedBox(height: 4),
                            TextField(
                              controller: minQtyController,
                              keyboardType: TextInputType.number,
                              decoration:
                                  AppTheme.inputDecoration(hintText: '1'),
                            ),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Product Unit *',
                                style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.textMuted)),
                            const SizedBox(height: 4),
                            DropdownButtonFormField<String>(
                              initialValue: selectedUnit,
                              isExpanded: true,
                              decoration:
                                  AppTheme.inputDecoration(hintText: 'Unit'),
                              items: units
                                  .map((u) => DropdownMenuItem(
                                        value: u,
                                        child: Text(u),
                                      ))
                                  .toList(),
                              onChanged: (val) {
                                if (val != null) {
                                  setDialogState(() => selectedUnit = val);
                                }
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    const Text('Description and specifications',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textMuted)),
                    const SizedBox(height: 4),
                    TextField(
                      controller: descController,
                      maxLines: 2,
                      decoration: AppTheme.inputDecoration(
                          hintText:
                              'Enter technical specifications & details...'),
                    ),
                    const SizedBox(height: 10),

                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Availability Status',
                          style: TextStyle(
                              fontSize: 13, fontWeight: FontWeight.bold)),
                      subtitle: Text(
                        isAvailable ? 'In Stock' : 'Out of Stock',
                        style: const TextStyle(fontSize: 11),
                      ),
                      value: isAvailable,
                      activeThumbColor: AppTheme.teal,
                      onChanged: (val) {
                        setDialogState(() => isAvailable = val);
                      },
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: isSubmitting ? null : () => Navigator.pop(context),
                child: const Text('Cancel',
                    style: TextStyle(
                        color: AppTheme.textMuted,
                        fontWeight: FontWeight.w600)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.blue,
                  minimumSize: const Size(140, 42),
                ),
                onPressed: isSubmitting
                    ? null
                    : () async {
                        final title = titleController.text.trim();
                        if (title.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Please enter a product title.'),
                              backgroundColor: AppTheme.error,
                            ),
                          );
                          return;
                        }

                        if (selectedCategory == null ||
                            selectedSubcategory == null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                  'Please select category and subcategory.'),
                              backgroundColor: AppTheme.warning,
                            ),
                          );
                          return;
                        }

                        setDialogState(() => isSubmitting = true);

                        final price =
                            double.tryParse(priceController.text) ?? 45000.0;
                        final stock = int.tryParse(stockController.text) ?? 100;
                        final minQty = int.tryParse(minQtyController.text) ?? 1;
                        final desc = descController.text.trim().isEmpty
                            ? 'Verified wholesale product.'
                            : descController.text.trim();

                        final newProduct = Product(
                          id: '',
                          title: title,
                          supplierName: supplierName,
                          price: price,
                          stockCount: stock,
                          minimumQuantity: minQty,
                          unit: selectedUnit,
                          categoryId: selectedCategory!.id,
                          categoryName: selectedCategory!.name,
                          subcategoryId: selectedSubcategory!.id,
                          subcategoryName: selectedSubcategory!.name,
                          brand: brandController.text.trim(),
                          modelNumber: modelController.text.trim(),
                          category: selectedCategory!.name,
                          emoji: selectedCategory!.icon,
                          description: desc,
                          isAvailable: isAvailable,
                        );

                        try {
                          await catalogService.createProduct(newProduct);
                          if (onProductAdded != null) {
                            onProductAdded(newProduct);
                          }
                          if (context.mounted) {
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                    'Successfully published "$title" under $supplierName!'),
                                backgroundColor: AppTheme.success,
                              ),
                            );
                          }
                        } catch (e) {
                          setDialogState(() => isSubmitting = false);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                    'Could not publish product: ${e.toString().replaceAll("Exception: ", "")}'),
                                backgroundColor: AppTheme.error,
                              ),
                            );
                          }
                        }
                      },
                child: isSubmitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Publish Product',
                        style: TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w800)),
              ),
            ],
          );
        },
      );
    },
  );
}
