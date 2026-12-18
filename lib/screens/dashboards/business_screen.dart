import '../../widgets/stocklink_icon_tile.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../core/formatters.dart';
import '../../models/business_report.dart';
import '../../models/models.dart';
import '../../providers/session_provider.dart';
import '../../services/business_book.dart';
import '../../services/business_pdf.dart';
import '../../services/catalog_service.dart';
import '../../services/order_service.dart';
import '../../theme/app_theme.dart';
import '../shared/orders_screen.dart';

class BusinessScreen extends StatefulWidget {
  final AppUser user;
  const BusinessScreen({super.key, required this.user});
  @override
  State<BusinessScreen> createState() => _BusinessScreenState();
}

class _BusinessScreenState extends State<BusinessScreen> {
  late final book = BusinessBook(widget.user.uid);
  late final entries = book.watch();
  late final sales = OrderService().watchOrdersForUser(widget.user);
  late final purchases = OrderService().watchPurchaseOrders(book.uid);
  late final listings = CatalogService().watchSellerProducts(book.uid);
  DateTime get today => businessDay(DateTime.now());
  ReportPeriod selection = ReportPeriod.month;
  late BusinessRange range = BusinessRange.forDate(today, selection);
  bool busy = false;
  void message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  Future<void> save(Future<void> Function() action) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await action();
      if (mounted) message('Saved');
    } catch (_) {
      if (mounted) {
        message(
            'Could not save. Check your connection and refresh the record.');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> edit({String? product, String? name, double? amount}) async {
    var label = name ?? '';
    var value = amount?.toStringAsFixed(2) ?? '';
    var day = today;
    final key = GlobalKey<FormState>();
    final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => StatefulBuilder(
            builder: (ctx, update) => AlertDialog(
                    scrollable: true,
                    title: Text(
                        product == null ? 'Record expense' : 'Set unit cost'),
                    content: Form(
                        key: key,
                        child:
                            Column(mainAxisSize: MainAxisSize.min, children: [
                          if (product == null)
                            TextFormField(
                                maxLength: 100,
                                decoration: const InputDecoration(
                                    labelText: 'Expense description'),
                                onChanged: (s) => label = s.trim(),
                                validator: (_) => label.isEmpty
                                    ? 'Enter a description'
                                    : null)
                          else
                            Text(
                                '$name • Replaces any cost for the selected date.'),
                          const SizedBox(height: 12),
                          TextFormField(
                              initialValue: value,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                      decimal: true),
                              decoration: const InputDecoration(
                                  labelText: 'Amount in PKR'),
                              onChanged: (s) => value = s.trim(),
                              validator: (_) {
                                final n = double.tryParse(value);
                                if (n == null ||
                                    !n.isFinite ||
                                    n < 0 ||
                                    n > 100000000000 ||
                                    (product == null && n == 0) ||
                                    !RegExp(r'^\d+(\.\d{1,2})?$')
                                        .hasMatch(value)) {
                                  return 'Enter a valid amount';
                                }
                                return null;
                              }),
                          TextButton.icon(
                              icon: const Icon(Icons.calendar_today),
                              onPressed: () async {
                                final pick = await showDatePicker(
                                    context: ctx,
                                    firstDate: DateTime(1900),
                                    lastDate: today,
                                    initialDate: day);
                                if (pick != null && ctx.mounted) {
                                  update(() => day = pick);
                                }
                              },
                              label: Text(Formatters.date(day))),
                        ])),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text('Cancel')),
                      FilledButton(
                          onPressed: () {
                            if (key.currentState!.validate()) {
                              Navigator.pop(ctx, true);
                            }
                          },
                          child: const Text('Save'))
                    ])));
    if (ok == true && mounted) {
      await save(
          () => book.record(label, double.parse(value), day, product: product));
    }
  }

  Future<void> changePeriod(ReportPeriod next) async {
    BusinessRange? chosen;
    if (next == ReportPeriod.custom) {
      final picked = await showDateRangePicker(
          context: context, firstDate: DateTime(1900), lastDate: today);
      if (picked == null) return;
      chosen = BusinessRange(periodDay(picked.start), periodDay(picked.end));
    } else {
      chosen = BusinessRange.forDate(today, next);
    }
    if (mounted) {
      setState(() {
        selection = next;
        range = chosen!;
      });
    }
  }

  DateTime periodDay(DateTime day) =>
      DateTime.utc(day.year, day.month, day.day);

  Widget live<T>(Stream<List<T>> stream, Widget Function(List<T>) buildList) =>
      StreamBuilder<List<T>>(
          stream: stream,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Center(
                  child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                          'Business data unavailable. Check your account access, Firebase rules and connection.')));
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            return buildList(snapshot.data!);
          });

  @override
  Widget build(BuildContext context) {
    final user = context.watch<SessionProvider>().profile;
    if (user == null ||
        user.uid != widget.user.uid ||
        user.role != 'wholesaler' ||
        !user.isApproved) {
      return const Scaffold(
          body: Center(
              child: Text('Sign in with an approved wholesale account.')));
    }
    return DefaultTabController(
        length: 4,
        child: Scaffold(
            appBar: AppBar(
                title: const StockLinkScreenTitle('My business',
                    icon: Icons.insights_rounded),
                bottom: const TabBar(
                    isScrollable: true,
                    tabAlignment: TabAlignment.start,
                    tabs: [
                      Tab(text: 'Reports'),
                      Tab(text: 'Stock'),
                      Tab(text: 'Customers'),
                      Tab(text: 'Suppliers')
                    ])),
            body: SafeArea(
                child: Column(children: [
              if (busy) const LinearProgressIndicator(),
              Expanded(
                  child: live(
                      sales,
                      (incoming) => live(
                          purchases,
                          (outgoing) => live(
                              listings,
                              (products) => live(
                                  entries,
                                  (records) => TabBarView(children: [
                                        summary(BusinessReport(
                                            book.uid,
                                            range,
                                            incoming,
                                            outgoing,
                                            products,
                                            records,
                                            today)),
                                        inventory(products, records, outgoing),
                                        contacts(incoming, false),
                                        contacts(outgoing, true)
                                      ]))))))
            ]))));
  }

  Widget metric(String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child:
          Wrap(alignment: WrapAlignment.spaceBetween, spacing: 12, children: [
        Text(label),
        Text(value,
            style: const TextStyle(
                fontWeight: FontWeight.bold, color: AppTheme.blue))
      ]));
  Widget panel(List<Widget> items) => Card(
      child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: items)));
  Widget heading(String text) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Text(text, style: Theme.of(context).textTheme.titleMedium));
  Widget summary(BusinessReport report) =>
      ListView(padding: const EdgeInsets.all(14), children: [
        Wrap(spacing: 6, runSpacing: 4, children: [
          for (final p in ReportPeriod.values)
            ChoiceChip(
                showCheckmark: false,
                selectedColor: AppTheme.surfaceElevated,
                label: Text(const [
                  'Today',
                  'Week',
                  'Month',
                  'Year',
                  'Custom'
                ][p.index]),
                selected: p == selection,
                onSelected: (_) => changePeriod(p))
        ]),
        heading(
            '${Formatters.date(range.start)} – ${Formatters.date(range.end)}'),
        Container(
          decoration: AppTheme.headerGradientDecoration(),
          padding: const EdgeInsets.all(20),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                children: [
                  Icon(Icons.insights_rounded, color: Color(0xFF98EFDF)),
                  Text('Estimated operating profit',
                      style: TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w600)),
                ]),
            const SizedBox(height: 10),
            Text(report.profit == null ? 'Incomplete' : pkr(report.profit!),
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    )),
            if (report.profit == null)
              const Text('Complete the missing costs and quantities below.',
                  style: TextStyle(color: Colors.white)),
          ]),
        ),
        const SizedBox(height: 12),
        panel([
          metric(
              'Delivered sales (${report.sales.length})', pkr(report.revenue)),
          metric('Cost of goods sold',
              report.profit == null ? 'Incomplete' : pkr(report.costOfSales)),
          metric('Operating expenses', pkr(report.overhead)),
          const Divider(),
          metric('Purchases incl. freight', pkr(report.purchasesTotal)),
          const Text(
              'Sales exclude delivery. Profit uses unit costs effective on delivery and recorded expenses. Purchases are shown separately.'),
          if (report.missing.isNotEmpty) heading('Missing costs or quantities'),
          for (final entry in report.missing.entries)
            ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(entry.value),
                subtitle: Text(entry.key),
                trailing: entry.key.isEmpty || entry.key.startsWith('order-')
                    ? null
                    : IconButton(
                        tooltip: 'Set cost',
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () =>
                            edit(product: entry.key, name: entry.value))),
          const Text(
              'Pakistan time • Missing delivery dates use the last update or order date.'),
        ]),
        const SizedBox(height: 12),
        FilledButton.icon(
            onPressed: () => exportPdf(
                context,
                'StockLink-${dateKey(range.start)}.pdf',
                () => reportPdf(widget.user.businessName, report)),
            icon: const Icon(Icons.picture_as_pdf),
            label: const Text('Export business report')),
        const SizedBox(height: 8),
        OutlinedButton.icon(
            onPressed: () => edit(),
            icon: const Icon(Icons.add),
            label: const Text('Record expense')),
        heading('Expenses in this period'),
        if (report.expenses.isEmpty) const Text('No expenses recorded.'),
        for (final e in report.expenses)
          Card(
              child: ListTile(
                  title: Text(e.label),
                  subtitle:
                      Text('${Formatters.date(e.day)} • ${pkr(e.amount)}'),
                  trailing: IconButton(
                      tooltip: 'Delete expense',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () async {
                        final ok = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                                    title: const Text('Delete expense?'),
                                    content: Text(e.label),
                                    actions: [
                                      TextButton(
                                          onPressed: () => Navigator.pop(ctx),
                                          child: const Text('Cancel')),
                                      TextButton(
                                          onPressed: () =>
                                              Navigator.pop(ctx, true),
                                          child: const Text('Delete'))
                                    ]));
                        if (ok == true && mounted) {
                          await save(() => book.entries.doc(e.id).delete());
                        }
                      }))),
      ]);

  Future<void> receive(
      MarketOrder order, int index, List<Product> products) async {
    final line = order.items[index];
    final options = products.where((p) => p.unit == line['unit']).toList();
    if (options.isEmpty) {
      message('Create a listing with the same unit first.');
      return;
    }
    final choice = await showDialog<Product>(
        context: context,
        builder: (ctx) => SimpleDialog(
                title: Text(
                    'Add ${line["quantity"]} × ${line["name"]} to which listing?'),
                children: [
                  for (final p in options)
                    SimpleDialogOption(
                        onPressed: () => Navigator.pop(ctx, p),
                        child: Text('${p.title} • ${p.stockCount} ${p.unit}'))
                ]));
    if (choice == null || !mounted) return;
    final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
                title: const Text('Confirm stock receipt'),
                content: Text(
                    'Add ${line["quantity"]} ${choice.unit} to ${choice.title}? Each line can be received once.'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Cancel')),
                  FilledButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('Receive'))
                ]));
    if (ok == true && mounted) {
      await save(() => book.receive(order, index, choice));
    }
  }

  Widget inventory(List<Product> products, List<BookEntry> records,
      List<MarketOrder> orders) {
    final report =
        BusinessReport(book.uid, range, [], [], products, records, today);
    final received =
        records.where((e) => e.kind == 'receipt').map((e) => e.id).toSet();
    final low = products.where((p) => p.stockCount < 30).length;
    final waiting = <Widget>[];
    for (final o
        in orders.where((o) => o.isDelivered && o.buyerId == book.uid)) {
      for (var i = 0; i < o.items.length; i++) {
        final index = i;
        if (received.contains('receipt_${o.id}_$index')) continue;
        final line = o.items[index];
        waiting.add(Card(
            child: ListTile(
                title: Text('${line["name"]} × ${line["quantity"]}'),
                subtitle: Text('${o.sellerName} • #${o.id}'),
                trailing: IconButton(
                    tooltip: 'Match and receive stock',
                    icon: const Icon(Icons.add_box_outlined),
                    onPressed: () => receive(o, index, products)))));
      }
    }
    return ListView(padding: const EdgeInsets.all(14), children: [
      panel([
        metric('Priced inventory today', pkr(report.inventory)),
        Text('${report.unpriced} unpriced • $low below 30 units'),
        const Text(
            'Set the purchase cost for each unit. Apply earlier dates to cover past sales.')
      ]),
      heading('Delivered items to receive'),
      if (waiting.isEmpty) const Text('No outstanding receipts.'),
      ...waiting,
      heading('Unit costs and margins'),
      if (products.isEmpty)
        const Text('Add your first wholesale listing to track stock.'),
      for (final p in products)
        Builder(builder: (_) {
          final cost = report.cost(p.id, today);
          return Card(
              child: ListTile(
                  title: Text(p.title),
                  subtitle: Text(
                      '${p.stockCount} ${p.unit} • Sell ${pkr(p.price)}\n${cost == null ? "Set unit cost" : "Cost ${pkr(cost)} • Margin ${p.price > 0 ? "${((p.price - cost) * 100 / p.price).toStringAsFixed(1)}%" : "unavailable"}"}'),
                  trailing: IconButton(
                      tooltip: 'Edit unit cost',
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: () =>
                          edit(product: p.id, name: p.title, amount: cost))));
        }),
      heading('Receipt and cost history'),
      for (final e in records.where((e) => e.kind != 'expense'))
        ListTile(
            title: Text(e.label),
            subtitle: Text(
                '${Formatters.date(e.day)} • ${e.kind == "receipt" ? "Received ${e.amount.toInt()} units" : pkr(e.amount)}')),
    ]);
  }

  Widget contacts(List<MarketOrder> orders, bool suppliers) {
    final groups = tradeHistory(book.uid, orders, suppliers);
    return _Contacts(groups: groups, suppliers: suppliers);
  }
}

