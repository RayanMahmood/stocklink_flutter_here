import '../screens/shared/orders_screen.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../core/formatters.dart';
import '../models/market_order.dart';
import '../theme/app_theme.dart';

DateTime reportingDate(DateTime time) {
  final pk = time.toUtc().add(const Duration(hours: 5));
  return DateTime.utc(pk.year, pk.month, pk.day);
}

DateTime period(DateTime day, bool monthly, [int offset = 0]) => monthly
    ? DateTime.utc(day.year, day.month + offset)
    : DateTime.utc(day.year, day.month, day.day + offset);

class OrderInsights {
  OrderInsights(
      Iterable<MarketOrder> orders, String uid, this.buying, bool monthly) {
    for (final order in orders) {
      if (uid.isEmpty || (buying ? order.buyerId : order.sellerId) != uid) {
        continue;
      }
      if (order.isPending || order.isConfirmed || order.isDispatched) active++;
      if (!order.isDelivered) continue;
      final date = order.deliveryMilestones['delivered'] ??
          order.updatedAt ??
          order.createdAt;
      final key = period(reportingDate(date), monthly);
      (groups[key] ??= []).add(order);
      totals[key] = (totals[key] ?? 0) + amount(order);
    }
  }

  final bool buying;
  int active = 0;
  final groups = <DateTime, List<MarketOrder>>{};
  final totals = <DateTime, double>{};

  double amount(MarketOrder order) => buying
      ? order.total
      : order.subtotal > 0
          ? order.subtotal
          : (order.total - order.deliveryCharge)
              .clamp(0, double.infinity)
              .toDouble();
}

class OrderOverview extends StatefulWidget {
  const OrderOverview(
      {super.key,
      required this.uid,
      this.sales,
      this.purchases,
      required this.openOrders});
  final String uid;
  final AsyncSnapshot<List<MarketOrder>>? sales, purchases;
  final void Function(bool buying) openOrders;
  @override
  State<OrderOverview> createState() => _OrderOverviewState();
}

class _OrderOverviewState extends State<OrderOverview> {
  bool monthly = true;
  bool purchases = false;
  DateTime? selected;

