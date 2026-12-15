import 'package:material_ui/material_ui.dart';
import '../models/category_model.dart';
import '../theme/app_theme.dart';

class CategoryPickerField extends StatelessWidget {
  final CategoryItem? selectedCategory;
  final SubcategoryItem? selectedSubcategory;
  final ValueChanged<CategoryItem> onCategorySelected;
  final ValueChanged<SubcategoryItem> onSubcategorySelected;
  final String? categoryErrorText;
  final String? subcategoryErrorText;
  final bool enabled;

  const CategoryPickerField({
    super.key,
    required this.selectedCategory,
    required this.selectedSubcategory,
    required this.onCategorySelected,
    required this.onSubcategorySelected,
    this.categoryErrorText,
    this.subcategoryErrorText,
    this.enabled = true,
  });

  void _showCategoryBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _CategorySearchSheet(
        selectedCategory: selectedCategory,
        onSelect: (cat) {
          Navigator.pop(context);
          onCategorySelected(cat);
        },
      ),
    );
  }

  void _showSubcategoryBottomSheet(BuildContext context) {
    if (selectedCategory == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a main category first.'),
          backgroundColor: AppTheme.warning,
        ),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _SubcategorySearchSheet(
        category: selectedCategory!,
        selectedSubcategory: selectedSubcategory,
        onSelect: (sub) {
          Navigator.pop(context);
          onSubcategorySelected(sub);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Main Category Selector Field
        const Text(
          'Main Category *',
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: AppTheme.navy,
          ),
        ),
        const SizedBox(height: 6),
        InkWell(
          onTap: enabled ? () => _showCategoryBottomSheet(context) : null,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: categoryErrorText != null
                    ? AppTheme.error
                    : (selectedCategory != null
                        ? AppTheme.blue
                        : AppTheme.border),
                width: selectedCategory != null ? 1.5 : 1.0,
              ),
            ),
            child: Row(
              children: [
                Text(
                  selectedCategory?.icon ?? '📦',
                  style: const TextStyle(fontSize: 18),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    selectedCategory?.name ?? 'Search & Choose Main Category',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: selectedCategory != null
                          ? FontWeight.w700
                          : FontWeight.w400,
                      color: selectedCategory != null
                          ? AppTheme.navy
                          : AppTheme.textMuted,
                    ),
                  ),
                ),
                const Icon(
                  Icons.search_rounded,
                  color: AppTheme.blue,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
        if (categoryErrorText != null) ...[
          const SizedBox(height: 4),
          Text(
            categoryErrorText!,
            style: const TextStyle(color: AppTheme.error, fontSize: 11.5),
          ),
        ],

        const SizedBox(height: 14),

        // Subcategory Selector Field
        const Text(
          'Subcategory *',
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: AppTheme.navy,
          ),
        ),
        const SizedBox(height: 6),
        InkWell(
          onTap: enabled ? () => _showSubcategoryBottomSheet(context) : null,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: selectedCategory == null
                  ? Colors.grey.shade100
                  : AppTheme.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: subcategoryErrorText != null
                    ? AppTheme.error
                    : (selectedSubcategory != null
                        ? AppTheme.teal
                        : AppTheme.border),
                width: selectedSubcategory != null ? 1.5 : 1.0,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.subdirectory_arrow_right_rounded,
                  color: selectedCategory != null
                      ? AppTheme.teal
                      : AppTheme.textMuted,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    selectedSubcategory?.name ??
                        (selectedCategory == null
                            ? 'Select main category first'
                            : 'Search & Choose Subcategory'),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: selectedSubcategory != null
                          ? FontWeight.w700
                          : FontWeight.w400,
                      color: selectedSubcategory != null
                          ? AppTheme.navy
                          : AppTheme.textMuted,
                    ),
                  ),
                ),
                const Icon(
                  Icons.arrow_drop_down_rounded,
                  color: AppTheme.navy,
                  size: 22,
                ),
              ],
            ),
          ),
        ),
        if (subcategoryErrorText != null) ...[
          const SizedBox(height: 4),
          Text(
            subcategoryErrorText!,
            style: const TextStyle(color: AppTheme.error, fontSize: 11.5),
          ),
        ],
      ],
    );
  }
}

class _CategorySearchSheet extends StatefulWidget {
  final CategoryItem? selectedCategory;
  final ValueChanged<CategoryItem> onSelect;

  const _CategorySearchSheet({
    required this.selectedCategory,
    required this.onSelect,
  });

  @override
  State<_CategorySearchSheet> createState() => _CategorySearchSheetState();
}

