import 'dart:typed_data';
import 'package:material_ui/material_ui.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/business_report.dart';
import '../models/market_order.dart';
import '../core/formatters.dart';

String pkr(num value) => 'PKR ${value.toStringAsFixed(2)}';

Future<Uint8List> _document(String title, List<String> lines) {
  final doc = pw.Document();
  doc.addPage(pw.MultiPage(
      maxPages: 500,
      header: (_) => pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 18),
          child: pw.Text('StockLink   /   $title',
              style: const pw.TextStyle(
                  fontSize: 18, fontWeight: pw.FontWeight.bold))),
      footer: (context) => pw.Text(
          'StockLink     ${context.pageNumber} / ${context.pagesCount}'),
      build: (_) => [
            for (final line in lines)
              pw.Padding(
                  padding: const pw.EdgeInsets.symmetric(vertical: 5),
                  child: pw.Text(line))
          ]));
  return doc.save();
}

List<String> invoiceLines(MarketOrder o) => [
      'Invoice INV-${o.id}',
      'Order ${o.id}    ${Formatters.date(businessDay(o.createdAt))}    ${o.status}',
      'Seller    ${o.sellerName}',
      'Buyer    ${o.buyerBusinessName}  ${o.buyerName}',
      o.fulfillment == 'delivery'
          ? 'Ship to    ${o.deliveryAddress}, ${o.deliveryCity}'
          : 'Pickup    ${o.pickupAddress} ${o.pickupCity}',
      'ORDER ITEMS',
      for (final i in o.items)
        '${i["name"]}    ${i["quantity"]} ${i["unit"] ?? ""} x ${pkr(i["unitPrice"] ?? 0)}    ${pkr(i["subtotal"] ?? (i["unitPrice"] ?? 0) * (i["quantity"] ?? 0))}',
      'Subtotal    ${pkr(merchandise(o))}',
      'Delivery    ${pkr(o.deliveryCharge)}',
      'Order total    ${pkr(o.total)}',
      'Order summary only. Payment and tax status are unverified.'
    ];
Future<Uint8List> invoicePdf(MarketOrder o) =>
    _document('Invoice', invoiceLines(o));
Future<Uint8List> reportPdf(String business, BusinessReport report) =>
    _document('Business report', [
      business,
      '${Formatters.date(report.range.start)} - ${Formatters.date(report.range.end)} (Pakistan time)',
      'Delivered merchandise sales    ${pkr(report.revenue)}',
      'Purchases including freight    ${pkr(report.purchasesTotal)}',
      'Cost of goods sold    ${report.profit == null ? "Incomplete" : pkr(report.costOfSales)}',
      'Recorded expenses    ${pkr(report.overhead)}',
      'Estimated operating profit    ${report.profit == null ? "Missing unit costs" : pkr(report.profit!)}',
      'Costs use the latest unit cost effective on delivery. Delivery dates fall back to update or creation dates.',
      'Current priced inventory    ${pkr(report.inventory)}    Unpriced listings ${report.unpriced}',
      'SALES',
      for (final o in report.sales)
        '${Formatters.date(completedDay(o))}   ${o.id}   ${o.buyerName}   ${pkr(merchandise(o))}',
      'PURCHASES',
      for (final o in report.purchases)
        '${Formatters.date(completedDay(o))}   ${o.id}   ${o.sellerName}   ${pkr(o.total)}',
      'EXPENSES',
      for (final e in report.expenses)
        '${Formatters.date(e.day)}   ${e.label}   ${pkr(e.amount)}'
    ]);

Future<void> exportPdf(BuildContext context, String name,
    Future<Uint8List> Function() generate) async {
  final print = await showModalBottomSheet<bool>(
      context: context,
      builder: (sheet) => SafeArea(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
            ListTile(
                leading: const Icon(Icons.print_outlined),
                title: const Text('Print or save PDF'),
                onTap: () => Navigator.pop(sheet, true)),
            ListTile(
                leading: const Icon(Icons.share_outlined),
                title: const Text('Share PDF'),
                onTap: () => Navigator.pop(sheet, false)),
          ])));
  if (print == null) return;
  try {
    final bytes = await generate();
    if (print) {
      await Printing.layoutPdf(name: name, onLayout: (_) => bytes);
    } else {
      await Printing.sharePdf(bytes: bytes, filename: name);
    }
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('PDF export failed. Please try again.')));
    }
  }
}
