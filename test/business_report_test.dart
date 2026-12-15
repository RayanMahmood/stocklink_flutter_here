import 'package:flutter_test/flutter_test.dart';
import 'package:stocklink/models/business_report.dart';
import 'package:stocklink/models/market_order.dart';
import 'package:stocklink/models/product.dart';
import 'package:stocklink/services/business_pdf.dart';

void main() {
  final day = DateTime.utc(2026, 12, 16);
  final range = BusinessRange.forDate(day, ReportPeriod.week);
  MarketOrder sale(String id,
          {String buyer = 'customer',
          String seller = 'trader',
          String status = 'delivered'}) =>
      MarketOrder(
          id: id,
          buyerId: buyer,
          sellerId: seller,
          status: status,
          total: 650,
          subtotal: 400,
          deliveryCharge: 250,
          createdAt: day,
          items: const [
            {
              'name': 'Tea',
              'productId': 'tea',
              'quantity': 2,
              'unitPrice': 200,
              'subtotal': 400
            }
          ]);
  final orders = [
    sale('one'),
    sale('two', status: 'cancelled'),
    sale('three', buyer: 'trader', seller: 'supplier')
  ];
  final items = [
    const Product(
        id: 'tea',
        title: 'Tea',
        sellerId: 'trader',
        description: '',
        price: 200,
        stockCount: 10)
  ];
  BusinessReport report(List<BookEntry> entries) =>
      BusinessReport('trader', range, orders, orders, items, entries, day);
  test('Monday to Sunday in Pakistan, crossing UTC midnight', () {
    expect(range.start, DateTime.utc(2026, 12, 14));
    expect(range.end, DateTime.utc(2026, 12, 20));
    expect(businessDay(DateTime.utc(2026, 12, 15, 19)), day);
  });
  test(
      'separate purchases and exclude shipping, cancellations and future costs',
      () {
    final data = report([
      BookEntry('a', 'cost', 'Tea', 'tea', day, 110),
      BookEntry(
          'b', 'cost', 'Tea', 'tea', day.add(const Duration(days: 1)), 135),
      BookEntry('c', 'expense', 'Fuel', '', day, 20)
    ]);
    expect(data.revenue, 400);
    expect(data.purchasesTotal, 650);
    expect(data.profit, 160);
    expect(data.inventory, 1100);
    expect(report([]).profit, isNull);
    expect(report([]).missing.keys, contains('tea'));
  });
  test('contacts grouped by counterparty ID', () {
    expect(tradeHistory('trader', orders, false)['customer'], hasLength(2));
    expect(tradeHistory('trader', orders, true).keys, ['supplier']);
  });
  test('invoice and reports produce PDFs using order totals', () async {
    final lines = invoiceLines(orders.first).join(' ');
    expect(lines, contains('INV-one'));
    expect(lines, contains('PKR 650.00'));
    expect(lines, contains('Tea'));
    for (final bytes in [
      await invoicePdf(orders.first),
      await reportPdf('Trader', report([]))
    ]) {
      expect(String.fromCharCodes(bytes.take(4)), '%PDF');
    }
  });
}
