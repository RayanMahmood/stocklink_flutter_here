import 'package:material_ui/material_ui.dart';
import '../../widgets/stocklink_icon_tile.dart';
import '../../widgets/responsive_layout.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/delivery_location.dart';
import '../../core/formatters.dart';
import '../../models/models.dart';
import '../../providers/session_provider.dart';
import '../../services/order_service.dart';
import '../../widgets/delivery_progress_actions.dart';
import '../../widgets/empty_state.dart';
import '../shared/order_map_screen.dart';

class DeliveryRequestsScreen extends StatefulWidget {
  const DeliveryRequestsScreen({super.key});

  @override
  State<DeliveryRequestsScreen> createState() => _DeliveryRequestsScreenState();
}

class _DeliveryRequestsScreenState extends State<DeliveryRequestsScreen> {
  final _service = OrderService();
  final _saving = <String>{};
  String? _uid;
  Stream<List<MarketOrder>>? _orders;
  Stream<List<MarketOrder>>? _available;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final profile = context.watch<SessionProvider>().profile;
    final uid = profile?.role == 'transporter' ? profile?.uid : null;
    if (_uid != uid) {
      _uid = uid;
      _orders = uid == null ? null : _service.watchOrdersForUser(profile!);
    }
    if (uid != null && profile?.approvalStatus == 'approved') {
      _available ??= _service.watchAvailableDeliveries();
    } else {
      _available = null;
    }
  }

  Future<void> _claim(MarketOrder order) async {
    if (!_saving.add(order.id)) return;
    setState(() {});
    try {
      await _service.claimDelivery(order.id);
      if (mounted) {
        _message('Delivery accepted. See Assigned for pickup details.');
      }
    } catch (error) {
      if (mounted) _message('Unable to accept delivery: $error');
    } finally {
      if (mounted) setState(() => _saving.remove(order.id));
    }
  }

  void _message(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _call(String phone) async {
    final number = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    try {
      if (number.isNotEmpty &&
          await launchUrl(Uri(scheme: 'tel', path: number))) {
        return;
      }
    } catch (_) {
      // Report unavailable dialers consistently.
    }
    if (mounted) _message('Unable to open the phone dialer.');
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const StockLinkScreenTitle('Deliveries',
              icon: Icons.local_shipping_rounded),
          bottom: TabBar(
              isScrollable: MediaQuery.textScalerOf(context).scale(14) > 18,
              tabAlignment: MediaQuery.textScalerOf(context).scale(14) > 18
                  ? TabAlignment.center
                  : TabAlignment.fill,
              tabs: const [
                Tab(text: 'Available'),
                Tab(text: 'Assigned'),
              ]),
        ),
        body: SafeArea(
          top: false,
          child: _uid == null
              ? const Center(
                  child: Text('Sign in as a transporter to view deliveries.'),
                )
              : TabBarView(children: [
                  if (_available case final stream?)
                    _deliveryList(stream, available: true)
                  else
                    const EmptyState(
                      icon: Icons.local_shipping_outlined,
                      title: 'Approval required',
                      message: 'Approved transporters can accept deliveries.',
                    ),
                  _deliveryList(_orders!, available: false),
                ]),
        ),
      ),
    );
  }

  Widget _deliveryList(
    Stream<List<MarketOrder>> stream, {
    required bool available,
  }) =>
      StreamBuilder<List<MarketOrder>>(
        key: ValueKey((_uid, available)),
        stream: stream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return EmptyState(
              icon: Icons.cloud_off,
              title: 'Deliveries unavailable',
              message: '${snapshot.error}',
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final orders = available
              ? snapshot.data!
              : snapshot.data!
                  .where((order) =>
                      order.fulfillment == 'delivery' &&
                      (order.isDispatched || order.isDelivered))
                  .toList();
          if (!available) {
            orders.sort((a, b) {
              if (a.isDelivered != b.isDelivered) return a.isDelivered ? 1 : -1;
              return (b.updatedAt ?? b.createdAt)
                  .compareTo(a.updatedAt ?? a.createdAt);
            });
          }
          if (orders.isEmpty) {
            return EmptyState(
              icon: Icons.local_shipping_outlined,
              title: available
                  ? 'No available deliveries'
                  : 'No assigned deliveries',
              message: available
                  ? 'Confirmed orders from any city will appear here.'
                  : 'Accepted and assigned deliveries will appear here.',
            );
          }
          return ListView.builder(
            padding: EdgeInsets.all(phoneGutter(context)),
            itemCount: orders.length,
            itemBuilder: (context, index) {
              final order = orders[index];
              final startsGroup = !available &&
                  (index == 0 ||
                      orders[index - 1].isDelivered != order.isDelivered);
              return Column(
                key: ValueKey(order.id),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (startsGroup)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Semantics(
                        header: true,
                        child: Text(
                          order.isDelivered
                              ? 'Completed deliveries'
                              : 'Active deliveries',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                    ),
                  _orderCard(order, available: available),
                  const SizedBox(height: 8),
                ],
              );
            },
          );
        },
      );

  Widget _orderCard(MarketOrder order, {required bool available}) {
    final pickup = formatDeliveryAddress(order.pickupAddress, order.pickupCity);
    final status = available ? 'Available' : order.trackingLabel;
    final shortId = order.id.length > 8 ? order.id.substring(0, 8) : order.id;
    return Card(
      child: Padding(
        padding: EdgeInsets.all(phoneGutter(context)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 10,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text('Order #${shortId.toUpperCase()}',
                    style: Theme.of(context).textTheme.titleMedium),
                Chip(
                  avatar: Icon(order.isDelivered
                      ? Icons.check_circle_outline
                      : Icons.local_shipping_outlined),
                  label: Text(status),
                ),
              ],
            ),
            const Divider(),
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.storefront_outlined),
              title: const Text('Pickup'),
              subtitle: Text([
                order.sellerName,
                available ? order.pickupCity : pickup,
              ].where((value) => value.isNotEmpty).join('\n')),
            ),
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.location_on_outlined),
              title: const Text('Drop-off'),
              subtitle: Text([
                if (!available) order.buyerName,
                available
                    ? order.deliveryCity
                    : formatDeliveryAddress(
                        order.deliveryAddress, order.deliveryCity),
              ].where((value) => value.isNotEmpty).join('\n')),
            ),
            const Divider(),
            DeliveryFeeRow(
              fee: Formatters.money(order.deliveryCharge),
              available: available,
              onAccept: _saving.contains(order.id) ? null : () => _claim(order),
            ),
            if (!available) ...[
              const SizedBox(height: 12),
              CardActions(
                children: [
                  if (order.isDispatched && order.buyerPhone.trim().isNotEmpty)
                    OutlinedButton.icon(
                      onPressed: () => _call(order.buyerPhone),
                      icon: const Icon(Icons.call),
                      label: const Text('Call receiver'),
                    ),
                  OutlinedButton.icon(
                    onPressed: () => Navigator.of(context).push<void>(
                      MaterialPageRoute(
                        builder: (_) => OrderMapScreen(
                          viewerRole: UserRole.transporter,
                          order: order,
                        ),
                      ),
                    ),
                    icon: const Icon(Icons.map_outlined),
                    label: const Text('Map & details'),
                  ),
                ],
              ),
              if (DeliveryProgressActions.canShow(order)) ...[
                const SizedBox(height: 8),
                DeliveryProgressActions(
                  key: ValueKey(order.id),
                  order: order,
                  isBuyer: false,
                  isDriver: true,
                  service: _service,
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class DeliveryFeeRow extends StatelessWidget {
  const DeliveryFeeRow({
    super.key,
    required this.fee,
    required this.available,
    required this.onAccept,
  });

  final String fee;
  final bool available;
  final VoidCallback? onAccept;

  @override
  Widget build(BuildContext context) {
    final amount = Text('Delivery fee $fee',
        style: Theme.of(context).textTheme.titleSmall);
    if (!available) return amount;
    return SizedBox(
      width: double.infinity,
      child: OverflowBar(
        alignment: MainAxisAlignment.spaceBetween,
        overflowAlignment: OverflowBarAlignment.end,
        spacing: 12,
        overflowSpacing: 8,
        children: [
          amount,
          FilledButton(
            onPressed: onAccept,
            child: const Text('Accept delivery'),
          ),
        ],
      ),
    );
  }
}
