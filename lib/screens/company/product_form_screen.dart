import '../../widgets/responsive_layout.dart';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import '../../widgets/stocklink_icon_tile.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../models/category_model.dart';
import '../../models/product.dart';
import '../../providers/session_provider.dart';
import '../../services/catalog_service.dart';
import '../../widgets/category_picker_field.dart';

class ProductFormScreen extends StatefulWidget {
  final Product? initialProduct;
  final VoidCallback? onBack;

  const ProductFormScreen({
    super.key,
    this.initialProduct,
    this.onBack,
  });

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  final _key = GlobalKey<FormState>();
  final _catalogService = CatalogService();
  final _picker = ImagePicker();

  final _name = TextEditingController();
  final _brand = TextEditingController();
  final _modelNumber = TextEditingController();
  final _description = TextEditingController();
  final _price = TextEditingController();
  final _stock = TextEditingController(text: '100');
  final _minimum = TextEditingController(text: '1');

  CategoryItem? _selectedCategory;
  SubcategoryItem? _selectedSubcategory;
  String? _categoryError;
  String? _subcategoryError;

  String _unit = 'piece';
  bool _isAvailable = true;

  XFile? _selectedImage;
  Uint8List? _imageBytes;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final p = widget.initialProduct;
    if (p != null) {
      _name.text = p.title;
      _brand.text = p.brand;
      _modelNumber.text = p.modelNumber;
      _description.text = p.description;
      final lowerPrice = (p.price * 0.95).roundToDouble();
      _price.text = lowerPrice > 0 ? lowerPrice.toStringAsFixed(0) : '';
      _stock.text = p.stockCount > 0 ? p.stockCount.toString() : '100';
      _minimum.text = p.minimumQuantity.toString();
      _unit = p.unit;

      if (p.categoryId.isNotEmpty || p.categoryName.isNotEmpty) {
        final matches = CategoryRepository.categories
            .where((c) =>
                c.id == p.categoryId ||
                c.name.toLowerCase() == p.categoryName.toLowerCase())
            .toList();
        if (matches.isNotEmpty) {
          _selectedCategory = matches.first;
          if (p.subcategoryId.isNotEmpty) {
            final subMatches = _selectedCategory!.subcategories
                .where((s) => s.id == p.subcategoryId)
                .toList();
            if (subMatches.isNotEmpty) {
              _selectedSubcategory = subMatches.first;
            }
          }
        }
      }
    }
  }

  final _units = const [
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
    'pallet',
  ];

  @override
  void dispose() {
    _name.dispose();
    _brand.dispose();
    _modelNumber.dispose();
    _description.dispose();
    _price.dispose();
    _stock.dispose();
    _minimum.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final image = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );

      if (image == null) return;
      final bytes = await image.readAsBytes();

      if (!mounted) return;
      setState(() {
        _selectedImage = image;
        _imageBytes = bytes;
      });
    } catch (e) {
      _showMessage('Could not select image: $e');
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _save() async {
    setState(() {
      _categoryError =
          _selectedCategory == null ? 'Please select a main category' : null;
      _subcategoryError =
          _selectedSubcategory == null ? 'Please select a subcategory' : null;
    });

    if (!_key.currentState!.validate() ||
        _selectedCategory == null ||
        _selectedSubcategory == null) {
      _showMessage('Please complete all required fields.');
      return;
    }

    final user = context.read<SessionProvider>().profile;
    if (user == null) {
      _showMessage('Please sign in before publishing a product.');
      return;
    }

    setState(() => _busy = true);

    try {
      final product = Product(
        id: '',
        name: _name.text.trim(),
        categoryId: _selectedCategory!.id,
        categoryName: _selectedCategory!.name,
        subcategoryId: _selectedSubcategory!.id,
        subcategoryName: _selectedSubcategory!.name,
        brand: _brand.text.trim(),
        modelNumber: _modelNumber.text.trim(),
        description: _description.text.trim(),
        imageUrl: '',
        emoji: _selectedCategory!.icon,
        sellerId: user.uid,
        sellerName:
            user.businessName.isEmpty ? user.displayName : user.businessName,
        sellerRole: user.role,
        price: double.parse(_price.text.trim()),
        stock: int.parse(_stock.text.trim()),
        minimumQuantity: int.parse(_minimum.text.trim()),
        unit: _unit,
        isAvailable: _isAvailable,
      );

      await _catalogService.createProduct(
        product,
        image: _selectedImage,
      );

      if (!mounted) return;
      _showMessage('Product published successfully to marketplace!');
      Navigator.pop(context);
    } catch (e) {
      _showMessage(
          'Could not publish product: ${e.toString().replaceAll("Exception: ", "")}');
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  String? _validateText(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'This field is required';
    }
    return null;
  }

  String? _validatePrice(String? value) {
    final price = double.tryParse(value?.trim() ?? '');
    if (price == null || !price.isFinite || price <= 0) {
      return 'Enter a valid price greater than zero';
    }
    return null;
  }

  String? _validateInteger(
    String? value, {
    required String label,
    required int minimum,
  }) {
    final number = int.tryParse(value?.trim() ?? '');
    if (number == null || number < minimum) {
      return '$label must be a whole number of at least $minimum';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const StockLinkScreenTitle('New listing',
            icon: Icons.add_box_rounded),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          tooltip: 'Back to previous screen',
          onPressed: () {
            if (widget.onBack != null) {
              widget.onBack!();
            } else if (Navigator.canPop(context)) {
              Navigator.pop(context);
            }
          },
        ),
      ),
      body: SafeArea(
        child: Form(
          key: _key,
          child: ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.all(phoneGutter(context)),
            children: [
              const Text(
                'Product details',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.navy,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Add a photo, choose a category and set your wholesale price.',
                style: TextStyle(fontSize: 13, color: AppTheme.textMuted),
              ),
              const SizedBox(height: 20),

              // Image preview box
              InkWell(
                onTap: _busy ? null : _pickImage,
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  height: 180,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceElevated,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppTheme.border),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: _imageBytes == null
                      ? Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              _selectedCategory?.icon ?? '📦',
                              style: const TextStyle(fontSize: 42),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Select Product Picture',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: AppTheme.navy,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Tap to choose image from gallery (optional)',
                              style: TextStyle(
                                  fontSize: 12, color: AppTheme.textMuted),
                            ),
                          ],
                        )
                      : Image.memory(
                          _imageBytes!,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => const Center(
                            child: Text('Could not preview image'),
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 10),

              OutlinedButton.icon(
                onPressed: _busy ? null : _pickImage,
                icon: const Icon(Icons.photo_library_outlined, size: 18),
                label: Text(
                  _selectedImage == null
                      ? 'Choose Product Image'
                      : 'Change Selected Picture',
                ),
              ),
              const SizedBox(height: 20),

              // Product Name
              _field(
                _name,
                'Product Title / Item Name *',
                Icons.shopping_bag_outlined,
                hint: 'e.g. NVidia GeForce RTX 4080 Super 16GB GPU',
                validator: _validateText,
              ),
              const SizedBox(height: 16),

              // 40-Category & Subcategory Searchable Selectors
              CategoryPickerField(
                selectedCategory: _selectedCategory,
                selectedSubcategory: _selectedSubcategory,
                categoryErrorText: _categoryError,
                subcategoryErrorText: _subcategoryError,
                enabled: !_busy,
                onCategorySelected: (cat) {
                  setState(() {
                    _selectedCategory = cat;
                    _selectedSubcategory = null; // Reset subcategory on change
                    _categoryError = null;
                    _subcategoryError = null;
                  });
                },
                onSubcategorySelected: (sub) {
                  setState(() {
                    _selectedSubcategory = sub;
                    _subcategoryError = null;
                  });
                },
              ),
              const SizedBox(height: 16),

              // Brand & Model Row
              ResponsiveTiles(
                minimumTileWidth: 182,
                children: [
                  _field(
                    _brand,
                    'Brand Name',
                    Icons.branding_watermark_outlined,
                    hint: 'e.g. Asus, Apple, Dell',
                    required: false,
                  ),
                  _field(
                    _modelNumber,
                    'Model Number',
                    Icons.numbers_rounded,
                    hint: 'e.g. ROG-STRIX-RTX4080',
                    required: false,
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Description
              _field(
                _description,
                'Product Description & Specs',
                Icons.description_outlined,
                maxLines: 3,
                required: false,
                hint:
                    'Technical specifications, warranty terms, and packaging details...',
              ),
              const SizedBox(height: 14),

              const Divider(height: 32),
              Text('Pricing and stock',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 14),
              // Wholesale Price
              _field(
                _price,
                'Price per unit (PKR) *',
                Icons.attach_money_rounded,
                keyboard: const TextInputType.numberWithOptions(decimal: true),
                hint: 'e.g. 45000',
                validator: _validatePrice,
              ),
              const SizedBox(height: 14),

              // Selling Unit Dropdown
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _unit,
                decoration: const InputDecoration(
                  labelText: 'Product Unit *',
                  prefixIcon: Icon(Icons.straighten_rounded),
                ),
                borderRadius: BorderRadius.circular(16),
                items: _units
                    .map(
                      (val) => DropdownMenuItem(
                        value: val,
                        child: Text(val),
                      ),
                    )
                    .toList(),
                onChanged: _busy
                    ? null
                    : (val) {
                        if (val != null) setState(() => _unit = val);
                      },
              ),
              const SizedBox(height: 14),

              // MOQ & Initial Stock Row
              ResponsiveTiles(
                minimumTileWidth: 182,
                children: [
                  _field(
                    _minimum,
                    'Min Order Qty *',
                    Icons.tune_rounded,
                    keyboard: TextInputType.number,
                    validator: (val) => _validateInteger(
                      val,
                      label: 'Min. Qty',
                      minimum: 1,
                    ),
                  ),
                  _field(
                    _stock,
                    'Available Stock *',
                    Icons.inventory_2_outlined,
                    keyboard: TextInputType.number,
                    validator: (val) => _validateInteger(
                      val,
                      label: 'Stock',
                      minimum: 0,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Availability Status Switch
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Available to order',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppTheme.navy,
                    fontSize: 14,
                  ),
                ),
                subtitle: Text(
                  _isAvailable
                      ? 'In Stock & Available for Marketplace Orders'
                      : 'Currently Out of Stock / Hidden',
                  style:
                      const TextStyle(fontSize: 12, color: AppTheme.textMuted),
                ),
                value: _isAvailable,
                activeThumbColor: AppTheme.teal,
                onChanged: _busy
                    ? null
                    : (val) {
                        setState(() => _isAvailable = val);
                      },
              ),
              const SizedBox(height: 26),

              // Submit Button
              SizedBox(
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _busy ? null : _save,
                  icon: _busy
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.cloud_upload_rounded),
                  label: Text(
                    _busy
                        ? 'Publishing Product...'
                        : 'Publish Product to Marketplace',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label,
    IconData icon, {
    bool required = true,
    int maxLines = 1,
    TextInputType keyboard = TextInputType.text,
    String? hint,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboard,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon),
      ),
      validator: validator ?? (required ? _validateText : null),
    );
  }
}
