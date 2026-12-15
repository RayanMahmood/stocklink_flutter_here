import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../models/market_order.dart';
import '../services/order_service.dart';
import 'responsive_layout.dart';

class DeliveryProgressActions extends StatefulWidget {
  const DeliveryProgressActions({
    super.key,
    required this.order,
    required this.isBuyer,
    required this.isDriver,
    required this.service,
  });

  static bool canShow(MarketOrder order) =>
      order.isDispatched &&
      order.fulfillment == 'delivery' &&
      order.transporterId.isNotEmpty;

  final MarketOrder order;
  final bool isBuyer;
  final bool isDriver;
  final OrderService service;

  @override
  State<DeliveryProgressActions> createState() =>
      _DeliveryProgressActionsState();
}

class _DeliveryProgressActionsState extends State<DeliveryProgressActions> {
  bool _busy = false;

  Future<void> _run(Future<void> Function() action, String failure) async {
    setState(() => _busy = true);
    try {
      await action();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(failure)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _showPin() => _run(() async {
        final pin = await widget.service.getDeliveryPin(widget.order.id);
        if (!mounted) return;
        await showDialog<void>(
          context: context,
          builder: (dialog) => AlertDialog(
            title: const Text('Delivery PIN'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SelectableText(pin,
                    style: Theme.of(dialog).textTheme.headlineMedium),
                const SizedBox(height: 12),
                const Text(
                    'Give this PIN to the transporter when you receive your order.'),
              ],
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(dialog),
                  child: const Text('Done')),
            ],
          ),
        );
      }, 'Could not load your delivery PIN.');

  Future<void> _complete() => _run(() async {
        final order = widget.order;
        var value = '';
        final pin = await showDialog<String>(
          context: context,
          builder: (dialog) => StatefulBuilder(
            builder: (context, refresh) => AlertDialog(
              title: const Text('Confirm handover'),
              content: TextField(
                autofocus: true,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                maxLength: 8,
                decoration:
                    const InputDecoration(labelText: '8-digit PIN from buyer'),
                onChanged: (text) => refresh(() => value = text),
              ),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(dialog),
                    child: const Text('Cancel')),
                FilledButton(
                  onPressed: value.length == 8
                      ? () => Navigator.pop(dialog, value)
                      : null,
                  child: const Text('Confirm delivery'),
                ),
              ],
            ),
          ),
        );
        if (pin == null || !mounted) return;
        await widget.service.updateDeliveryStage(order, 'delivered', pin: pin);
      }, 'Delivery could not be confirmed. Check the PIN and current delivery status.');

  Future<void> _reportAttempt() => _run(() async {
        final order = widget.order;
        final reason = await showDialog<String>(
          context: context,
          builder: (dialog) => SimpleDialog(
            title: const Text('Why was delivery unsuccessful?'),
            children: [
              for (final reason in [
                'Receiver unavailable',
                'Address could not be reached',
                'Receiver declined',
                'Other',
              ])
                SimpleDialogOption(
                  onPressed: () => Navigator.pop(dialog, reason),
                  child: Text(reason),
                ),
            ],
          ),
        );
        if (reason == null || !mounted) return;
        await widget.service.updateDeliveryStage(order, 'delivery_attempted',
            attemptReason: reason);
      }, 'Could not record the delivery attempt.');

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    if (!DeliveryProgressActions.canShow(order)) {
      return const SizedBox.shrink();
    }
    final stage = order.deliveryStage;
    final (label, nextStage) = switch (stage) {
      '' => ('Mark picked up', 'picked_up'),
      'picked_up' => ('Start delivery', 'out_for_delivery'),
      'delivery_attempted' => ('Retry delivery', 'out_for_delivery'),
      _ => ('', ''),
    };
    return CardActions(
      minimumWidth: 210,
      children: [
        if (widget.isBuyer)
          OutlinedButton.icon(
            onPressed: _busy ? null : _showPin,
            icon: const Icon(Icons.pin_outlined),
            label: const Text('Show delivery PIN'),
          ),
        if (widget.isDriver && nextStage.isNotEmpty)
          FilledButton(
            onPressed: _busy
                ? null
                : () => _run(
                      () =>
                          widget.service.updateDeliveryStage(order, nextStage),
                      'Could not update the delivery status.',
                    ),
            child: Text(label),
          ),
        if (widget.isDriver && stage == 'out_for_delivery') ...[
          FilledButton(
            onPressed: _busy ? null : _complete,
            child: const Text('Confirm with PIN'),
          ),
          OutlinedButton(
            onPressed: _busy ? null : _reportAttempt,
            child: const Text('Record unsuccessful attempt'),
          ),
        ],
      ],
    );
  }
}
