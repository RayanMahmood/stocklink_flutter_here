import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stocklink/models/market_order.dart';
import 'package:stocklink/widgets/order_insights.dart';

MarketOrder order(String id,
        {String status = 'delivered',
        String seller = 'vendor',
        String buyer = 'buyer'}) =>
    MarketOrder(
        id: id,
        buyerId: buyer,
        sellerId: seller,
        status: status,
        total: 1250,
        subtotal: 1000,
        deliveryCharge: 250,
        createdAt: DateTime.utc(2025, 12, 30),
        deliveryMilestones: {
          'delivered': DateTime.utc(2025, 12, 31, 19)
        },
        items: const [
          {'name': 'Tea', 'quantity': 5}
        ]);

void main() {
  testWidgets('overview controls share the card width with larger text',
      (tester) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    for (final width in [320.0, 390.0, 448.0]) {
      await tester.binding.setSurfaceSize(Size(width, 700));
      const orders =
          AsyncSnapshot.withData(ConnectionState.active, <MarketOrder>[]);
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: MediaQuery(
        data: MediaQueryData(
            size: Size(width, 700), textScaler: const TextScaler.linear(1.5)),
        child: SingleChildScrollView(
            child: Padding(
                padding: const EdgeInsets.all(16),
                child: OrderOverview(
                    uid: 'vendor',
                    sales: orders,
                    purchases: orders,
                    openOrders: (_) {}))),
      ))));
      for (final pair in [
        ['Sales', 'Purchases'],
        ['Daily', 'Monthly']
      ]) {
        Rect bounds(String label) => tester.getRect(find
            .ancestor(of: find.text(label), matching: find.byType(InkWell))
            .first);
        final left = bounds(pair.first);
        final right = bounds(pair.last);
        expect(left.width, closeTo(right.width, 0.1));
        expect(left.top, right.top);
        expect(left.height, right.height);
        expect(left.height, greaterThanOrEqualTo(48));
        expect(left.right, closeTo(right.left, 0.1));
      }
      expect(tester.takeException(), isNull);
    }
  });

  test('sales use delivery in Pakistan, scoped by seller and excluding freight',
      () {
    final orders = [
      order('1'),
      order('2', seller: 'other'),
      order('3', status: 'cancelled'),
      order('4', status: 'confirmed')
    ];
    for (final monthly in [true, false]) {
      final summary = OrderInsights(orders, 'vendor', false, monthly);
      expect(summary.totals, {DateTime.utc(2026, 1, 1): 1000});
      expect(summary.active, 1);
    }
    expect(
        OrderInsights(orders, 'buyer', true, true).totals.values.single, 2500);
    expect(period(DateTime.utc(2026), true, -1), DateTime.utc(2025, 12));
    expect(period(DateTime.utc(2026), false, -1), DateTime.utc(2025, 12, 31));
  });
  testWidgets('small phone switches sales, purchases and dates',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    bool? opened;
    final sale = MarketOrder(
        id: 't',
        buyerId: 'buyer',
        sellerId: 'vendor',
        status: 'delivered',
        createdAt: DateTime.now(),
        total: 1250,
        deliveryCharge: 250,
        items: const [
          {'name': 'Tea', 'quantity': 5}
        ]);
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
                child: OrderOverview(
                    uid: 'vendor',
                    sales:
                        AsyncSnapshot.withData(ConnectionState.active, [sale]),
                    purchases: const AsyncSnapshot.withData(
                        ConnectionState.active, <MarketOrder>[]),
                    openOrders: (buy) => opened = buy)))));
    expect(find.text('5 × Tea'), findsOneWidget);
    await tester.tap(find.text('Daily'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Previous period'));
    await tester.pumpAndSettle();
    expect(find.text('No completed orders in this period.'), findsOneWidget);
    await tester.tap(find.byTooltip('Next period'));
    await tester.pumpAndSettle();
    expect(find.text('5 × Tea'), findsOneWidget);
    await tester.tap(find.text('Purchases'));
    await tester.pumpAndSettle();
    expect(find.text('Purchase overview'), findsOneWidget);
    final link = find.textContaining('View all orders');
    await tester.ensureVisible(link);
    await tester.tap(link);
    await tester.pumpAndSettle();
    expect(opened, true);
    expect(tester.takeException(), isNull);
  });
}
