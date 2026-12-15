import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/delivery_location.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:uuid/uuid.dart';
import '../models/app_user.dart';
import '../models/cart_item.dart';
import '../models/market_order.dart';
import '../models/product.dart';

class OrderService {
  OrderService({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;
  final _uuid = const Uuid();

  Future<List<AppUser>> getEligibleTransporters(MarketOrder order) async {
    if (order.sellerId.isEmpty) return [];
    final seller = await _db.collection('users').doc(order.sellerId).get();
    final pickup = (seller.data()?['city'] as String? ?? '').trim().toLowerCase();
    final destination = order.deliveryCity.trim().toLowerCase();
    final cities = {pickup, destination}..remove('');
    final snapshot = await _db
        .collection('users')
        .where('role', isEqualTo: 'transporter')
        .where('approvalStatus', isEqualTo: 'approved')
        .get();

    final transporters = snapshot.docs
        .map((doc) => AppUser.fromMap(doc.id, doc.data()))
        .where((u) => cities.contains(u.city.trim().toLowerCase()))
        .toList();

    return [
      ...transporters.where((driver) => driver.city.trim().toLowerCase() == pickup),
      ...transporters.where((driver) => driver.city.trim().toLowerCase() != pickup),
    ];
  }

  /// Assign a transporter to an order with city matching validation.
  Future<void> assignTransporterToOrder({
    required String orderId,
    required AppUser transporter,
  }) async {
    final sellerUid = FirebaseAuth.instance.currentUser?.uid;
    if (sellerUid == null) throw StateError('Sign in to assign a transporter.');
    final orderRef = _db.collection('orders').doc(orderId);
    final driverRef = _db.collection('users').doc(transporter.uid);
    await _db.runTransaction((transaction) async {
      final orderDoc = await transaction.get(orderRef);
      final order = orderDoc.data();
      if (order == null || order['sellerId'] != sellerUid ||
          order['fulfillment'] != 'delivery') {
        throw StateError('This order is unavailable for transporter assignment.');
      }
      if (order['status'] == 'dispatched' && order['transporterId'] == transporter.uid) return;
      if (order['status'] != 'confirmed' ||
          (order['transporterId'] as String? ?? '').isNotEmpty) {
        throw StateError('Only confirmed, unassigned deliveries can be assigned.');
      }

      final driverDoc = await transaction.get(driverRef);
      final sellerDoc = await transaction.get(_db.collection('users').doc(sellerUid));
      final seller = sellerDoc.data();
      final pickupCity = (seller?['city'] as String? ?? '').trim();
      final profile = driverDoc.data();
      final orderCity = (order['deliveryCity'] as String? ?? '').trim().toLowerCase();
      final driverCity = (profile?['city'] as String? ?? '').trim();
      final normalizedDriverCity = driverCity.toLowerCase();
      if (profile?['role'] != 'transporter' ||
          profile?['approvalStatus'] != 'approved' ||
          orderCity.isEmpty ||
          driverCity.isEmpty ||
          (orderCity != normalizedDriverCity &&
              pickupCity.toLowerCase() != normalizedDriverCity)) {
        throw StateError(
          'Select an approved transporter from the pickup or delivery city.',
        );
      }

      transaction.update(orderRef, _dispatchFields(
        transporterId: transporter.uid,
        transporterName: profile?['displayName'] as String? ?? transporter.displayName,
        transporterCity: driverCity,
        seller: seller,
        order: order,
      ));
    });
  }

  Stream<List<MarketOrder>> watchAvailableDeliveries() => _db
      .collection('orders')
      .where('fulfillment', isEqualTo: 'delivery')
      .where('status', isEqualTo: 'confirmed')
      .snapshots()
      .map((snapshot) => snapshot.docs
          .map((doc) => MarketOrder.fromMap(doc.id, doc.data()))
          .where((order) => order.transporterId.isEmpty)
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt)));

