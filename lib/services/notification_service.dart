import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../models/app_user.dart';
import '../models/market_order.dart';
import 'order_service.dart';

// Top-level entry point for background FCM messages
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint('Handling background FCM message: ${message.messageId}');
}

class NotificationService {
  static final NotificationService instance = NotificationService._internal();
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  final FirebaseMessaging _fcm = FirebaseMessaging.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  bool _isInitialized = false;
  String? _tokenUid;
  StreamSubscription<String>? _tokenSubscription;
  (String, String)? _watchingAccount;
  final _orderSubscriptions = <StreamSubscription<List<MarketOrder>>>[];
  final Map<String, String> _knownOrderStatuses = {};

  GlobalKey<NavigatorState>? navigatorKey;

  static const String channelId = 'stocklink_orders';
  static const String channelName = 'StockLink Orders & Deliveries';
  static const String channelDesc =
      'Notifications for order status changes, delivery tracking, and account updates.';

  /// Initialize local notifications and Firebase Messaging
  Future<void> initialize({GlobalKey<NavigatorState>? navKey}) async {
    if (_isInitialized) return;
    navigatorKey = navKey;

    try {
      const androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');
      const iosSettings = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );

      const initSettings = InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      );

      await _localNotifications.initialize(
        initSettings,
        onDidReceiveNotificationResponse: _onNotificationTap,
      );

      const androidChannel = AndroidNotificationChannel(
        channelId,
        channelName,
        description: channelDesc,
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
        showBadge: true,
      );

      final androidPlugin =
          _localNotifications.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();

      if (androidPlugin != null) {
        await androidPlugin.createNotificationChannel(androidChannel);
        await androidPlugin.requestNotificationsPermission();
      }

