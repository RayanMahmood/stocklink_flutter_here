import '../../widgets/status_badge.dart';
import '../../widgets/empty_state.dart';
import 'package:material_ui/material_ui.dart';
import '../../widgets/stocklink_icon_tile.dart';
import '../../widgets/responsive_layout.dart';
import 'package:flutter/services.dart';
import 'package:geocoding/geocoding.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/delivery_location.dart';
import '../../models/conduct_report.dart';
import '../../models/models.dart';
import '../../providers/session_provider.dart';
import '../../services/order_service.dart';
import '../../widgets/delivery_destination_map.dart';
import '../../widgets/delivery_progress_actions.dart';
import 'conduct_reports_screen.dart';

class OrderMapScreen extends StatefulWidget {
  const OrderMapScreen({
    super.key,
    this.viewerRole = UserRole.shopkeeper,
    this.onBack,
    this.order,
  });

  final UserRole viewerRole;
  final VoidCallback? onBack;
  final MarketOrder? order;

  @override
  State<OrderMapScreen> createState() => _OrderMapScreenState();
}

class _OrderMapScreenState extends State<OrderMapScreen> {
  final _service = OrderService();
  Stream<MarketOrder?>? _orderUpdates;
  Stream<List<MarketOrder>>? _deliveries;
  String? _uid;
  String? _role;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final profile = context.watch<SessionProvider>().profile;
    if (_uid == profile?.uid && _role == profile?.role) return;
    _uid = profile?.uid;
    _role = profile?.role;
    _watchOrders(profile);
  }

  @override
  void didUpdateWidget(covariant OrderMapScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.order?.id != widget.order?.id) {
      _watchOrders(context.read<SessionProvider>().profile);
    }
  }

  void _watchOrders(AppUser? profile) {
    _orderUpdates = null;
    _deliveries = null;
    if (profile == null) return;
    final order = widget.order;
    if (order != null) {
      if (_canRead(profile, order)) {
        _orderUpdates = _service.watchOrder(order.id);
      }
      return;
    }
    _deliveries = profile.role == 'transporter' || profile.role == 'admin'
        ? _service.watchOrdersForUser(profile)
        : _service.watchPurchaseOrders(profile.uid);
  }

  bool _canRead(AppUser profile, MarketOrder order) =>
      profile.role == 'admin' ||
      profile.uid == order.buyerId ||
      profile.uid == order.sellerId ||
      profile.uid == order.transporterId;

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<SessionProvider>().profile;
    final order = widget.order;
    return Scaffold(
      appBar: AppBar(
        title: StockLinkScreenTitle(
            order == null ? 'Delivery routes' : 'Delivery location',
            icon: Icons.map_rounded),
        leading:
            widget.onBack == null ? null : BackButton(onPressed: widget.onBack),
      ),
      body: SafeArea(
        top: false,
        child: profile == null
            ? const Center(child: Text('Sign in to view delivery locations.'))
            : order == null
                ? _orderList()
                : StreamBuilder<MarketOrder?>(
                    key: ValueKey((_uid, order.id)),
                    stream: _orderUpdates,
                    initialData: order,
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return const Center(
                            child: Text('Could not load this order.'));
                      }
                      final current = snapshot.data;
                      if (current == null ||
                          current.fulfillment != 'delivery' ||
                          !_canRead(profile, current)) {
                        return const Center(
                            child: Text('This delivery map is unavailable.'));
                      }
                      return _DeliveryDetails(
                        key: ValueKey(current.id),
                        order: current,
                        driverUid: current.transporterId == profile.uid
                            ? profile.uid
                            : null,
                        isBuyer: current.buyerId == profile.uid,
                        canReportFraud: current.buyerId == profile.uid &&
                            current.sellerId.isNotEmpty,
                        service: _service,
                      );
                    },
                  ),
      ),
    );
  }

  Widget _orderList() => StreamBuilder<List<MarketOrder>>(
        key: ValueKey((_uid, _role)),
        stream: _deliveries,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Could not load delivery orders.'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final orders = snapshot.data!
              .where((order) => order.fulfillment == 'delivery')
              .toList();
          if (orders.isEmpty) {
            return const EmptyState(
                icon: Icons.map_outlined,
                title: 'No deliveries yet',
                message: 'Orders with a delivery address will appear here.');
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: orders.length,
            separatorBuilder: (context, index) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final order = orders[index];
              return Card(
                  child: ListTile(
                leading:
                    const StockLinkIconTile(icon: Icons.location_on_outlined),
                title: Text('Order ${_orderReference(order.id)}'),
                subtitle: Text(formatDeliveryAddress(
                    order.deliveryAddress, order.deliveryCity)),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push<void>(
                  MaterialPageRoute(
                      builder: (_) => OrderMapScreen(
                          order: order, viewerRole: widget.viewerRole)),
                ),
              ));
            },
          );
        },
      );
}