  Future<void> claimDelivery(String orderId) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) throw StateError('Sign in to accept a delivery.');
    final orderRef = _db.collection('orders').doc(orderId);
    final users = _db.collection('users');
    await _db.runTransaction((transaction) async {
      final order = (await transaction.get(orderRef)).data();
      if (order == null || order['fulfillment'] != 'delivery') {
        throw StateError('This delivery is unavailable.');
      }

      final assignedUid = order['transporterId'] as String? ?? '';
      if (order['status'] == 'dispatched' && assignedUid == uid) return;
      if (order['status'] != 'confirmed' || assignedUid.isNotEmpty) {
        throw StateError('This delivery is no longer available.');
      }

      final driver = (await transaction.get(users.doc(uid))).data();
      if (driver == null ||
          driver['role'] != 'transporter' ||
          driver['approvalStatus'] != 'approved') {
        throw StateError('An approved transporter account is required.');
      }

      final sellerId = order['sellerId'] as String? ?? '';
      final seller = sellerId.isEmpty
          ? null
          : (await transaction.get(users.doc(sellerId))).data();
      transaction.update(orderRef, _dispatchFields(
        transporterId: uid,
        transporterName: driver['displayName'] as String? ?? '',
        transporterCity: driver['city'] as String? ?? '',
        seller: seller,
        order: order,
      ));
    });
  }

  Map<String, dynamic> _dispatchFields({
    required String transporterId,
    required String transporterName,
    required String transporterCity,
    required Map<String, dynamic>? seller,
    required Map<String, dynamic> order,
  }) => {
    'pickupCity':
        order['pickupCity'] as String? ?? (seller?['city'] as String? ?? '').trim(),
    'pickupAddress':
        order['pickupAddress'] as String? ?? (seller?['address'] as String? ?? '').trim(),
    'transporterId': transporterId,
    'transporterName': transporterName,
    'transporterCity': transporterCity,
    'assignedAt': FieldValue.serverTimestamp(),
    'status': 'dispatched',
    'updatedAt': FieldValue.serverTimestamp(),
  };

  /// Place all seller orders and reserve stock in one transaction.
  Future<List<String>> createOrdersForCart({
    required AppUser buyer,
    required List<CartItem> items,
    required String fulfillment,
    required double deliveryChargePerOrder,
    String deliveryAddress = '',
    String deliveryCity = 'Islamabad',
    double? deliveryLatitude,
    double? deliveryLongitude,
  }) async {
    if (items.isEmpty) throw StateError('Your cart is empty.');
    if (FirebaseAuth.instance.currentUser?.uid != buyer.uid) {
      throw StateError('Sign in again before placing an order.');
    }

    final sellerItems = <String, List<CartItem>>{};
    final quantities = <String, int>{};
    for (final item in items) {
      if (item.quantity <= 0) throw StateError('Enter a valid item quantity.');
      sellerItems.putIfAbsent(item.product.sellerId, () => []).add(item);
      quantities.update(item.product.id, (quantity) => quantity + item.quantity,
          ifAbsent: () => item.quantity);
    }
    final products = {
      for (final id in quantities.keys) id: _db.collection('products').doc(id),
    };
    final orders = {
      for (final seller in sellerItems.keys)
        seller: _db.collection('orders').doc(_uuid.v4()),
    };
    final savedAddress = buyer.address.trim();
    final matchesProfile = savedAddress.isNotEmpty &&
        deliveryAddress.trim().toLowerCase() == savedAddress.toLowerCase() &&
        deliveryCity.trim().toLowerCase() == buyer.city.trim().toLowerCase();
    final point = fulfillment == 'delivery'
        ? deliveryPoint(deliveryLatitude, deliveryLongitude) ??
            (matchesProfile ? deliveryPoint(buyer.latitude, buyer.longitude) : null)
        : null;
    final fee = fulfillment == 'delivery' ? deliveryChargePerOrder : 0.0;

    await _db.runTransaction((tx) async {
      final current = <String, Product>{};
      for (final entry in products.entries) {
        final data = (await tx.get(entry.value)).data();
        if (data == null || data['isActive'] != true) {
          throw StateError('An item in your cart is no longer listed.');
        }
        current[entry.key] = Product.fromMap(entry.key, data);
      }

      for (final item in items) {
        final product = current[item.product.id]!;
        if (!product.isAvailable || product.sellerId != item.product.sellerId) {
          throw StateError('${item.product.name} is no longer available from this seller.');
        }
        if (item.quantity < product.minimumQuantity ||
            quantities[product.id]! > product.stock ||
            product.price != item.product.price) {
          throw StateError('${product.name} price, minimum quantity, or stock has changed. Remove it and add it again.');
        }
      }

      for (final entry in sellerItems.entries) {
        final order = orders[entry.key]!;
        final lines = entry.value;
        final subtotal = lines.fold<double>(0, (total, item) => total + item.subtotal);
        final sellerName = current[lines.first.product.id]!.sellerName;
        tx.set(order, {
          'buyerId': buyer.uid,
          'buyerName': buyer.displayName,
          'buyerPhone': buyer.phone,
          'buyerBusinessName': buyer.businessName,
          'sellerId': entry.key,
          'sellerName': sellerName.isEmpty ? 'Seller' : sellerName,
          'items': [
            for (final item in lines)
              {
                'productId': item.product.id,
                'name': current[item.product.id]!.name,
                'unitPrice': item.product.price,
                'quantity': item.quantity,
                'subtotal': item.subtotal,
                'unit': current[item.product.id]!.unit,
              },
          ],
          'subtotal': subtotal,
          'deliveryCharge': fee,
          'total': subtotal + fee,
          'fulfillment': fulfillment,
          'transporterId': '',
          'deliveryAddress': deliveryAddress.trim(),
          'deliveryCity': deliveryCity.trim().isEmpty ? 'Islamabad' : deliveryCity.trim(),
          'deliveryLatitude': point?.latitude ?? 0.0,
          'deliveryLongitude': point?.longitude ?? 0.0,
          'status': 'pending',
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      for (final entry in products.entries) {
        final product = current[entry.key]!;
        final remaining = product.stock - quantities[entry.key]!;
        tx.update(entry.value, {
          'stock': remaining,
          'stockCount': remaining,
          'lastOrderId': orders[product.sellerId]!.id,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    });
    return orders.values.map((order) => order.id).toList();
  }

  /// Watch orders relevant to a specific user based on their role.
  Stream<List<MarketOrder>> watchOrdersForUser(AppUser user) {
    Query<Map<String, dynamic>> query = _db.collection('orders');

    if (user.role == 'admin') {
      // Admin sees all orders
    } else if (user.role == 'transporter') {
      query = query.where('transporterId', isEqualTo: user.uid);
    } else if (user.role == 'company' || user.role == 'wholesaler') {
      // Sellers see orders where sellerId is their UID
      query = query.where('sellerId', isEqualTo: user.uid);
    } else {
      // Shopkeepers / buyers see orders where buyerId is their UID
      query = query.where('buyerId', isEqualTo: user.uid);
    }

    return query.snapshots().map((snapshot) {
      final orders = snapshot.docs
          .map((doc) => MarketOrder.fromMap(doc.id, doc.data()))
          .toList();
      orders.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return orders;
    });
  }

  Stream<MarketOrder?> watchOrder(String orderId) =>
      _db.collection('orders').doc(orderId).snapshots().map((snapshot) {
        final data = snapshot.data();
        return data == null ? null : MarketOrder.fromMap(snapshot.id, data);
      });

  /// Watch purchase orders specifically for wholesaler/company when buying from others.
  Stream<List<MarketOrder>> watchPurchaseOrders(String buyerId) {
    return _db
        .collection('orders')
        .where('buyerId', isEqualTo: buyerId)
        .snapshots()
        .map((snapshot) {
      final orders = snapshot.docs
          .map((doc) => MarketOrder.fromMap(doc.id, doc.data()))
          .toList();
      orders.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return orders;
    });
  }

  /// Delete/remove an order permanently from Firestore.
  Future<void> deleteOrder(String orderId) async {
    final docRef = _db.collection('orders').doc(orderId);
    await docRef.delete();
  }

  Future<String> getDeliveryPin(String orderId) {
    final ref = _db.collection('orders').doc(orderId)
        .collection('handover').doc('code');
    final pin = (Random.secure().nextInt(90000000) + 10000000).toString();
    return _db.runTransaction((tx) async {
      final existing = (await tx.get(ref)).data();
      if (existing != null) return existing['pin'] as String;
      tx.set(ref, {'pin': pin});
      return pin;
    });
  }

  Future<void> updateDeliveryStage(
    MarketOrder order,
    String stage, {
    String? attemptReason,
    String? pin,
  }) async {
    final ref = _db.collection('orders').doc(order.id);
    await _db.runTransaction((tx) async {
      final current = (await tx.get(ref)).data();
      if (current == null ||
          current['status'] != 'dispatched' ||
          (current['deliveryStage'] ?? '') != order.deliveryStage) {
        throw StateError('The delivery has changed. Check its current status.');
      }
      tx.update(ref, {
        'deliveryStage': stage,
        'deliveryMilestones.$stage': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        if (attemptReason != null) 'deliveryAttemptReason': attemptReason,
        if (stage == 'delivered') 'status': 'delivered',
      });
      if (stage == 'delivered') {
        tx.set(ref.collection('handover').doc('receipt'), {
          'pin': pin,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
    });
  }

  /// Update the status of an order using an atomic transaction.
  Future<void> updateOrderStatus(
    String orderId,
    String newStatus, {
    String? transporterId,
    String? expectedStatus,
  }) async {
    final docRef = _db.collection('orders').doc(orderId);

    await _db.runTransaction((transaction) async {
      // 1. READ PHASE (Strictly all reads before writes)
      final doc = await transaction.get(docRef);
      if (!doc.exists) {
        throw Exception('Order $orderId not found.');
      }

      final data = doc.data()!;
      final currentStatus = data['status'] as String? ?? 'pending';
      if (expectedStatus != null && currentStatus != expectedStatus) {
        throw StateError('The order changed. Open its current details and try again.');
      }

      final isRestorationStatus = (newStatus == 'cancelled' || newStatus == 'rejected') &&
          currentStatus != 'cancelled' &&
          currentStatus != 'rejected';

      final items = (data['items'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .toList();

      final productDataMap = <String, Map<String, dynamic>>{};

      if (isRestorationStatus) {
        for (final item in items) {
          final productId = item['productId'] as String?;
          if (productId != null && productId.isNotEmpty) {
            final productRef = _db.collection('products').doc(productId);
            final productDoc = await transaction.get(productRef);
            if (productDoc.exists) {
              productDataMap[productId] = productDoc.data()!;
            }
          }
        }
      }

      final sellerId = data['sellerId'] as String? ?? '';
      final seller = newStatus == 'confirmed' &&
              data['fulfillment'] == 'delivery' &&
              sellerId.isNotEmpty
          ? (await transaction.get(_db.collection('users').doc(sellerId))).data()
          : null;

      // 2. WRITE PHASE (Strictly after all reads)
      final updateData = <String, dynamic>{
        'status': newStatus,
        'updatedAt': FieldValue.serverTimestamp(),
        if (seller != null) ...{
          'pickupCity': (seller['city'] as String? ?? '').trim(),
          'pickupAddress': (seller['address'] as String? ?? '').trim(),
        },
      };

      if (transporterId != null && transporterId.isNotEmpty) {
        updateData['transporterId'] = transporterId;
      }

      transaction.update(docRef, updateData);

      if (isRestorationStatus) {
        for (final item in items) {
          final productId = item['productId'] as String?;
          final quantity = (item['quantity'] as num? ?? 0).toInt();

          if (productId != null && productId.isNotEmpty && quantity > 0) {
            if (productDataMap.containsKey(productId)) {
              final productRef = _db.collection('products').doc(productId);
              final pData = productDataMap[productId]!;
              final currentStock = (pData['stockCount'] as num? ?? pData['stock'] as num? ?? 0).toInt();
              final restoredStock = currentStock + quantity;

              transaction.update(productRef, {
                'stock': restoredStock,
                'stockCount': restoredStock,
                'updatedAt': FieldValue.serverTimestamp(),
              });

              final logRef = productRef.collection('inventory_logs').doc();
              transaction.set(logRef, {
                'productId': productId,
                'orderId': orderId,
                'previousStock': currentStock,
                'newStock': restoredStock,
                'change': quantity,
                'type': newStatus == 'cancelled' ? 'ORDER_CANCELLED' : 'ORDER_REJECTED',
                'createdAt': FieldValue.serverTimestamp(),
              });
            }
          }
        }
      }
    });
  }
}
