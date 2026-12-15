import 'package:material_ui/material_ui.dart';
import '../../widgets/stocklink_icon_tile.dart';
import '../../widgets/responsive_layout.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/models.dart';
import '../../providers/session_provider.dart';
import '../../services/order_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/dashboard_shell.dart';
import '../shared/order_map_screen.dart';
import '../shared/conduct_reports_screen.dart';
import '../transporter/delivery_requests_screen.dart';

class TransporterDashboard extends StatefulWidget {
  final Function(String route)? onNavigate;
  final VoidCallback? onLogout;

  const TransporterDashboard({
    super.key,
    this.onNavigate,
    this.onLogout,
  });

  @override
  State<TransporterDashboard> createState() => _TransporterDashboardState();
}

class _TransporterDashboardState extends State<TransporterDashboard> {
  final OrderService _orderService = OrderService();
  String? _driverUid;
  Stream<List<MarketOrder>>? _orders;

  void _openDeliveries(BuildContext context) {
    Navigator.of(context).push<void>(MaterialPageRoute(
      builder: (_) => const DeliveryRequestsScreen(),
    ));
  }

  Future<void> _callReceiver(BuildContext context, String phoneNumber) async {
    final trimmed = phoneNumber.replaceAll(RegExp(r'[^\d+]'), '').trim();
    if (trimmed.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content:
              Text('Receiver phone number is not available for this order.'),
          backgroundColor: AppTheme.error,
        ),
      );
      return;
    }

    final Uri launchUri = Uri(
      scheme: 'tel',
      path: trimmed,
    );

    try {
      if (await canLaunchUrl(launchUri)) {
        await launchUrl(launchUri);
      } else {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Opening phone dialer for $trimmed...')),
          );
          await launchUrl(launchUri, mode: LaunchMode.externalApplication);
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open phone dialer: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionProvider>();
    final profile = session.profile;
    if (_driverUid != profile?.uid) {
      _driverUid = profile?.uid;
      _orders =
          profile == null ? null : _orderService.watchOrdersForUser(profile);
    }
    final driverName = profile?.displayName ?? 'Driver';
    final vehicle = [profile?.vehicleModel ?? '', profile?.vehicleNumber ?? '']
        .where((value) => value.trim().isNotEmpty)
        .join(' • ');
    final city = profile?.city ?? '';

    return StreamBuilder<List<MarketOrder>>(
      key: ValueKey(_driverUid),
      stream: _orders,
      builder: (context, snapshot) {
        final orders = (snapshot.data ?? [])
            .where((order) => order.fulfillment == 'delivery');
        final activeOrders =
            orders.where((order) => order.isDispatched).toList();
        final completedOrders =
            orders.where((order) => order.isDelivered).toList();

        return DashboardShell(
          role: UserRole.transporter,
          userName: driverName,
          title: 'Driver Dashboard',
          subtitle: city.isEmpty ? 'Assigned deliveries' : city,
          headerGradient: const [AppTheme.navy, AppTheme.blue],
          onNavigate: (route) {
            if (route == '/map' ||
                route == '/order-history' ||
                route == '/orders') {
              _openDeliveries(context);
            } else {
              widget.onNavigate?.call(route);
            }
          },
          onLogout: widget.onLogout,
          stats: [
            StatCard(
              label: 'Assigned orders',
              value: '${activeOrders.length} Active',
              valueColor: AppTheme.purple,
            ),
            StatCard(
              label: 'Delivered so far',
              value: '${completedOrders.length} Orders',
              valueColor: AppTheme.success,
            ),
          ],
          selectedNavIndex: 0,
          onNavTap: (index) {
            if (index == 1 && activeOrders.length == 1) {
              Navigator.of(context).push<void>(MaterialPageRoute(
                builder: (_) => OrderMapScreen(
                  viewerRole: UserRole.transporter,
                  order: activeOrders.single,
                ),
              ));
            } else if (index == 1 || index == 2) {
              _openDeliveries(context);
            }
            if (index == 3) widget.onNavigate?.call('/profile');
          },
          body: snapshot.hasError
              ? Center(child: Text('Deliveries unavailable: ${snapshot.error}'))
              : !snapshot.hasData
                  ? const Center(child: CircularProgressIndicator())
                  : SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          CardActions(
                            minimumWidth: 236,
                            children: [
                              FilledButton.icon(
                                onPressed: () => _openDeliveries(context),
                                icon: const StockLinkIconTile(icon: Icons.local_shipping_rounded, size: 26),
                                label: const Text('Manage deliveries'),
                              ),
                              OutlinedButton.icon(
                                onPressed: () => openDemeritAccount(context),
                                icon: const Icon(Icons.shield_outlined),
                                label: const Text('View demerits and reports'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // Driver Personal Profile & Demerit Points Card
                          Container(
                            padding: const EdgeInsets.all(18),
                            decoration:
                                AppTheme.cardDecoration(borderRadius: 22),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    const CircleAvatar(
                                      radius: 30,
                                      backgroundColor: AppTheme.purple,
                                      child: Icon(Icons.person_rounded,
                                          color: Colors.white, size: 36),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Flexible(
                                                child: Text(
                                                  driverName,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                      fontSize: 17,
                                                      fontWeight:
                                                          FontWeight.w900,
                                                      color: AppTheme.navy),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                              vehicle.isEmpty
                                                  ? 'Vehicle not assigned'
                                                  : vehicle,
                                              style: const TextStyle(
                                                  fontSize: 12,
                                                  color: AppTheme.textMuted)),
                                          const SizedBox(height: 4),
                                          Text('Registered City: $city',
                                              style: const TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w600,
                                                  color: AppTheme.navy)),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 14),
                                const Divider(height: 1),
                                const SizedBox(height: 12),
                                OverflowBar(
                                  alignment: MainAxisAlignment.spaceBetween,
                                  spacing: 8,
                                  overflowSpacing: 6,
                                  children: [
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text('Demerit Points Status',
                                            style: TextStyle(
                                                fontSize: 11,
                                                color: AppTheme.textMuted,
                                                fontWeight: FontWeight.w600)),
                                        const SizedBox(height: 2),
                                        Row(
                                          children: [
                                            Icon(
                                              (profile?.demeritPoints ?? 0) >= 5
                                                  ? Icons.warning_amber_rounded
                                                  : (profile?.demeritPoints ??
                                                              0) >=
                                                          1
                                                      ? Icons.shield_outlined
                                                      : Icons.shield_rounded,
                                              color: (profile?.demeritPoints ??
                                                          0) >=
                                                      5
                                                  ? AppTheme.error
                                                  : (profile?.demeritPoints ??
                                                              0) >=
                                                          1
                                                      ? AppTheme.warning
                                                      : AppTheme.success,
                                              size: 16,
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                                '${profile?.demeritPoints ?? 0} / 5 Demerit Points',
                                                style: const TextStyle(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w800,
                                                    color: AppTheme.navy)),
                                          ],
                                        ),
                                      ],
                                    ),
                                    DecoratedBox(
                                      decoration: BoxDecoration(
                                        color: (profile?.demeritPoints ?? 0) >=
                                                5
                                            ? const Color(0xFFFEF2F2)
                                            : (profile?.demeritPoints ?? 0) >= 1
                                                ? const Color(0xFFFFFBEB)
                                                : const Color(0xFFECFDF5),
                                        borderRadius: const BorderRadius.all(
                                            Radius.circular(10)),
                                      ),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 5),
                                        child: Text(
                                          (profile?.demeritPoints ?? 0) >= 5
                                              ? 'STATUS: BAN WARNING'
                                              : (profile?.demeritPoints ?? 0) >=
                                                      1
                                                  ? 'HEALTH: ATTENTION NEEDED'
                                                  : 'PROFILE HEALTH: EXCELLENT',
                                          style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w900,
                                              color: (profile?.demeritPoints ??
                                                          0) >=
                                                      5
                                                  ? AppTheme.error
                                                  : (profile?.demeritPoints ??
                                                              0) >=
                                                          1
                                                      ? AppTheme.warning
                                                      : AppTheme.success,
                                              letterSpacing: 0.5),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),

                          // Active Orders Section
                          const Text(
                            'Active Delivery Orders',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.navy,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Dispatched orders assigned to you',
                            style: TextStyle(
                                fontSize: 12, color: AppTheme.textMuted),
                          ),
                          const SizedBox(height: 10),

                          if (activeOrders.isEmpty)
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(24),
                              decoration: AppTheme.cardDecoration(),
                              child: const Column(
                                children: [
                                  Icon(Icons.local_shipping_outlined,
                                      size: 48, color: AppTheme.textMuted),
                                  SizedBox(height: 12),
                                  Text(
                                    'No active delivery assignments.',
                                    style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
                                        color: AppTheme.navy),
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    'Dispatched orders will appear here after assignment.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                        fontSize: 12,
                                        color: AppTheme.textMuted),
                                  ),
                                ],
                              ),
                            )
                          else
                            ...activeOrders.map((order) {
                              final receiverPhone = order.buyerPhone.isNotEmpty
                                  ? order.buyerPhone
                                  : 'Phone not provided';
                              final receiverName = order.buyerName.isNotEmpty
                                  ? order.buyerName
                                  : (order.buyerBusinessName.isNotEmpty
                                      ? order.buyerBusinessName
                                      : 'Customer');

                              return Container(
                                margin: const EdgeInsets.only(bottom: 14),
                                padding: const EdgeInsets.all(18),
                                decoration: AppTheme.cardDecoration(
                                  borderColor: AppTheme.blue,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    OverflowBar(
                                      alignment: MainAxisAlignment.spaceBetween,
                                      spacing: 8,
                                      overflowSpacing: 6,
                                      children: [
                                        Text(
                                            'ORDER REF: #${order.id.substring(0, order.id.length > 8 ? 8 : order.id.length).toUpperCase()}',
                                            style: const TextStyle(
                                                fontWeight: FontWeight.w900,
                                                color: AppTheme.blue,
                                                fontSize: 13.5)),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 3),
                                          decoration: BoxDecoration(
                                              color: AppTheme.blue,
                                              borderRadius:
                                                  BorderRadius.circular(8)),
                                          child: Text(
                                              order.status.toUpperCase(),
                                              style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w800)),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),

                                    // Dynamic Receiver Info Box
                                    Container(
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: AppTheme.surfaceElevated,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              const Icon(
                                                  Icons
                                                      .person_pin_circle_rounded,
                                                  color: AppTheme.blue,
                                                  size: 18),
                                              const SizedBox(width: 6),
                                              Expanded(
                                                child: Text(
                                                  'Receiver: $receiverName',
                                                  style: const TextStyle(
                                                      fontSize: 13,
                                                      fontWeight:
                                                          FontWeight.w800,
                                                      color: AppTheme.navy),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 3),
                                          Text('📞 Phone: $receiverPhone',
                                              style: const TextStyle(
                                                  fontSize: 12,
                                                  color: AppTheme.navy)),
                                          const SizedBox(height: 6),
                                          Text(
                                              '🏢 Supplier: ${order.sellerName}${order.pickupCity.isEmpty ? '' : ' (${order.pickupCity})'}',
                                              style: const TextStyle(
                                                  fontSize: 12,
                                                  color: AppTheme.navy)),
                                          Text(
                                              '📍 Destination: ${order.deliveryAddress.isNotEmpty ? order.deliveryAddress : "Address provided on map"} (${order.deliveryCity})',
                                              style: const TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w700,
                                                  color: AppTheme.navy)),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 12),

                                    Text(
                                        '📦 Items: ${order.items.length} item(s)',
                                        style: const TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w700,
                                            color: AppTheme.navy)),
                                    Text(
                                        'Order Total: Rs ${order.total.toStringAsFixed(0)}',
                                        style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w900,
                                            color: AppTheme.purple)),
                                    const SizedBox(height: 14),

                                    // Call Receiver & Map Action Row
                                    CardActions(
                                      children: [
                                        ElevatedButton.icon(
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: AppTheme.success,
                                              minimumSize:
                                                  const Size(48, 48),
                                            ),
                                            onPressed: () => _callReceiver(
                                                context, order.buyerPhone),
                                            icon: const Icon(
                                                Icons.phone_in_talk_rounded,
                                                size: 18),
                                            label: const Text('Call Receiver',
                                                style: TextStyle(
                                                    fontWeight:
                                                        FontWeight.bold)),
                                          ),
                                        ElevatedButton.icon(
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: AppTheme.purple,
                                              minimumSize:
                                                  const Size(48, 48),
                                            ),
                                            onPressed: () {
                                              Navigator.push(
                                                context,
                                                MaterialPageRoute(
                                                  builder: (_) =>
                                                      OrderMapScreen(
                                                    viewerRole:
                                                        UserRole.transporter,
                                                    order: order,
                                                  ),
                                                ),
                                              );
                                            },
                                            icon: const Icon(Icons.map_rounded,
                                                size: 18),
                                            label: const Text('Live Map',
                                                style: TextStyle(
                                                    fontWeight:
                                                        FontWeight.bold)),
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                              );
                            }),
                          const SizedBox(height: 20),

                          // Delivered Orders History
                          const Text(
                            'Delivered Orders History',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.navy,
                            ),
                          ),
                          const SizedBox(height: 10),

                          if (completedOrders.isEmpty)
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(20),
                              decoration: AppTheme.cardDecoration(),
                              child: const Text(
                                'No completed delivery history yet.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                    color: AppTheme.textMuted, fontSize: 13),
                              ),
                            )
                          else
                            ...completedOrders.map((order) {
                              return Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                padding: const EdgeInsets.all(16),
                                decoration: AppTheme.cardDecoration(),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    OverflowBar(
                                      alignment: MainAxisAlignment.spaceBetween,
                                      spacing: 8,
                                      overflowSpacing: 6,
                                      children: [
                                        Text(
                                            '#${order.id.substring(0, order.id.length > 8 ? 8 : order.id.length).toUpperCase()}',
                                            style: const TextStyle(
                                                fontWeight: FontWeight.w800,
                                                color: AppTheme.navy,
                                                fontSize: 13)),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFECFDF5),
                                            borderRadius:
                                                BorderRadius.circular(6),
                                          ),
                                          child: const Text(
                                            'DELIVERED',
                                            style: TextStyle(
                                                color: AppTheme.success,
                                                fontSize: 10,
                                                fontWeight: FontWeight.w800),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Text('👤 Customer: ${order.buyerName}',
                                        style: const TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w700,
                                            color: AppTheme.navy)),
                                    Text('📍 City: ${order.deliveryCity}',
                                        style: const TextStyle(
                                            fontSize: 12,
                                            color: AppTheme.textMuted)),
                                    const SizedBox(height: 6),
                                    Text(
                                        'Total: Rs ${order.total.toStringAsFixed(0)}',
                                        style: const TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w800,
                                            color: AppTheme.purple)),
                                  ],
                                ),
                              );
                            }),
                        ],
                      ),
                    ),
        );
      },
    );
  }
}
