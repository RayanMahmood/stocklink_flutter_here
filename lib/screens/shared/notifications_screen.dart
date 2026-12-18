import 'package:material_ui/material_ui.dart';
import '../../widgets/stocklink_icon_tile.dart';
import 'package:provider/provider.dart';

import '../../models/app_user.dart';
import '../../models/market_order.dart';
import '../../providers/session_provider.dart';
import '../../widgets/empty_state.dart';
import '../../services/order_service.dart';
import 'order_map_screen.dart';
import 'orders_screen.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key, this.onHomeTap, this.onProfileTap});

  final VoidCallback? onHomeTap;
  final VoidCallback? onProfileTap;

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<SessionProvider>().profile;
    return Scaffold(
      appBar: AppBar(
          title: const StockLinkScreenTitle('Notifications',
              icon: Icons.notifications_rounded)),
      body: profile == null
          ? const Center(child: Text('Sign in to view notifications.'))
          : _OrderNotifications(
              key: ValueKey((profile.uid, profile.role)),
              profile: profile,
            ),
      bottomNavigationBar: onHomeTap == null && onProfileTap == null
          ? null
          : BottomAppBar(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  if (onHomeTap != null)
                    TextButton.icon(
                      onPressed: onHomeTap,
                      icon: const Icon(Icons.home_outlined),
                      label: const Text('Home'),
                    ),
                  if (onProfileTap != null)
                    TextButton.icon(
                      onPressed: onProfileTap,
                      icon: const Icon(Icons.person_outline),
                      label: const Text('Profile'),
                    ),
                ],
              ),
            ),
    );
  }
}

class _OrderNotifications extends StatefulWidget {
  const _OrderNotifications({super.key, required this.profile});

  final AppUser profile;

  @override
  State<_OrderNotifications> createState() => _OrderNotificationsState();
}

class _OrderNotificationsState extends State<_OrderNotifications> {
  final _service = OrderService();
  late final _orders = _service.watchOrdersForUser(widget.profile);
  late final _purchases = _service.watchPurchaseOrders(widget.profile.uid);

  @override
  Widget build(BuildContext context) => StreamBuilder<List<MarketOrder>>(
        stream: _orders,
        builder: (context, snapshot) {
          if (snapshot.hasError) return _loadError;
          final orders = snapshot.data;
          if (orders == null) return _loading;
          if (widget.profile.role == 'company' ||
              widget.profile.role == 'wholesaler') {
            return StreamBuilder<List<MarketOrder>>(
              stream: _purchases,
              builder: (context, purchases) {
                if (purchases.hasError) return _loadError;
                if (!purchases.hasData) return _loading;
                return _buildFeed(
                    context,
                    {
                      for (final order in [...orders, ...purchases.data!])
                        order.id: order,
                    }.values);
              },
            );
          }
          return _buildFeed(context, orders);
        },
      );

  static const _loading = Center(child: CircularProgressIndicator());
  static const _loadError =
      Center(child: Text('Unable to load notifications.'));

  Widget _buildFeed(BuildContext context, Iterable<MarketOrder> orders) {
    final entries = [
      for (final order in orders) ...[
        if (order.assignedAt != null)
          (
            order: order,
            title: 'Transporter assigned',
            time: order.assignedAt!
          ),
        for (final milestone in order.deliveryMilestones.entries)
          if (MarketOrder.deliveryStageLabels.containsKey(milestone.key))
            (
              order: order,
              title: MarketOrder.deliveryStageLabels[milestone.key]!,
              time: milestone.value
            ),
        if (order.deliveryMilestones.isEmpty &&
            !(order.isDispatched && order.assignedAt != null))
          (
            order: order,
            title: order.isPending
                ? 'Order placed'
                : 'Order ${order.trackingLabel}',
            time: order.updatedAt ?? order.createdAt
          ),
      ],
    ]..sort((a, b) => b.time.compareTo(a.time));
    if (entries.isEmpty) {
      return const EmptyState(
        icon: Icons.notifications_none_outlined,
        title: 'No notifications yet',
        message: 'Order and delivery updates will appear here.',
      );
    }
    final dates = MaterialLocalizations.of(context);
    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      itemCount: entries.length,
      separatorBuilder: (context, index) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final event = entries[index];
        final order = event.order;
        final shortId =
            order.id.length > 8 ? order.id.substring(0, 8) : order.id;
        final local = event.time.toLocal();
        final startsDay = index == 0 ||
            !DateUtils.isSameDay(entries[index - 1].time.toLocal(), local);
        return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (startsDay)
                Padding(
                  padding: EdgeInsets.only(top: index == 0 ? 0 : 12, bottom: 8),
                  child: Text(
                      DateUtils.isSameDay(local, DateTime.now())
                          ? 'Today'
                          : dates.formatMediumDate(local),
                      style: Theme.of(context).textTheme.titleSmall),
                ),
              Card(
                  child: ListTile(
                leading: StockLinkIconTile(
                    icon: order.fulfillment == 'delivery'
                        ? Icons.local_shipping_outlined
                        : Icons.receipt_long_outlined),
                title: Text(event.title),
                subtitle: Text('#${shortId.toUpperCase()} · '
                    '${dates.formatTimeOfDay(TimeOfDay.fromDateTime(local))}'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push<void>(
                  MaterialPageRoute(
                      builder: (_) => order.fulfillment == 'delivery'
                          ? OrderMapScreen(order: order)
                          : OrdersScreen(
                              initialTab: order.isDelivered ? 2 : 0,
                              initialOrder: order)),
                ),
              )),
            ]);
      },
    );
  }
}