String _orderReference(String id) =>
    (id.length > 8 ? id.substring(0, 8) : id).toUpperCase();

class _DeliveryDetails extends StatefulWidget {
  const _DeliveryDetails({
    super.key,
    required this.order,
    required this.driverUid,
    required this.isBuyer,
    required this.canReportFraud,
    required this.service,
  });

  final MarketOrder order;
  final String? driverUid;
  final bool isBuyer;
  final bool canReportFraud;
  final OrderService service;

  @override
  State<_DeliveryDetails> createState() => _DeliveryDetailsState();
}

class _DeliveryDetailsState extends State<_DeliveryDetails> {
  late Future<LatLng?> _location = _resolveDestination();

  MarketOrder get _order => widget.order;

  @override
  void didUpdateWidget(covariant _DeliveryDetails oldWidget) {
    super.didUpdateWidget(oldWidget);
    final old = oldWidget.order;
    if (old.deliveryLatitude != _order.deliveryLatitude ||
        old.deliveryLongitude != _order.deliveryLongitude ||
        old.deliveryAddress != _order.deliveryAddress ||
        old.deliveryCity != _order.deliveryCity) {
      _location = _resolveDestination();
    }
  }

  Future<LatLng?> _resolveDestination() async {
    final saved =
        deliveryPoint(_order.deliveryLatitude, _order.deliveryLongitude);
    if (saved != null) return saved;
    if (_order.deliveryAddress.trim().isEmpty) return null;

    final matches = await locationFromAddress(
      formatDeliveryAddress(_order.deliveryAddress, _order.deliveryCity),
    ).timeout(const Duration(seconds: 10));
    if (matches.isEmpty) return null;
    return deliveryPoint(matches.first.latitude, matches.first.longitude);
  }

  Future<void> _openDrivingRoute(Uri uri) async {
    try {
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
    } catch (_) {
      // The device may not have a browser or map application available.
    }
    if (mounted) _message('Could not open Google Maps.');
  }

  Future<void> _callReceiver() async {
    final number = _order.buyerPhone.replaceAll(RegExp(r'[^\d+]'), '');
    try {
      if (number.isNotEmpty &&
          await launchUrl(Uri(scheme: 'tel', path: number))) {
        return;
      }
    } catch (_) {
      // Some devices do not provide a phone app.
    }
    if (mounted) _message('Could not open the phone dialer.');
  }