class _CategorySearchSheetState extends State<_CategorySearchSheet> {
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    final categories = CategoryRepository.categories;
    final filtered = categories.where((cat) {
      final query = _searchQuery.toLowerCase();
      final matchesName = cat.name.toLowerCase().contains(query);
      final matchesSub = cat.subcategories
          .any((sub) => sub.name.toLowerCase().contains(query));
      return matchesName || matchesSub;
    }).toList();

    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              // Sheet Drag Handle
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

              // Sheet Header
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: OverflowBar(
                  alignment: MainAxisAlignment.spaceBetween,
                  spacing: 8,
                  overflowSpacing: 6,
                  children: [
                    Text(
                      'Select Category (${CategoryRepository.totalCategories} Available)',
                      style: const TextStyle(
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

              // Search Input
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: TextField(
                  onChanged: (val) => setState(() => _searchQuery = val),
                  decoration: AppTheme.inputDecoration(
                    hintText: 'Search 40 product categories...',
                    prefixIcon: const Icon(Icons.search_rounded,
                        color: AppTheme.textMuted),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Category List
              Expanded(
                child: filtered.isEmpty
                    ? const Center(
                        child: Text(
                          'No categories match your search.',
                          style: TextStyle(color: AppTheme.textMuted),
                        ),
                      )
                    : ListView.separated(
                        controller: scrollController,
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) =>
                            const Divider(height: 1, indent: 64),
                        itemBuilder: (context, index) {
                          final cat = filtered[index];
                          final isSelected =
                              widget.selectedCategory?.id == cat.id;

                          return ListTile(
                            leading: Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? AppTheme.blue.withValues(alpha: 0.1)
                                    : AppTheme.surfaceElevated,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Center(
                                child: Text(cat.icon,
                                    style: const TextStyle(fontSize: 20)),
                              ),
                            ),
                            title: Text(
                              cat.name,
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: isSelected
                                    ? FontWeight.w900
                                    : FontWeight.w700,
                                color:
                                    isSelected ? AppTheme.blue : AppTheme.navy,
                              ),
                            ),
                            subtitle: Text(
                              '${cat.subcategories.length} subcategories',
                              style: const TextStyle(
                                  fontSize: 12, color: AppTheme.textMuted),
                            ),
                            trailing: isSelected
                                ? const Icon(Icons.check_circle_rounded,
                                    color: AppTheme.blue)
                                : const Icon(Icons.chevron_right_rounded,
                                    color: AppTheme.border),
                            onTap: () => widget.onSelect(cat),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SubcategorySearchSheet extends StatefulWidget {
  final CategoryItem category;
  final SubcategoryItem? selectedSubcategory;
  final ValueChanged<SubcategoryItem> onSelect;

  const _SubcategorySearchSheet({
    required this.category,
    required this.selectedSubcategory,
    required this.onSelect,
  });

  @override
  State<_SubcategorySearchSheet> createState() =>
      _SubcategorySearchSheetState();
}

class _SubcategorySearchSheetState extends State<_SubcategorySearchSheet> {
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    final subcategories = widget.category.subcategories;
    final filtered = subcategories.where((sub) {
      return sub.name.toLowerCase().contains(_searchQuery.toLowerCase());
    }).toList();

    return DraggableScrollableSheet(
      initialChildSize: 0.75,
      minChildSize: 0.4,
      maxChildSize: 0.9,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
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
                        '${widget.category.icon} ${widget.category.name} Subcategories',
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
                  onChanged: (val) => setState(() => _searchQuery = val),
                  decoration: AppTheme.inputDecoration(
                    hintText:
                        'Search subcategories in ${widget.category.name}...',
                    prefixIcon: const Icon(Icons.search_rounded,
                        color: AppTheme.textMuted),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: filtered.isEmpty
                    ? const Center(
                        child: Text(
                          'No subcategories match your search.',
                          style: TextStyle(color: AppTheme.textMuted),
                        ),
                      )
                    : ListView.separated(
                        controller: scrollController,
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) =>
                            const Divider(height: 1, indent: 20),
                        itemBuilder: (context, index) {
                          final sub = filtered[index];
                          final isSelected =
                              widget.selectedSubcategory?.id == sub.id;

                          return ListTile(
                            title: Text(
                              sub.name,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: isSelected
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                                color:
                                    isSelected ? AppTheme.teal : AppTheme.navy,
                              ),
                            ),
                            trailing: isSelected
                                ? const Icon(Icons.check_circle_rounded,
                                    color: AppTheme.teal)
                                : null,
                            onTap: () => widget.onSelect(sub),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}
