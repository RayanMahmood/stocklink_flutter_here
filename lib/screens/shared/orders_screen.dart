import '../../widgets/status_badge.dart';
import '../../widgets/stocklink_navigation.dart';
import '../../services/business_pdf.dart';
import 'package:material_ui/material_ui.dart';
import '../../widgets/stocklink_icon_tile.dart';

import '../../widgets/order_ratings.dart';
import '../../models/conduct_report.dart';
import 'conduct_reports_screen.dart';
import 'package:provider/provider.dart';

import '../../theme/app_theme.dart';
import '../../core/formatters.dart';
import '../../models/app_user.dart';
import '../../models/market_order.dart';
import '../../providers/cart_provider.dart';
import '../../services/catalog_service.dart';
import '../../providers/session_provider.dart';
import '../../services/order_service.dart';
import '../../widgets/empty_state.dart';
import 'order_map_screen.dart';

class OrdersScreen extends StatefulWidget {
  final VoidCallback? onBack;
  final VoidCallback? onHome;
  final VoidCallback? onTrack;
  final VoidCallback? onProfile;
  final int initialTab;
  final bool purchasesOnly;
  final MarketOrder? initialOrder;

  const OrdersScreen({
    super.key,
    this.onBack,
    this.onHome,
    this.onTrack,
    this.onProfile,
    this.initialTab = 0,
    this.purchasesOnly = false,
    this.initialOrder,
  });

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen>
    with SingleTickerProviderStateMixin {
  final OrderService _orderService = OrderService();
  late TabController _tabController;
  bool _actionBusy = false;

  // Filtering state
  String _cityFilter = '';
  String _dateFilter = 'All'; // 'All', 'Today', 'This Week', 'This Month'
  bool _newestFirst = true;

  @override
  void initState() {
    super.initState();
    _tabController =
        TabController(length: 3, initialIndex: widget.initialTab, vsync: this);
    final initialOrder = widget.initialOrder;
    if (initialOrder != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final uid = context.read<SessionProvider>().profile?.uid;
        if (uid == initialOrder.buyerId || uid == initialOrder.sellerId) {
          _showOrderDetails(context, initialOrder,
              uid == initialOrder.sellerId && !widget.purchasesOnly);
        }
      });
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  List<MarketOrder> _filterAndSortOrders(List<MarketOrder> orders) {
    var filtered = orders.where((o) {
      if (_cityFilter.isNotEmpty) {
        final query = _cityFilter.toLowerCase();
        final address = o.deliveryAddress.toLowerCase();
        final seller = o.sellerName.toLowerCase();
        final buyer = o.buyerName.toLowerCase();
        final business = o.buyerBusinessName.toLowerCase();
        final city = o.deliveryCity.toLowerCase();
        if (!address.contains(query) &&
            !seller.contains(query) &&
            !buyer.contains(query) &&
            !business.contains(query) &&
            !city.contains(query)) {
          return false;
        }
      }

      if (_dateFilter != 'All') {
        final now = DateTime.now();
        final orderDate = o.createdAt;
        if (_dateFilter == 'Today') {
          if (orderDate.year != now.year ||
              orderDate.month != now.month ||
              orderDate.day != now.day) {
            return false;
          }
        } else if (_dateFilter == 'This Week') {
          final difference = now.difference(orderDate).inDays;
          if (difference > 7 || difference < 0) return false;
        } else if (_dateFilter == 'This Month') {
          if (orderDate.year != now.year || orderDate.month != now.month) {
            return false;
          }
        }
      }

      return true;
    }).toList();

    filtered.sort((a, b) {
      if (_newestFirst) {
        return b.createdAt.compareTo(a.createdAt);
      } else {
        return a.createdAt.compareTo(b.createdAt);
      }
    });

    return filtered;
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'confirmed':
        return const Color(0xFF2563EB); // Blue
      case 'dispatched':
        return const Color(0xFF7C3AED); // Purple
      case 'delivered':
        return const Color(0xFF16A34A); // Green
      case 'cancelled':
        return const Color(0xFFDC2626); // Red
      case 'pending':
      default:
        return const Color(0xFFD97706); // Amber
    }
  }

