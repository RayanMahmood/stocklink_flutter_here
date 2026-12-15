import 'package:material_ui/material_ui.dart';
import '../../models/models.dart';
import 'product_form_screen.dart';

class PublishProductScreen extends StatelessWidget {
  final String supplierName;
  final VoidCallback? onBack;
  final Function(Product)? onProductPublished;

  const PublishProductScreen({
    super.key,
    this.supplierName = '',
    this.onBack,
    this.onProductPublished,
  });

  @override
  Widget build(BuildContext context) {
    return ProductFormScreen(
      onBack: onBack,
    );
  }
}
