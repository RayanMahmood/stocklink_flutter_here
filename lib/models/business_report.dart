import 'market_order.dart';
import 'product.dart';

DateTime businessDay(DateTime value) {
  final local = value.toUtc().add(const Duration(hours: 5));
  return DateTime.utc(local.year, local.month, local.day);
}

DateTime completedDay(MarketOrder order) =>
    businessDay(order.deliveryMilestones['delivered'] ??
        order.updatedAt ??
        order.createdAt);

enum ReportPeriod { day, week, month, year, custom }

class BusinessRange {
  final DateTime start, end;
  const BusinessRange(this.start, this.end);
  bool includes(DateTime day) => !day.isBefore(start) && !day.isAfter(end);
  factory BusinessRange.forDate(DateTime day, ReportPeriod period) {
    final start = DateTime.utc(day.year, day.month, day.day);
    switch (period) {
      case ReportPeriod.day:
        return BusinessRange(start, start);
      case ReportPeriod.week:
        final monday = start.subtract(Duration(days: start.weekday - 1));
        return BusinessRange(monday, monday.add(const Duration(days: 6)));
      case ReportPeriod.month:
        return BusinessRange(DateTime.utc(day.year, day.month),
            DateTime.utc(day.year, day.month + 1, 0));
      case ReportPeriod.year:
        return BusinessRange(
            DateTime.utc(day.year), DateTime.utc(day.year, 12, 31));
      case ReportPeriod.custom:
        throw ArgumentError('Select two dates');
    }
  }
}

class BookEntry {
  final String id, kind, label, product;
  final DateTime day;
  final double amount;
  const BookEntry(
      this.id, this.kind, this.label, this.product, this.day, this.amount);
  factory BookEntry.fromMap(String id, Map<String, dynamic> m) => BookEntry(
      id,
      m['kind'],
      m['label'],
      m['product'],
      DateTime.parse(m['day'] + 'T00:00:00Z'),
      (m['amount'] as num).toDouble());
}

double merchandise(MarketOrder order) => order.subtotal > 0
    ? order.subtotal
    : (order.total - order.deliveryCharge).clamp(0, double.infinity).toDouble();

class BusinessReport {
  final BusinessRange range;
  final sales = <MarketOrder>[], purchases = <MarketOrder>[];
  final expenses = <BookEntry>[];
  final missing = <String, String>{};
  final costs = <String, List<BookEntry>>{};
  double revenue = 0,
      purchasesTotal = 0,
      costOfSales = 0,
      overhead = 0,
      inventory = 0;
  int unpriced = 0;
  double? get profit =>
      missing.isEmpty ? revenue - costOfSales - overhead : null;
  double? cost(String product, DateTime date) {
    for (final entry in costs[product] ?? const <BookEntry>[]) {
      if (!entry.day.isAfter(date)) return entry.amount;
    }
    return null;
  }

  BusinessReport(
      String uid,
      this.range,
      Iterable<MarketOrder> incoming,
      Iterable<MarketOrder> outgoing,
      Iterable<Product> products,
      Iterable<BookEntry> entries,
      DateTime today) {
    for (final entry in entries) {
      if (entry.kind == 'cost') {
        (costs[entry.product] ??= []).add(entry);
      } else if (entry.kind == 'expense' && range.includes(entry.day)) {
        expenses.add(entry);
        overhead += entry.amount;
      }
    }
    for (final history in costs.values) {
      history.sort((a, b) => b.day.compareTo(a.day));
    }
    for (final p
        in products.where((p) => p.sellerId == uid && p.stockCount > 0)) {
      final price = cost(p.id, today);
      if (price == null) {
        unpriced++;
      } else {
        inventory += price * p.stockCount;
      }
    }
    for (final o in incoming) {
      if (o.sellerId != uid ||
          !o.isDelivered ||
          !range.includes(completedDay(o))) {
        continue;
      }
      sales.add(o);
      revenue += merchandise(o);
      if (o.items.isEmpty) {
        missing['order-${o.id}'] = 'Missing lines for order ${o.id}';
      }
      for (final line in o.items) {
        final id = line['productId']?.toString() ?? '';
        final qty = int.tryParse(line['quantity'].toString()) ?? 0;
        final price = cost(id, completedDay(o));
        if (price == null || qty < 1) {
          missing[id] = line['name']?.toString() ?? 'Unknown item';
        } else {
          costOfSales += price * qty;
        }
      }
    }
    for (final o in outgoing) {
      if (o.buyerId == uid &&
          o.isDelivered &&
          range.includes(completedDay(o))) {
        purchases.add(o);
        purchasesTotal += o.total;
      }
    }
  }
}

Map<String, List<MarketOrder>> tradeHistory(
    String uid, Iterable<MarketOrder> orders, bool suppliers) {
  final result = <String, List<MarketOrder>>{};
  for (final order in orders) {
    if ((suppliers ? order.buyerId : order.sellerId) != uid) continue;
    final id = suppliers ? order.sellerId : order.buyerId;
    if (id.isNotEmpty) (result[id] ??= []).add(order);
  }
  for (final list in result.values) {
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }
  return result;
}