      final settings = await _fcm.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        provisional: false,
        criticalAlert: false,
      );

      debugPrint(
          'User granted FCM permission: ${settings.authorizationStatus}');

      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        final notification = message.notification;
        final data = message.data;

        final title = notification?.title ?? data['title'] ?? 'StockLink Alert';
        final body =
            notification?.body ?? data['body'] ?? 'You have a new update.';

        showOnScreenAppBanner(title: title, body: body);
      });

      FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
        _handleNotificationOpen(message.data['route'] ?? '/notifications');
      });

      FirebaseMessaging.onBackgroundMessage(
          _firebaseMessagingBackgroundHandler);

      _isInitialized = true;
      debugPrint('NotificationService successfully initialized.');
    } catch (e) {
      debugPrint('Error initializing NotificationService: $e');
    }
  }

  /// Save FCM Token to user profile doc in Firestore
  Future<void> syncFcmToken(String uid) async {
    if (_tokenUid == uid) return;
    _tokenUid = uid;
    await _tokenSubscription?.cancel();
    final tokenRef = _db.collection('notification_tokens').doc(uid);
    try {
      final token = await _fcm.getToken();
      if (_tokenUid != uid) return;
      if (token != null && token.isNotEmpty) {
        await tokenRef.set({
          'fcmToken': token,
          'lastTokenSync': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
        debugPrint('Synced FCM token for user $uid');
      }

      _tokenSubscription = _fcm.onTokenRefresh.listen((newToken) async {
        if (_tokenUid != uid) return;
        try {
          await tokenRef.set({
            'fcmToken': newToken,
            'lastTokenSync': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        } catch (error) {
          debugPrint('Could not refresh notification token: $error');
        }
      });
    } catch (e) {
      if (_tokenUid == uid) _tokenUid = null;
      debugPrint('Could not sync FCM token: $e');
    }
  }

  /// Show Local Notification (Appears on screen as heads-up alert AND on lock screen)
  Future<void> showNotification({
    required String title,
    required String body,
    String? payload,
    int? id,
  }) async {
    final notificationId =
        id ?? DateTime.now().millisecondsSinceEpoch.remainder(100000);

    const androidDetails = AndroidNotificationDetails(
      channelId,
      channelName,
      channelDescription: channelDesc,
      importance: Importance.max,
      priority: Priority.high,
      visibility: NotificationVisibility.public,
      showWhen: true,
      playSound: true,
      enableVibration: true,
      styleInformation: BigTextStyleInformation(''),
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const notificationDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _localNotifications.show(
      notificationId,
      title,
      body,
      notificationDetails,
      payload: payload,
    );
  }

  OverlayEntry? _banner;
  Timer? _bannerTimer;

  void _dismissBanner() {
    _bannerTimer?.cancel();
    _banner?.remove();
    _banner?.dispose();
    _banner = null;
  }

  void showOnScreenAppBanner({
    required String title,
    required String body,
    String route = '/notifications',
  }) {
    if (WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      return;
    }
    final overlay = navigatorKey?.currentState?.overlay;
    if (overlay == null) return;
    _dismissBanner();
    final entry = OverlayEntry(
      builder: (context) => Positioned(
        top: 0,
        left: 0,
        right: 0,
        child: SafeArea(
          bottom: false,
          minimum: const EdgeInsets.all(8),
          child: Material(
            elevation: 8,
            borderRadius: BorderRadius.circular(16),
            color: Theme.of(context).colorScheme.inverseSurface,
            child: ListTile(
              textColor: Theme.of(context).colorScheme.onInverseSurface,
              iconColor: Theme.of(context).colorScheme.onInverseSurface,
              leading: const Icon(Icons.notifications_active_outlined),
              title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle:
                  Text(body, maxLines: 2, overflow: TextOverflow.ellipsis),
              onTap: () {
                _dismissBanner();
                _handleNotificationOpen(route);
              },
              trailing: IconButton(
                tooltip: 'Dismiss notification',
                onPressed: _dismissBanner,
                icon: const Icon(Icons.close),
              ),
            ),
          ),
        ),
      ),
    );
    overlay.insert(entry);
    _banner = entry;
    _bannerTimer = Timer(const Duration(seconds: 5), _dismissBanner);
  }

  /// Start live listener for Order status changes to trigger instant local/lock screen notifications
  void startOrderNotificationsListener(AppUser user) {
    final account = (user.uid, user.role);
    if (_watchingAccount == account) return;
    stopOrderNotificationsListener();
    _watchingAccount = account;

    final orderService = OrderService();
    void watch(Stream<List<MarketOrder>> stream) {
      var hasOrderBaseline = false;
      _orderSubscriptions.add(stream.listen(
        (orders) {
          if (_watchingAccount != account) return;
          for (final order in orders) {
            final previousStatus = _knownOrderStatuses[order.id];
            final currentStatus = order.deliveryStage.isEmpty
                ? order.status
                : order.deliveryStage;

            if (!hasOrderBaseline) {
              _knownOrderStatuses[order.id] = currentStatus;
              continue;
            }

            if (previousStatus != currentStatus) {
              _knownOrderStatuses[order.id] = currentStatus;

              final shortId = order.id.length > 8
                  ? order.id.substring(0, 8).toUpperCase()
                  : order.id.toUpperCase();
              String title = 'Order Update #$shortId';
              String body = order.trackingLabel;

              switch (currentStatus.toLowerCase()) {
                case 'confirmed':
                  title = 'Order Confirmed! #$shortId';
                  body =
                      'Your wholesale order has been confirmed by the supplier.';
                  break;
                case 'dispatched':
                  title = 'Order Dispatched! #$shortId';
                  body = 'A transporter has been assigned. Pickup is next.';
                  break;
                case 'delivered':
                  title = 'Order Delivered! #$shortId';
                  body = 'Order #$shortId has been successfully delivered.';
                  break;
                case 'cancelled':
                  title = 'Order Cancelled #$shortId';
                  body = 'Order #$shortId was cancelled.';
                  break;
              }

              if (WidgetsBinding.instance.lifecycleState ==
                  AppLifecycleState.resumed) {
                showOnScreenAppBanner(title: title, body: body);
              } else {
                unawaited(showNotification(
                    title: title, body: body, payload: '/notifications'));
              }
            }
          }
          hasOrderBaseline = true;
        },
        onError: (e) => debugPrint('Error watching order notifications: $e'),
      ));
    }

    watch(orderService.watchOrdersForUser(user));
    if (user.role == 'company' || user.role == 'wholesaler') {
      watch(orderService.watchPurchaseOrders(user.uid));
    }
  }

  void stopOrderNotificationsListener() {
    _dismissBanner();
    _watchingAccount = null;
    for (final subscription in _orderSubscriptions) {
      unawaited(subscription.cancel());
    }
    _orderSubscriptions.clear();
    _knownOrderStatuses.clear();
  }

  Future<void> clearAccount() async {
    stopOrderNotificationsListener();
    _tokenUid = null;
    await _tokenSubscription?.cancel();
    _tokenSubscription = null;
    try {
      await _fcm.deleteToken().timeout(const Duration(seconds: 3));
    } catch (error) {
      debugPrint('Could not retire notification token: $error');
    }
  }

  void _onNotificationTap(NotificationResponse response) {
    final payload = response.payload;
    if (payload != null && payload.isNotEmpty) {
      _handleNotificationOpen(payload);
    }
  }

  void _handleNotificationOpen(String route) {
    if (navigatorKey?.currentState != null) {
      navigatorKey!.currentState!.pushNamed(route);
    }
  }
}