  void _showAssignTransporterModal(
      BuildContext context, MarketOrder order) async {
    final eligible = _orderService.getEligibleTransporters(order);

    showDialog(
      context: context,
      builder: (ctx) => FutureBuilder<List<AppUser>>(
        future: eligible,
        builder: (ctx, snapshot) {
          if (snapshot.hasError) {
            return const AlertDialog(
              content: Text('Could not load eligible transporters.'),
            );
          }
          if (!snapshot.hasData) {
            return const AlertDialog(
                content: SizedBox(
                    height: 100,
                    child: Center(child: CircularProgressIndicator())));
          }

          final transporters = snapshot.data!;

          return AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.local_shipping_rounded,
                    color: AppTheme.blue, size: 24),
                SizedBox(width: 8),
                Expanded(
                  child: Text('Assign Transporter',
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                ),
              ],
            ),
            content: SizedBox(
              width: 440,
              child: transporters.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.symmetric(vertical: 20),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.warning_amber_rounded,
                              color: AppTheme.warning, size: 36),
                          SizedBox(height: 10),
                          Text(
                            'No approved transporters are available in the pickup or delivery city.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.navy),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      shrinkWrap: true,
                      itemCount: transporters.length,
                      itemBuilder: (ctx, i) {
                        final t = transporters[i];
                        return Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            leading: const CircleAvatar(
                              backgroundColor: Color(0xFFE7F4F1),
                              child: Icon(Icons.local_shipping,
                                  color: AppTheme.blue, size: 20),
                            ),
                            title: Text(
                              t.displayName.isNotEmpty
                                  ? t.displayName
                                  : t.email,
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 13.5),
                            ),
                            subtitle: Text(
                                'City: ${t.city} • Vehicle: ${t.vehicleNumber}'),
                            trailing: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                  minimumSize: const Size(70, 32)),
                              onPressed: () async {
                                Navigator.pop(ctx);
                                try {
                                  await _orderService.assignTransporterToOrder(
                                    orderId: order.id,
                                    transporter: t,
                                  );
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                            'Assigned ${t.displayName} (${t.city}) to Order #${order.id.substring(0, 8).toUpperCase()}!'),
                                        backgroundColor: AppTheme.success,
                                      ),
                                    );
                                  }
                                } catch (e) {
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                          content: Text('Assignment error: $e'),
                                          backgroundColor: AppTheme.error),
                                    );
                                  }
                                }
                              },
                              child: const Text('Assign',
                                  style: TextStyle(fontSize: 11.5)),
                            ),
                          ),
                        );
                      },
                    ),
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Cancel')),
            ],
          );
        },
      ),
    );
  }

  void _showInvoiceDialog(BuildContext context, MarketOrder order) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFE7F4F1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.factory_rounded,
                  color: AppTheme.blue, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'StockLink invoice',
                    style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 14,
                        color: AppTheme.navy),
                  ),
                  Text(
                    'Order #${order.id.substring(0, 8).toUpperCase()}',
                    style: const TextStyle(
                        fontSize: 11,
                        color: AppTheme.blue,
                        fontWeight: FontWeight.bold),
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Origin & Destination Card
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.background,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '📍 ORDER ROUTING & PARTIES',
                        style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w900,
                            color: AppTheme.textMuted),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('ORIGIN (SUPPLIER)',
                                    style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: AppTheme.blue)),
                                const SizedBox(height: 2),
                                Text(
                                  order.sellerName.isNotEmpty
                                      ? order.sellerName
                                      : "Company Supplier",
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 12.5,
                                      color: AppTheme.navy),
                                ),
                                const Text('StockLink Wholesale Network',
                                    style: TextStyle(
                                        fontSize: 11,
                                        color: AppTheme.textMuted)),
                              ],
                            ),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('DESTINATION (CUSTOMER)',
                                    style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: AppTheme.teal)),
                                const SizedBox(height: 2),
                                Text(
                                  order.buyerBusinessName.isNotEmpty
                                      ? order.buyerBusinessName
                                      : order.buyerName,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 12.5,
                                      color: AppTheme.navy),
                                ),
                                Text(
                                  'Contact: ${order.buyerPhone.isNotEmpty ? order.buyerPhone : "N/A"}',
                                  style: const TextStyle(
                                      fontSize: 11, color: AppTheme.textMuted),
                                ),
                                Text(
                                  'Address: ${order.deliveryAddress.isNotEmpty ? order.deliveryAddress : "Depot Pickup"} (${order.deliveryCity})',
                                  style: const TextStyle(
                                      fontSize: 11, color: AppTheme.textMuted),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                OverflowBar(
                  alignment: MainAxisAlignment.spaceBetween,
                  spacing: 8,
                  overflowSpacing: 6,
                  children: [
                    Text('Date: ${Formatters.date(order.createdAt)}',
                        style: const TextStyle(
                            fontSize: 11.5, color: AppTheme.textMuted)),
                    Text('Fulfillment: ${order.fulfillment.toUpperCase()}',
                        style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.blue)),
                  ],
                ),
                const Divider(height: 20),
                const Text('📦 Itemized Package Transcript & Billing',
                    style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 13,
                        color: AppTheme.navy)),
                const SizedBox(height: 8),
                ...order.items.map((item) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item['name'] ?? 'Item',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12.5,
                                      color: AppTheme.navy),
                                ),
                                Text(
                                  'Qty: ${item['quantity'] ?? 1} • Unit Price: ${Formatters.money((item['unitPrice'] as num? ?? 0).toDouble())}',
                                  style: const TextStyle(
                                      fontSize: 11, color: AppTheme.textMuted),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            Formatters.money(
                                (item['subtotal'] as num? ?? 0).toDouble()),
                            style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                                color: AppTheme.navy),
                          ),
                        ],
                      ),
                    )),
                const Divider(height: 20),
                OverflowBar(
                  alignment: MainAxisAlignment.spaceBetween,
                  spacing: 8,
                  overflowSpacing: 6,
                  children: [
                    const Text('Subtotal:',
                        style:
                            TextStyle(fontSize: 12, color: AppTheme.textMuted)),
                    Text(Formatters.money(order.subtotal),
                        style: const TextStyle(
                            fontSize: 12, fontWeight: FontWeight.bold)),
                  ],
                ),
                OverflowBar(
                  alignment: MainAxisAlignment.spaceBetween,
                  spacing: 8,
                  overflowSpacing: 6,
                  children: [
                    const Text('Delivery Charges:',
                        style:
                            TextStyle(fontSize: 12, color: AppTheme.textMuted)),
                    Text(Formatters.money(order.deliveryCharge),
                        style: const TextStyle(
                            fontSize: 12, fontWeight: FontWeight.bold)),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Expanded(
                      child: Text(
                        'Order total',
                        style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 14,
                            color: AppTheme.navy),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    FittedBox(
                      child: Text(
                        Formatters.money(order.total),
                        style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 16,
                            color: AppTheme.blue),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
          ElevatedButton.icon(
            onPressed: () => exportPdf(
                ctx, 'StockLink-${order.id}.pdf', () => invoicePdf(order)),
            icon: const Icon(Icons.print_rounded, size: 16),
            label: const Text('Export PDF'),
          ),
        ],
      ),
    );
  }

  Future<void> _performOrderAction(
    BuildContext context,
    MarketOrder order,
    String newStatus,
    String actionLabel,
  ) async {
    if (_actionBusy) return;
    final sheetRoute = ModalRoute.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('$actionLabel Order'),
        content: Text(
          'Are you sure you want to $actionLabel Order #${order.id.substring(0, 8).toUpperCase()}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('No'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: newStatus == 'cancelled'
                ? ElevatedButton.styleFrom(backgroundColor: Colors.red)
                : null,
            child: const Text('Yes, Proceed'),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted || _actionBusy) return;

    setState(() => _actionBusy = true);

    try {
      await _orderService.updateOrderStatus(
        order.id,
        newStatus,
        expectedStatus: order.status,
      );
      var message = 'Order status updated to $newStatus.';
      if (newStatus == 'confirmed' && order.fulfillment == 'delivery') {
        message = 'Order confirmed and available for transporters to accept.';
      }
      if (context.mounted && sheetRoute?.isCurrent == true) {
        Navigator.of(context).pop();
      }
      if (messenger.mounted) {
        messenger.showSnackBar(SnackBar(content: Text(message)));
      }
    } catch (error) {
      if (messenger.mounted) {
        messenger.showSnackBar(
            SnackBar(content: Text('Failed to update order: $error')));
      }
    } finally {
      if (mounted) setState(() => _actionBusy = false);
    }
  }

  Future<void> _deleteOrderAction(
      BuildContext context, MarketOrder order) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Order Permanently'),
        content: Text(
          'Are you sure you want to remove Order #${order.id.substring(0, 8).toUpperCase()} from records?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete Order'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _actionBusy = true);

    try {
      await _orderService.deleteOrder(order.id);
      if (context.mounted) {
        Navigator.pop(context); // Close bottom sheet
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Order #${order.id.substring(0, 8).toUpperCase()} removed permanently.',
            ),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to delete order: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _actionBusy = false);
    }
  }

  Widget _buildOrderProgressStepper(MarketOrder order) {
    final steps = ['pending', 'confirmed', 'dispatched', 'delivered'];
    final currentIdx =
        order.isCancelled ? -1 : steps.indexOf(order.status.toLowerCase());

    if (order.isCancelled) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFFEF2F2),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFFCA5A5)),
        ),
        child: const Row(
          children: [
            Icon(Icons.cancel_rounded, color: Color(0xFFDC2626), size: 20),
            SizedBox(width: 8),
            Text(
              'Order Cancelled',
              style: TextStyle(
                color: Color(0xFFB91C1C),
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
      decoration: BoxDecoration(
        color: AppTheme.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: steps.asMap().entries.map((entry) {
          final idx = entry.key;
          final stepName = entry.value;
          final isDone = idx <= currentIdx;
          final isCurrent = idx == currentIdx;

          return Expanded(
            child: Column(
              children: [
                Row(
                  children: [
                    if (idx > 0)
                      Expanded(
                        child: Container(
                          height: 3,
                          color: isDone ? AppTheme.blue : Colors.grey.shade300,
                        ),
                      ),
                    Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: isDone
                            ? (isCurrent ? AppTheme.blue : AppTheme.success)
                            : Colors.grey.shade300,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isDone ? Icons.check_rounded : Icons.circle,
                        size: 14,
                        color: Colors.white,
                      ),
                    ),
                    if (idx < steps.length - 1)
                      Expanded(
                        child: Container(
                          height: 3,
                          color: (idx < currentIdx)
                              ? AppTheme.blue
                              : Colors.grey.shade300,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  stepName.toUpperCase(),
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: isCurrent ? FontWeight.w900 : FontWeight.w600,
                    color: isDone ? AppTheme.navy : AppTheme.textMuted,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  void _showOrderDetails(
      BuildContext context, MarketOrder order, bool isSeller) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => StatefulBuilder(
        builder: (ctx, setBottomSheetState) => DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.8,
          maxChildSize: 0.95,
          minChildSize: 0.4,
          builder: (context, scrollController) => ListView(
            controller: scrollController,
            padding: const EdgeInsets.all(24),
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 5,
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Order #${order.id.substring(0, 8).toUpperCase()}',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.navy,
                      ),
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: _statusColor(order.status),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      order.status.toUpperCase(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  IconButton(
                    icon: const Icon(Icons.receipt_long_rounded,
                        color: AppTheme.blue),
                    tooltip: 'View B2B Invoice',
                    onPressed: () {
                      Navigator.pop(ctx);
                      _showInvoiceDialog(context, order);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Placed on ${Formatters.date(order.createdAt)} • Delivery City: ${order.deliveryCity}',
                style: const TextStyle(color: AppTheme.textMuted, fontSize: 13),
              ),
              const SizedBox(height: 16),

              // Visual Progress Stepper
              _buildOrderProgressStepper(order),
              const Divider(height: 28),

              // Contact Info
              Text(
                isSeller ? 'Customer Information' : 'Seller Information',
                style:
                    const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.background,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (isSeller) ...[
                      if (order.buyerBusinessName.isNotEmpty)
                        Text(
                          'Business: ${order.buyerBusinessName}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      Text(
                          'Contact Name: ${order.buyerName.isNotEmpty ? order.buyerName : 'Buyer'}'),
                      if (order.buyerPhone.isNotEmpty)
                        Text('Phone: ${order.buyerPhone}'),
                    ] else ...[
                      Text(
                        'Seller: ${order.sellerName.isNotEmpty ? order.sellerName : 'Company'}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                    const SizedBox(height: 4),
                    Text('Fulfillment: ${order.fulfillment.toUpperCase()}'),
                    if (order.fulfillment == 'delivery') ...[
                      const SizedBox(height: 6),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.location_on_outlined,
                              size: 16, color: AppTheme.blue),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              'Delivery Address: ${order.deliveryAddress.isNotEmpty ? order.deliveryAddress : 'Address provided on contact'} (${order.deliveryCity})',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                                color: AppTheme.navy,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (order.transporterName.isNotEmpty)
                        Text(
                            'Assigned Transporter: ${order.transporterName} (${order.transporterCity})',
                            style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 12.5,
                                color: AppTheme.blue))
                      else if (isSeller && order.isConfirmed) ...[
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.teal),
                            onPressed: () =>
                                _showAssignTransporterModal(context, order),
                            icon: const Icon(Icons.local_shipping_rounded,
                                size: 18),
                            label: const Text('Assign Transporter'),
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => OrderMapScreen(order: order),
                              ),
                            );
                          },
                          icon: const Icon(Icons.map_outlined,
                              size: 18, color: AppTheme.blue),
                          label: const Text('Delivery tracking and map'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppTheme.blue,
                            side: const BorderSide(color: AppTheme.blue),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              const Divider(height: 28),
              const Text(
                'Items Ordered',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              ...order.items.map((item) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${item['name'] ?? 'Product'} (${item['quantity'] ?? 1} ${item['unit'] ?? ''})',
                            style: const TextStyle(
                                fontWeight: FontWeight.w600, fontSize: 14),
                          ),
                        ),
                        Text(
                          Formatters.money(
                            (item['subtotal'] as num? ?? 0).toDouble(),
                          ),
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  )),

              const Divider(height: 28),
              OverflowBar(
                alignment: MainAxisAlignment.spaceBetween,
                spacing: 8,
                overflowSpacing: 6,
                children: [
                  const Text('Subtotal:',
                      style: TextStyle(color: AppTheme.textMuted)),
                  Text(Formatters.money(order.subtotal)),
                ],
              ),
              const SizedBox(height: 4),
              OverflowBar(
                alignment: MainAxisAlignment.spaceBetween,
                spacing: 8,
                overflowSpacing: 6,
                children: [
                  const Text('Delivery Charge:',
                      style: TextStyle(color: AppTheme.textMuted)),
                  Text(Formatters.money(order.deliveryCharge)),
                ],
              ),
              const SizedBox(height: 8),
              OverflowBar(
                alignment: MainAxisAlignment.spaceBetween,
                spacing: 8,
                overflowSpacing: 6,
                children: [
                  const Text(
                    'Total:',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
                  ),
                  Text(
                    Formatters.money(order.total),
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                      color: AppTheme.blue,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Actions
              _buildActionButtons(ctx, order, isSeller),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _buyAgain(BuildContext sheet, MarketOrder order) async {
    final session = context.read<SessionProvider>();
    final cart = context.read<CartProvider>();
    final messenger = ScaffoldMessenger.of(context);
    if (_actionBusy || session.profile?.uid != order.buyerId) return;
    final catalog = CatalogService();
    setState(() => _actionBusy = true);
    try {
      final items = await Future.wait(order.items.map((item) async {
        final id = item['productId'];
        final quantity = item['quantity'];
        if (id is! String ||
            id.isEmpty ||
            id.contains('/') ||
            quantity is! int ||
            quantity < 1) {
          return null;
        }
        final product = await catalog.loadActiveProduct(id);
        if (product == null ||
            product.sellerId != order.sellerId ||
            !product.isAvailable) {
          return null;
        }
        return (product: product, quantity: quantity);
      }));
      if (!mounted || !sheet.mounted || session.profile?.uid != order.buyerId) {
        return;
      }
      var added = 0;
      var adjusted = 0;
      for (final item in items) {
        if (item == null) continue;
        final product = item.product;
        final minimum = product.minimumQuantity.clamp(1, 1 << 31);
        final alreadyInCart = cart.items
            .where((line) => line.product.id == product.id)
            .fold<int>(0, (sum, line) => sum + line.quantity);
        if (product.stock < minimum || alreadyInCart >= product.stock) continue;
        final newQuantity =
            (alreadyInCart + item.quantity).clamp(minimum, product.stock);
        cart.add(product, quantity: item.quantity);
        added++;
        if (newQuantity - alreadyInCart != item.quantity) adjusted++;
      }
      if (added == 0) {
        messenger.showSnackBar(const SnackBar(
          content: Text(
              'No items could be added. Check stock or your current cart.'),
        ));
        return;
      }
      final skipped = items.length - added;
      Navigator.of(sheet).pop();
      Navigator.of(context).pushNamed('/cart');
      messenger.showSnackBar(SnackBar(
        content: Text('Added $added items at current prices.'
            '${adjusted > 0 ? ' $adjusted quantities adjusted.' : ''}'
            '${skipped > 0 ? ' $skipped items skipped.' : ''}'),
      ));
    } catch (_) {
      if (mounted) {
        messenger.showSnackBar(const SnackBar(
          content: Text('Could not check current prices and stock. Try again.'),
        ));
      }
    } finally {
      if (mounted) setState(() => _actionBusy = false);
    }
  }

  Widget _buildActionButtons(
      BuildContext context, MarketOrder order, bool isSeller) {
    final profile = context.read<SessionProvider>().profile;
    final ownsOrder = profile?.uid == order.buyerId;
    final canReportTransporter = profile?.role == 'company' &&
        profile?.uid == order.sellerId &&
        order.fulfillment == 'delivery' &&
        order.transporterId.isNotEmpty &&
        (order.isDispatched || order.isDelivered);
    return Column(
      children: [
        if (ownsOrder && order.isDelivered)
          OutlinedButton.icon(
            onPressed: () => _buyAgain(context, order),
            icon: const Icon(Icons.replay),
            label: const Text('Buy again'),
          ),
        if (profile != null && order.isDelivered)
          OrderRatingActions(order: order, uid: profile.uid),
        if (ownsOrder && order.sellerId.isNotEmpty)
          OutlinedButton.icon(
            onPressed: () => showConductReportDialog(
              context,
              orderId: order.id,
              kind: ConductReportKind.fraud,
            ),
            icon: const Icon(Icons.flag_outlined),
            label: const Text('Report suspected fraud'),
          ),
        if (canReportTransporter)
          OutlinedButton.icon(
            onPressed: () => showConductReportDialog(
              context,
              orderId: order.id,
              kind: ConductReportKind.transporter,
            ),
            icon: const Icon(Icons.flag_outlined),
            label: const Text('Request transporter demerits'),
          ),
        if (order.isPending || order.isConfirmed) ...[
          if (isSeller) ...[
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _actionBusy
                        ? null
                        : () => _performOrderAction(
                            context, order, 'cancelled', 'Cancel'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFDC2626),
                      side: const BorderSide(color: Color(0xFFFCA5A5)),
                    ),
                    child: const Text('Cancel Order'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _actionBusy
                        ? null
                        : () {
                            if (order.isPending) {
                              _performOrderAction(
                                  context, order, 'confirmed', 'Confirm');
                            } else if (order.fulfillment == 'delivery') {
                              _showAssignTransporterModal(context, order);
                            } else {
                              _performOrderAction(
                                  context, order, 'dispatched', 'Dispatch');
                            }
                          },
                    child: Text(order.isPending
                        ? (order.fulfillment == 'delivery'
                            ? 'Confirm & Assign'
                            : 'Confirm')
                        : (order.fulfillment == 'delivery'
                            ? 'Assign transporter'
                            : 'Dispatch Order')),
                  ),
                ),
              ],
            ),
          ] else if (order.isPending) ...[
            // Buyer cancellation
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _actionBusy
                    ? null
                    : () => _performOrderAction(
                        context, order, 'cancelled', 'Cancel'),
                icon: const Icon(Icons.cancel_outlined, size: 18),
                label: const Text('Cancel Order'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFDC2626),
                  side: const BorderSide(color: Color(0xFFFCA5A5)),
                ),
              ),
            ),
          ],
        ],
        if (order.isDispatched &&
            isSeller &&
            order.fulfillment != 'delivery') ...[
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _actionBusy
                  ? null
                  : () => _performOrderAction(
                      context, order, 'delivered', 'Mark Delivered'),
              icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
              label: const Text('Mark as Delivered'),
              style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF16A34A)),
            ),
          ),
        ],
        const SizedBox(height: 12),
        if (profile?.role == 'admin')
          SizedBox(
            width: double.infinity,
            child: TextButton.icon(
              onPressed:
                  _actionBusy ? null : () => _deleteOrderAction(context, order),
              icon: const Icon(Icons.delete_forever_outlined,
                  size: 18, color: Colors.grey),
              label: const Text('Remove Order from History',
                  style: TextStyle(color: Colors.grey, fontSize: 13)),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<SessionProvider>().profile;
    if (profile == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final size = MediaQuery.sizeOf(context);
    final compact =
        size.width < 360 || MediaQuery.textScalerOf(context).scale(13) > 16;
    final isSeller = !widget.purchasesOnly &&
        (profile.role == 'company' || profile.role == 'wholesaler');

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        backgroundColor: AppTheme.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        title: StockLinkScreenTitle(
            widget.purchasesOnly ? 'Purchases' : 'Orders',
            icon: Icons.assignment_rounded),
        actions: [
          IconButton(
              tooltip: 'Track deliveries',
              icon: const Icon(Icons.map_outlined),
              onPressed:
                  widget.onTrack ?? () => Navigator.pushNamed(context, '/map')),
        ],
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppTheme.navy),
          onPressed: () {
            if (widget.onBack != null) {
              widget.onBack!();
            } else if (Navigator.canPop(context)) {
              Navigator.pop(context);
            }
          },
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(54),
          child: Container(
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: TabBar(
              isScrollable: compact,
              tabAlignment: compact ? TabAlignment.center : TabAlignment.fill,
              controller: _tabController,
              indicatorColor: AppTheme.blue,
              indicatorWeight: 3,
              indicatorSize: TabBarIndicatorSize.label,
              labelColor: AppTheme.blue,
              unselectedLabelColor: AppTheme.textMuted,
              labelStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
              unselectedLabelStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
              tabs: const [
                Tab(text: 'All'),
                Tab(text: 'Pending'),
                Tab(text: 'Delivered'),
              ],
            ),
          ),
        ),
      ),
      body: NestedScrollView(
        headerSliverBuilder: (context, _) => [
          SliverToBoxAdapter(
            child: Container(
              color: AppTheme.background,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Theme(
                data: Theme.of(context).copyWith(
                  dividerColor: Colors.transparent,
                  splashColor: Colors.transparent,
                  highlightColor: Colors.transparent,
                ),
                child: ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  childrenPadding: const EdgeInsets.only(bottom: 8),
                  leading: const Icon(
                    Icons.tune_rounded,
                    color: AppTheme.blue,
                    size: 19,
                  ),
                  title: const Text(
                    'Search & filters',
                    style: TextStyle(
                      color: AppTheme.navy,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  trailing: compact
                      ? null
                      : Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _newestFirst ? 'Newest first' : 'Oldest first',
                              style: const TextStyle(
                                color: AppTheme.textMuted,
                                fontSize: 10,
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(Icons.expand_more_rounded),
                          ],
                        ),
                  children: [
                    TextField(
                      onChanged: (value) =>
                          setState(() => _cityFilter = value.trim()),
                      decoration: InputDecoration(
                        hintText: 'Search city, location or business...',
                        prefixIcon: const Icon(
                          Icons.location_city_outlined,
                          size: 19,
                        ),
                        isDense: true,
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 11,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 9),
                    Row(
                      children: [
                        const Text(
                          'Date:',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppTheme.textMuted,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                'All',
                                'Today',
                                'This Week',
                                'This Month'
                              ].map((filter) {
                                final selected = _dateFilter == filter;
                                return Padding(
                                  padding: const EdgeInsets.only(right: 6),
                                  child: ChoiceChip(
                                    label: Text(filter),
                                    selected: selected,
                                    onSelected: (_) => setState(
                                      () => _dateFilter = filter,
                                    ),
                                    visualDensity: VisualDensity.compact,
                                    labelStyle: TextStyle(
                                      fontSize: 10,
                                      color: selected
                                          ? Colors.white
                                          : AppTheme.navy,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    selectedColor: AppTheme.blue,
                                    backgroundColor: Colors.white,
                                    side: BorderSide.none,
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip:
                              _newestFirst ? 'Newest first' : 'Oldest first',
                          visualDensity: VisualDensity.compact,
                          onPressed: () => setState(
                            () => _newestFirst = !_newestFirst,
                          ),
                          icon: Icon(
                            _newestFirst
                                ? Icons.arrow_downward_rounded
                                : Icons.arrow_upward_rounded,
                            color: AppTheme.blue,
                            size: 19,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SliverToBoxAdapter(
              child: Divider(height: 1, color: Color(0xFFE8EDF5))),
        ],
        body: StreamBuilder<List<MarketOrder>>(
          stream: widget.purchasesOnly
              ? _orderService.watchPurchaseOrders(profile.uid)
              : _orderService.watchOrdersForUser(profile),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return EmptyState(
                icon: Icons.cloud_off,
                title: 'Orders unavailable',
                message: 'Could not load orders: ${snapshot.error}',
              );
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final allOrders = _filterAndSortOrders(snapshot.data!);
            if (allOrders.isEmpty) {
              return const EmptyState(
                icon: Icons.receipt_long_outlined,
                title: 'No matching orders found',
                message: 'Try adjusting your city/location or date filters.',
              );
            }

            final pendingOrders =
                allOrders.where((order) => order.isPending).toList();
            final deliveredOrders =
                allOrders.where((order) => order.isDelivered).toList();

            return TabBarView(
              controller: _tabController,
              children: [
                _buildOrderList(context, allOrders, isSeller),
                _buildOrderList(context, pendingOrders, isSeller),
                _buildOrderList(context, deliveredOrders, isSeller),
              ],
            );
          },
        ),
      ),
      bottomNavigationBar:
          _buildBottomNavigation(context, profile.role == 'transporter'),
    );
  }

  Widget _buildBottomNavigation(BuildContext context, bool driver) {
    return StockLinkNavigation(
      index: 2,
      driver: driver,
      onSelected: (index) {
        switch (index) {
          case 0:
            (widget.onHome ??
                widget.onBack ??
                () => Navigator.maybePop(context))();
            break;
          case 1:
            if (driver) {
              (widget.onTrack ?? () => Navigator.pushNamed(context, '/map'))();
            } else {
              Navigator.pushNamed(context, '/catalog');
            }
            break;
          case 2:
            _tabController.animateTo(0);
            break;
          case 3:
            (widget.onProfile ??
                () => Navigator.pushNamed(context, '/profile'))();
        }
      },
    );
  }

  Widget _buildOrderList(
    BuildContext context,
    List<MarketOrder> orders,
    bool isSeller,
  ) {
    if (orders.isEmpty) {
      return const EmptyState(
        icon: Icons.inbox_outlined,
        title: 'No orders in this section',
        message: 'Order status updates will appear here.',
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 22),
      itemCount: orders.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final order = orders[index];
        final status = order.status.toLowerCase();

        final String statusLabel;
        final Color badgeForeground;

        if (order.isPending) {
          statusLabel = 'Processing';
          badgeForeground = AppTheme.warning;
        } else if (order.isDelivered) {
          statusLabel = 'Delivered';
          badgeForeground = AppTheme.success;
        } else if (order.isDispatched || status == 'shipped') {
          statusLabel =
              order.fulfillment == 'delivery' ? order.trackingLabel : 'Shipped';
          badgeForeground = AppTheme.success;
        } else if (order.isCancelled) {
          statusLabel = 'Cancelled';
          badgeForeground = AppTheme.error;
        } else if (order.isConfirmed) {
          statusLabel = 'Confirmed';
          badgeForeground = const Color(0xFF2457B2);
        } else {
          statusLabel = order.status.isEmpty
              ? 'Processing'
              : order.status[0].toUpperCase() + order.status.substring(1);
          badgeForeground = AppTheme.navy;
        }

        final rawId = order.id.toUpperCase();
        final shortId = rawId.startsWith('SL')
            ? rawId.substring(0, rawId.length > 8 ? 8 : rawId.length)
            : 'SL${rawId.substring(0, rawId.length > 6 ? 6 : rawId.length)}';

        final partner = isSeller
            ? (order.buyerBusinessName.isEmpty
                ? order.buyerName
                : order.buyerBusinessName)
            : order.sellerName;
        final delivery = order.fulfillment == 'delivery';
        return Card(
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => _showOrderDetails(context, order, isSeller),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  OverflowBar(
                    alignment: MainAxisAlignment.spaceBetween,
                    spacing: 8,
                    overflowSpacing: 6,
                    children: [
                      Text('#$shortId',
                          style: Theme.of(context).textTheme.titleMedium),
                      StatusBadge(statusLabel, color: badgeForeground),
                    ],
                  ),
                  if (partner.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(partner, maxLines: 2, overflow: TextOverflow.ellipsis),
                  ],
                  const SizedBox(height: 8),
                  Row(children: [
                    Icon(
                        delivery
                            ? Icons.local_shipping_outlined
                            : Icons.storefront_outlined,
                        size: 18,
                        color: AppTheme.textMuted),
                    const SizedBox(width: 6),
                    Expanded(
                        child: Text(
                      '${delivery ? "Delivery" : "Pickup"}  •  ${Formatters.date(order.createdAt)}',
                      style: const TextStyle(
                          fontSize: 13, color: AppTheme.textMuted),
                    )),
                  ]),
                  const Divider(height: 22),
                  Row(children: [
                    Expanded(
                        child: Text(Formatters.money(order.total),
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(color: AppTheme.blue))),
                    const Icon(Icons.chevron_right_rounded,
                        color: AppTheme.blue, semanticLabel: 'Order details'),
                  ]),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
