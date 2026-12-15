import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

import '../models/app_user.dart';
import '../models/market_order.dart';
import '../models/product.dart';

class LocalDbService {
  static final LocalDbService _instance = LocalDbService._internal();
  factory LocalDbService() => _instance;
  LocalDbService._internal();

  Database? _db;

  Future<Database?> get database async {
    try {
      if (_db != null) return _db!;
      _db = await _initDb();
      return _db!;
    } catch (e) {
      debugPrint('SQLite initialization notice (non-fatal): $e');
      return null;
    }
  }

  Future<Database> _initDb() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'stocklink_local.db');

    return await openDatabase(
      path,
      version: 3,
      onCreate: (db, version) async {
        await _createTables(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('''
            CREATE TABLE IF NOT EXISTS users (
              uid TEXT PRIMARY KEY,
              email TEXT,
              displayName TEXT,
              role TEXT,
              approvalStatus TEXT,
              businessName TEXT,
              phone TEXT,
              createdAt TEXT
            )
          ''');
        }
        if (oldVersion < 3) {
          await db.execute(
              "ALTER TABLE users ADD COLUMN profilePhotoUrl TEXT DEFAULT ''");
        }
      },
    );
  }

  Future<void> _createTables(Database db) async {
    // Cache Users SQL Table
    await db.execute('''
      CREATE TABLE IF NOT EXISTS users (
        uid TEXT PRIMARY KEY,
        email TEXT,
        displayName TEXT,
        role TEXT,
        approvalStatus TEXT,
        businessName TEXT,
        phone TEXT,
        profilePhotoUrl TEXT,
        createdAt TEXT
      )
    ''');

    // Cache Products SQL Table
    await db.execute('''
      CREATE TABLE IF NOT EXISTS products (
        id TEXT PRIMARY KEY,
        name TEXT,
        category TEXT,
        description TEXT,
        imageUrl TEXT,
        sellerId TEXT,
        sellerName TEXT,
        sellerRole TEXT,
        price REAL,
        stock INTEGER,
        minimumQuantity INTEGER,
        unit TEXT
      )
    ''');

    // Cache Orders SQL Table
    await db.execute('''
      CREATE TABLE IF NOT EXISTS orders (
        id TEXT PRIMARY KEY,
        buyerId TEXT,
        sellerId TEXT,
        status TEXT,
        total REAL,
        subtotal REAL,
        deliveryCharge REAL,
        fulfillment TEXT,
        deliveryAddress TEXT,
        buyerName TEXT,
        buyerPhone TEXT,
        buyerBusinessName TEXT,
        sellerName TEXT,
        createdAt TEXT
      )
    ''');
  }

  // Save or Update Cached User in SQL
  Future<void> cacheUser(AppUser user) async {
    try {
      final db = await database;
      if (db == null) return;
      await db.insert(
        'users',
        {
          'uid': user.uid,
          'email': user.email,
          'displayName': user.displayName,
          'role': user.role,
          'approvalStatus': user.approvalStatus,
          'businessName': user.businessName,
          'phone': user.phone,
          'profilePhotoUrl': user.profilePhotoUrl,
          'createdAt': DateTime.now().toIso8601String(),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } catch (e) {
      debugPrint('SQL Cache User Error: $e');
    }
  }

  // Get All Cached Users from SQL
  Future<List<AppUser>> getCachedUsers() async {
    try {
      final db = await database;
      if (db == null) return [];
      final maps = await db.query('users');
      return maps
          .map((map) => AppUser(
                uid: map['uid'] as String? ?? '',
                email: map['email'] as String? ?? '',
                displayName: map['displayName'] as String? ?? '',
                role: map['role'] as String? ?? 'shopkeeper',
                approvalStatus: map['approvalStatus'] as String? ?? 'pending',
                businessName: map['businessName'] as String? ?? '',
                phone: map['phone'] as String? ?? '',
                profilePhotoUrl: map['profilePhotoUrl'] as String? ?? '',
              ))
          .toList();
    } catch (e) {
      debugPrint('SQL Get Cached Users Error: $e');
      return [];
    }
  }

  // Remove Cached User from SQL
  Future<void> removeCachedUser(String uid) async {
    try {
      final db = await database;
      if (db == null) return;
      await db.delete('users', where: 'uid = ?', whereArgs: [uid]);
    } catch (e) {
      debugPrint('SQL Delete Cached User Error: $e');
    }
  }

  // Save or Update Cached Product in SQL
  Future<void> cacheProduct(Product product) async {
    try {
      final db = await database;
      if (db == null) return;
      await db.insert(
        'products',
        {
          'id': product.id,
          'name': product.name,
          'category': product.category,
          'description': product.description,
          'imageUrl': product.imageUrl,
          'sellerId': product.sellerId,
          'sellerName': product.sellerName,
          'sellerRole': product.sellerRole,
          'price': product.price,
          'stock': product.stock,
          'minimumQuantity': product.minimumQuantity,
          'unit': product.unit,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } catch (e) {
      debugPrint('SQL Cache Product Error: $e');
    }
  }

  // Get All Cached Products from SQL
  Future<List<Product>> getCachedProducts() async {
    try {
      final db = await database;
      if (db == null) return [];
      final maps = await db.query('products');
      return maps
          .map((map) => Product(
                id: map['id'] as String? ?? '',
                name: map['name'] as String? ?? '',
                category: map['category'] as String? ?? '',
                description: map['description'] as String? ?? '',
                imageUrl: map['imageUrl'] as String? ?? '',
                sellerId: map['sellerId'] as String? ?? '',
                sellerName: map['sellerName'] as String? ?? '',
                sellerRole: map['sellerRole'] as String? ?? '',
                price: (map['price'] as num? ?? 0).toDouble(),
                stock: (map['stock'] as num? ?? 0).toInt(),
                minimumQuantity: (map['minimumQuantity'] as num? ?? 1).toInt(),
                unit: map['unit'] as String? ?? 'piece',
              ))
          .toList();
    } catch (e) {
      debugPrint('SQL Get Cached Products Error: $e');
      return [];
    }
  }

  // Save or Update Cached Order in SQL
  Future<void> cacheOrder(MarketOrder order) async {
    try {
      final db = await database;
      if (db == null) return;
      await db.insert(
        'orders',
        {
          'id': order.id,
          'buyerId': order.buyerId,
          'sellerId': order.sellerId,
          'status': order.status,
          'total': order.total,
          'subtotal': order.subtotal,
          'deliveryCharge': order.deliveryCharge,
          'fulfillment': order.fulfillment,
          'deliveryAddress': order.deliveryAddress,
          'buyerName': order.buyerName,
          'buyerPhone': order.buyerPhone,
          'buyerBusinessName': order.buyerBusinessName,
          'sellerName': order.sellerName,
          'createdAt': order.createdAt.toIso8601String(),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } catch (e) {
      debugPrint('SQL Cache Order Error: $e');
    }
  }

  // Remove Cached Order from SQL
  Future<void> removeCachedOrder(String orderId) async {
    try {
      final db = await database;
      if (db == null) return;
      await db.delete('orders', where: 'id = ?', whereArgs: [orderId]);
    } catch (e) {
      debugPrint('SQL Delete Cached Order Error: $e');
    }
  }
}