class _Contacts extends StatefulWidget {
  final Map<String, List<MarketOrder>> groups;
  final bool suppliers;
  const _Contacts({required this.groups, required this.suppliers});
  @override
  State<_Contacts> createState() => _ContactsState();
}

class _ContactsState extends State<_Contacts> {
  String query = '';
  @override
  Widget build(BuildContext context) {
    final suppliers = widget.suppliers;
    final cards = <Widget>[];
    for (final entry in widget.groups.entries) {
      final list = entry.value;
      final o = list.first;
      final name = suppliers
          ? o.sellerName
          : (o.buyerBusinessName.isEmpty ? o.buyerName : o.buyerBusinessName);
      final contact =
          suppliers ? o.pickupCity : '${o.buyerName} ${o.buyerPhone}';
      if (!'$name $contact ${entry.key}'.toLowerCase().contains(query)) {
        continue;
      }
      final total = list.where((o) => o.isDelivered).fold<double>(
          0, (v, o) => v + (suppliers ? o.total : merchandise(o)));
      cards.add(Card(
          child: ExpansionTile(
              title: Text(name.isEmpty ? entry.key : name),
              subtitle: Text('${list.length} orders • Delivered ${pkr(total)}'),
              children: [
            if (contact.trim().isNotEmpty)
              ListTile(title: SelectableText(contact)),
            for (final order in list)
              ListTile(
                  title: Text(
                      '${Formatters.date(order.createdAt)} • ${order.trackingLabel}'),
                  subtitle: Text('#${order.id} • ${pkr(order.total)}'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push<void>(
                      MaterialPageRoute(
                          builder: (_) => OrdersScreen(
                              initialOrder: order, purchasesOnly: suppliers))))
          ])));
    }
    return ListView(padding: const EdgeInsets.all(14), children: [
      TextField(
          decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: suppliers ? 'Search suppliers' : 'Search customers'),
          onChanged: (v) => setState(() => query = v.trim().toLowerCase())),
      const SizedBox(height: 10),
      if (cards.isEmpty) const Text('No matching trading partners.'),
      ...cards
    ]);
  }
}