  void _message(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final address =
        formatDeliveryAddress(_order.deliveryAddress, _order.deliveryCity);
    final pickup =
        formatDeliveryAddress(_order.pickupAddress, _order.pickupCity);
    final route = widget.driverUid == null || pickup.isEmpty
        ? null
        : googleMapsDrivingDirections(
            origin: pickup,
            address: _order.deliveryAddress,
            city: _order.deliveryCity,
            latitude: _order.deliveryLatitude,
            longitude: _order.deliveryLongitude,
          );
    final saved =
        deliveryPoint(_order.deliveryLatitude, _order.deliveryLongitude) !=
            null;
    final directions = widget.driverUid == null
        ? null
        : googleMapsDrivingDirections(
            address: _order.deliveryAddress,
            city: _order.deliveryCity,
            latitude: _order.deliveryLatitude,
            longitude: _order.deliveryLongitude,
          );
    return ListView(
      padding: EdgeInsets.all(phoneGutter(context)),
      children: [
        FutureBuilder<LatLng?>(
          future: _location,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const SizedBox(
                  height: 200,
                  child: Center(child: CircularProgressIndicator()));
            }
            final point = snapshot.data;
            if (point != null && !snapshot.hasError) {
              return DeliveryDestinationMap(
                  key: ValueKey(point),
                  point: point,
                  approximate: !saved,
                  showMapsPreview: widget.driverUid == null);
            }
            return Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(snapshot.hasError
                        ? 'The map could not locate this address.'
                        : 'This order has no saved delivery pin.'),
                    if (_order.deliveryAddress.trim().isNotEmpty)
                      TextButton(
                        onPressed: () =>
                            setState(() => _location = _resolveDestination()),
                        child: const Text('Retry address lookup'),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 16),
        if (widget.driverUid != null) ...[
          CardActions(
            minimumWidth: 140,
            children: [
              if (directions != null)
                FilledButton.icon(
                  onPressed: () => _openDrivingRoute(directions),
                  icon: const Icon(Icons.directions_rounded),
                  label: const Text('Navigate'),
                ),
              if (widget.driverUid != null &&
                  _order.buyerPhone.trim().isNotEmpty)
                OutlinedButton.icon(
                  onPressed: _callReceiver,
                  icon: const Icon(Icons.call_outlined),
                  label: const Text('Call receiver'),
                ),
            ],
          ),
          const SizedBox(height: 12),
        ],
        Wrap(
          spacing: 12,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text('Order #${_orderReference(_order.id)}',
                style: Theme.of(context).textTheme.titleLarge),
            StatusBadge(_order.trackingLabel),
          ],
        ),
        Card(
          child: Column(
            children: [
              if (widget.driverUid != null && pickup.isNotEmpty)
                ListTile(
                  leading: const StockLinkIconTile(
                      icon: Icons.storefront_outlined, size: 36),
                  title: const Text('Pickup'),
                  subtitle: SelectableText(pickup),
                ),
              ListTile(
                leading: const StockLinkIconTile(
                    icon: Icons.location_on_outlined, size: 36),
                title: const Text('Drop-off'),
                subtitle:
                    SelectableText(address.isEmpty ? 'Unavailable' : address),
              ),
              if (_order.deliveryStage == 'delivery_attempted')
                ListTile(
                  leading: const Icon(Icons.info_outline),
                  title: const Text('Attempt unsuccessful'),
                  subtitle: Text(_order.deliveryAttemptReason),
                ),
              if (_order.buyerName.isNotEmpty)
                ListTile(
                  leading: const Icon(Icons.person_outline),
                  title: const Text('Receiver'),
                  subtitle: Text(_order.buyerName),
                ),
              if (_order.transporterName.isNotEmpty)
                ListTile(
                  leading: const Icon(Icons.local_shipping_outlined),
                  title: const Text('Transporter'),
                  subtitle: Text(_order.transporterName),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        CardActions(
          minimumWidth: 148,
          children: [
            if (address.isNotEmpty)
              OutlinedButton.icon(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: address));
                  if (mounted) _message('Address copied.');
                },
                icon: const Icon(Icons.copy_outlined),
                label: const Text('Copy address'),
              ),
            if (route != null)
              OutlinedButton.icon(
                onPressed: () => _openDrivingRoute(route),
                icon: const Icon(Icons.route_outlined),
                label: const Text('Preview route'),
              ),
            if (widget.canReportFraud)
              OutlinedButton.icon(
                onPressed: () => showConductReportDialog(
                  context,
                  orderId: _order.id,
                  kind: ConductReportKind.fraud,
                ),
                icon: const Icon(Icons.flag_outlined),
                label: const Text('Report suspected fraud'),
              ),
          ],
        ),
        if (DeliveryProgressActions.canShow(_order) &&
            (widget.isBuyer || widget.driverUid != null)) ...[
          const SizedBox(height: 8),
          DeliveryProgressActions(
            order: _order,
            isBuyer: widget.isBuyer,
            isDriver: widget.driverUid != null,
            service: widget.service,
          ),
        ],
      ],
    );
  }
}
