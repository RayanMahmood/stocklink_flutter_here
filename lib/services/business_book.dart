import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/business_report.dart';
import '../models/market_order.dart';
import '../models/product.dart';

String dateKey(DateTime date) => date.toIso8601String().substring(0, 10);

class BusinessBook {
  final String uid;
  BusinessBook(this.uid);
  final db = FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> get entries =>
      db.collection('users').doc(uid).collection('business_entries');
  Stream<List<BookEntry>> watch() => entries.snapshots().map((s) =>
      s.docs.map((d) => BookEntry.fromMap(d.id, d.data())).toList()
        ..sort((a, b) => b.day.compareTo(a.day)));

  Future<void> record(String label, double amount, DateTime day,
      {String? product}) {
    final date = dateKey(day);
    return entries.doc(product == null ? null : 'cost_${product}_$date').set({
      'kind': product == null ? 'expense' : 'cost',
      'label': label,
      'product': product ?? '',
      'day': date,
      'amount': amount,
      'updatedAt': FieldValue.serverTimestamp()
    });
  }

  Future<void> receive(MarketOrder order, int index, Product listing) async {
    final marker = entries.doc('receipt_${order.id}_$index');
    final target = db.collection('products').doc(listing.id);
    await db.runTransaction((tx) async {
      if ((await tx.get(marker)).exists) throw StateError('Already received');
      final raw = (await tx.get(db.collection('orders').doc(order.id))).data();
      final product = (await tx.get(target)).data();
      if (raw == null ||
          raw['buyerId'] != uid ||
          raw['status'] != 'delivered' ||
          product == null ||
          product['sellerId'] != uid) {
        throw StateError('Order or listing changed');
      }
      final item = MarketOrder.fromMap(order.id, raw).items[index];
      final qty = item['quantity'] as int;
      final current = Product.fromMap(listing.id, product);
      if (qty < 1 ||
          item['unit'] != current.unit ||
          item['productId'] != order.items[index]['productId']) {
        throw StateError('Check units');
      }
      final stock = current.stockCount + qty;
      tx.update(target, {
        'stock': stock,
        'stockCount': stock,
        'updatedAt': FieldValue.serverTimestamp()
      });
      tx.set(marker, {
        'kind': 'receipt',
        'label': current.title,
        'product': current.id,
        'amount': qty,
        'day': dateKey(businessDay(DateTime.now())),
        'updatedAt': FieldValue.serverTimestamp()
      });
    });
  }
}