  @override
  Widget build(BuildContext context) {
    final buying = widget.sales == null || purchases;
    final snapshot = (buying ? widget.purchases : widget.sales)!;
    final current = period(reportingDate(DateTime.now()), monthly);
    final date = period(selected ?? current, monthly);
    final data =
        OrderInsights(snapshot.data ?? [], widget.uid, buying, monthly);
    final rows = data.groups[date] ?? const <MarketOrder>[];
    final total = data.totals[date] ?? 0.0;
    final previous = data.totals[period(date, monthly, -1)] ?? 0.0;
    final days = [for (int i = -5; i <= 0; i++) period(date, monthly, i)];
    final peak = days.fold<double>(
        0, (v, d) => (data.totals[d] ?? 0) > v ? data.totals[d]! : v);
    final items = <String, int>{};
    for (final row in rows) {
      for (final line in row.items) {
        final name = line['name']?.toString() ?? 'Item';
        final qty = int.tryParse(line['quantity'].toString()) ?? 0;
        if (qty > 0) items[name] = (items[name] ?? 0) + qty;
      }
    }
    final top = items.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final style = Theme.of(context).textTheme;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(buying ? 'Purchase overview' : 'Sales overview',
                    style: style.titleMedium?.copyWith(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.navy)),
              ),
              const SizedBox(height: 12),
              if (widget.sales != null && widget.purchases != null) ...[
                _OverviewSwitch(
                  labels: const ['Sales', 'Purchases'],
                  second: buying,
                  filled: true,
                  onChanged: (value) => setState(() => purchases = value),
                ),
                const SizedBox(height: 6),
              ],
              if (snapshot.hasError)
                const Text(
                    'Order history unavailable. Check your connection and reopen this dashboard.')
              else if (!snapshot.hasData)
                const LinearProgressIndicator()
              else ...[
                _OverviewSwitch(
                  labels: const ['Daily', 'Monthly'],
                  second: monthly,
                  onChanged: (value) => setState(() {
                    if (monthly != value) selected = null;
                    monthly = value;
                  }),
                ),
                const SizedBox(height: 4),
                Row(children: [
                  IconButton(
                      tooltip: 'Previous period',
                      icon: const Icon(Icons.chevron_left),
                      onPressed: () =>
                          setState(() => selected = period(date, monthly, -1))),
                  Expanded(
                      child: TextButton(
                          onPressed: () async {
                            final today = reportingDate(DateTime.now());
                            final pick = await showDatePicker(
                                context: context,
                                initialDate:
                                    DateTime(date.year, date.month, date.day),
                                firstDate: DateTime(1900),
                                lastDate: DateTime(
                                    today.year, today.month, today.day));
                            if (mounted && pick != null) {
                              setState(() => selected = pick);
                            }
                          },
                          child: Text(
                              DateFormat(monthly ? 'MMMM yyyy' : 'd MMM yyyy')
                                  .format(date),
                              textAlign: TextAlign.center))),
                  IconButton(
                      tooltip: 'Next period',
                      icon: const Icon(Icons.chevron_right),
                      onPressed: date.isBefore(current)
                          ? () => setState(
                              () => selected = period(date, monthly, 1))
                          : null),
                ]),
                Text(Formatters.money(total),
                    style: style.headlineMedium?.copyWith(
                        color: AppTheme.blue, fontWeight: FontWeight.w900)),
                Text(buying
                    ? 'Delivered purchases including delivery'
                    : 'Delivered sales excluding delivery'),
                Text(
                    'Previous ${monthly ? "month" : "day"}  •  ${Formatters.money(previous)}',
                    style: style.bodySmall),
                const SizedBox(height: 12),
                Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  for (final day in days)
                    Expanded(
                        child: Tooltip(
                      message:
                          '${DateFormat(monthly ? "MMM yyyy" : "d MMM").format(day)}  •  ${Formatters.money(data.totals[day] ?? 0)}',
                      child: InkWell(
                          onTap: () => setState(() => selected = day),
                          child: Column(children: [
                            SizedBox(
                                height: 62,
                                child: Align(
                                    alignment: Alignment.bottomCenter,
                                    child: Container(
                                        width: 20,
                                        height: 2 +
                                            (peak == 0
                                                ? 0
                                                : 60 *
                                                    (data.totals[day] ?? 0) /
                                                    peak),
                                        decoration: BoxDecoration(
                                            color: day == date
                                                ? AppTheme.blue
                                                : const Color(0xff78cec4),
                                            borderRadius:
                                                BorderRadius.circular(5))))),
                            Text(DateFormat(monthly ? 'MMM' : 'dd').format(day),
                                style: style.labelSmall),
                          ])),
                    )),
                ]),
                const Divider(height: 24),
                if (rows.isEmpty)
                  const Text('No completed orders in this period.')
                else ...[
                  Text(
                      '${rows.length} completed  •  Average ${Formatters.money(total / rows.length)}'),
                  if (top.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text('Top products by quantity', style: style.titleSmall),
                    for (final item in top.take(3))
                      Text('${item.value} × ${item.key}'),
                  ],
                  ExpansionTile(
                      tilePadding: EdgeInsets.zero,
                      title: const Text('Order breakdown'),
                      children: [
                        for (final row in rows)
                          ListTile(
                              onTap: () => Navigator.of(context).push<void>(
                                  MaterialPageRoute(
                                      builder: (_) => OrdersScreen(
                                          initialOrder: row,
                                          purchasesOnly: buying))),
                              trailing: const Icon(Icons.chevron_right),
                              contentPadding: EdgeInsets.zero,
                              title:
                                  Text(buying ? row.sellerName : row.buyerName),
                              subtitle: Text(
                                  '#${row.id}  •  ${Formatters.money(data.amount(row))}'))
                      ]),
                ],
                Text(
                    'Pakistan time • Delivery date, or last update or order date when missing.',
                    style: style.bodySmall),
                TextButton.icon(
                    onPressed: () => widget.openOrders(buying),
                    icon: const Icon(Icons.receipt_long_outlined),
                    label: Text('View all orders • ${data.active} active')),
              ],
            ],
          )),
    );
  }
}

class _OverviewSwitch extends StatelessWidget {
  const _OverviewSwitch({
    required this.labels,
    required this.second,
    required this.onChanged,
    this.filled = false,
  });

  final List<String> labels;
  final bool second;
  final bool filled;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(12);
    return Material(
      color: filled ? const Color(0xffeaf4f3) : Colors.transparent,
      borderRadius: radius,
      child: Padding(
        padding: EdgeInsets.all(filled ? 4 : 0),
        child: IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (var i = 0; i < labels.length; i++)
              Expanded(child: _option(context, i, (i == 1) == second)),
          ]),
        ),
      ),
    );
  }

  Widget _option(BuildContext context, int index, bool active) {
    final radius = BorderRadius.circular(filled ? 9 : 0);
    final color = active ? AppTheme.blue : AppTheme.textMuted;
    return Semantics(
      selected: active,
      button: true,
      inMutuallyExclusiveGroup: true,
      child: Ink(
        decoration: BoxDecoration(
          borderRadius: filled ? radius : null,
          color: filled && active ? AppTheme.blue : Colors.transparent,
          border: filled
              ? null
              : Border(
                  bottom: BorderSide(
                      color: active ? AppTheme.blue : AppTheme.border,
                      width: 2)),
        ),
        child: InkWell(
          borderRadius: radius,
          onTap: () => onChanged(index == 1),
          child: Container(
            alignment: Alignment.center,
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            child: Text(labels[index],
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: filled && active ? Colors.white : color,
                    fontWeight: active ? FontWeight.w800 : FontWeight.w600)),
          ),
        ),
      ),
    );
  }
}
