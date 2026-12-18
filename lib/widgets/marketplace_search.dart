import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Keeps the displayed query and the results in sync when search is cleared.
class MarketplaceSearch extends StatefulWidget {
  const MarketplaceSearch(
      {super.key, required this.hint, required this.onChanged});
  final String hint;
  final ValueChanged<String> onChanged;

  @override
  State<MarketplaceSearch> createState() => _MarketplaceSearchState();
}

class _MarketplaceSearchState extends State<MarketplaceSearch> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
        controller: _controller,
        textInputAction: TextInputAction.search,
        onChanged: (value) {
          setState(() {});
          widget.onChanged(value.trim());
        },
        decoration: AppTheme.inputDecoration(
          hintText: widget.hint,
          prefixIcon: const Icon(Icons.search_rounded, color: AppTheme.blue),
          suffixIcon: _controller.text.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Clear search',
                  icon: const Icon(Icons.close_rounded, size: 20),
                  onPressed: () {
                    setState(_controller.clear);
                    widget.onChanged('');
                  },
                ),
        ),
      );
}
