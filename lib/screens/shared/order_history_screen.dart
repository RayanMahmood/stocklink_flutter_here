import 'package:material_ui/material_ui.dart';
import 'orders_screen.dart';
import '../../models/models.dart';

class OrderHistoryScreen extends StatelessWidget {
  final UserRole userRole;
  final VoidCallback? onBack;

  const OrderHistoryScreen({
    super.key,
    required this.userRole,
    this.onBack,
  });

  @override
  Widget build(BuildContext context) => OrdersScreen(onBack: onBack);
}
