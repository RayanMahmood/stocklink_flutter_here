// ignore_for_file: deprecated_member_use

import 'package:material_ui/material_ui.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'firebase_options.dart';

import 'theme/app_theme.dart';
import 'models/models.dart';
import 'providers/cart_provider.dart';
import 'providers/session_provider.dart';

// Screens
import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/auth/forgot_password_screen.dart';
import 'screens/shared/approval_pending_screen.dart';

import 'screens/dashboards/shopkeeper_dashboard.dart';
import 'screens/dashboards/wholesaler_dashboard.dart';
import 'screens/dashboards/company_dashboard.dart';
import 'screens/dashboards/transporter_dashboard.dart';
import 'screens/dashboards/admin_dashboard.dart';

import 'screens/shared/catalog_screen.dart';
import 'screens/shared/product_detail_screen.dart';
import 'screens/shared/price_comparison_screen.dart';
import 'screens/shared/cart_screen.dart';
import 'screens/shared/order_map_screen.dart';
import 'screens/shared/notifications_screen.dart';
import 'screens/transporter/delivery_requests_screen.dart';
import 'screens/shared/orders_screen.dart';
import 'screens/shared/profile_screen.dart';
import 'screens/shared/splash_screen.dart';
import 'screens/company/inventory_screen.dart';
import 'screens/company/publish_product_screen.dart';
import 'core/app_constants.dart';
import 'services/auth_service.dart';
import 'services/cloudinary_service.dart';
import 'services/notification_service.dart';
import 'services/session_storage_service.dart';
import 'package:firebase_auth/firebase_auth.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    debugPrint('Firebase initialization notice: $e');
  }

  // Initialize Cloudinary Service with project configuration
  CloudinaryService.instance.configure(
    cloudName: AppConstants.cloudinaryCloudName,
    uploadPreset: AppConstants.cloudinaryUploadPreset,
    defaultFolder: AppConstants.cloudinaryFolder,
  );
  debugPrint(
      'Cloudinary linked to project (Primary storage: ${AppConstants.useCloudinaryAsPrimary})');

  runApp(const StockLinkApp());
}

class StockLinkApp extends StatefulWidget {
  const StockLinkApp({super.key});

  @override
  State<StockLinkApp> createState() => _StockLinkAppState();
}

class _StockLinkAppState extends State<StockLinkApp> {
  final _navigatorKey = GlobalKey<NavigatorState>();
  UserRole _activeRole = UserRole.shopkeeper;
  bool _signingOut = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      NotificationService.instance.initialize(navKey: _navigatorKey);
    });
  }

  String get _dashboardRoute => '/${_activeRole.name}-dashboard';

  void _navigateTo(String name, {Product? product, bool replace = false}) {
    final navigator = _navigatorKey.currentState;
    if (navigator == null) return;

    final route = _createRoute(RouteSettings(name: name, arguments: product));
    if (name == '/login' ||
        name == '/approval-pending' ||
        name.endsWith('-dashboard')) {
      navigator.pushAndRemoveUntil<void>(route, (_) => false);
    } else if (replace) {
      navigator.pushReplacement<void, void>(route);
    } else {
      navigator.push<void>(route);
    }
  }

  MaterialPageRoute<void> _createRoute(RouteSettings settings) =>
      MaterialPageRoute<void>(
        settings: settings,
        builder: (context) => _renderScreen(context, settings),
      );

  Future<void> _handleSplashFinish(BuildContext context) async {
    final session = context.read<SessionProvider>();
    final sessionStorage = SessionStorageService();

    final isSessionValid = await sessionStorage.isSessionValid();
    final firebaseUser = FirebaseAuth.instance.currentUser;

    if (!mounted) return;

    if (firebaseUser != null && isSessionValid) {
      final profile =
          session.profile ?? await AuthService().loadProfile(firebaseUser.uid);
      if (!mounted) return;

      if (profile != null) {
        if (profile.role.toLowerCase() != 'admin' &&
            profile.approvalStatus.toLowerCase() == 'pending') {
          _navigateTo('/approval-pending');
          return;
        }

        if (profile.role.toLowerCase() != 'admin' &&
            (profile.approvalStatus.toLowerCase() == 'rejected' ||
                profile.approvalStatus.toLowerCase() == 'banned')) {
          _navigateTo('/login');
          return;
        }

        final role = switch (profile.role.toLowerCase()) {
          'wholesaler' => UserRole.wholesaler,
          'company' => UserRole.company,
          'transporter' => UserRole.transporter,
          'admin' => UserRole.admin,
          _ => UserRole.shopkeeper,
        };

        NotificationService.instance.syncFcmToken(profile.uid);
        NotificationService.instance.startOrderNotificationsListener(profile);

        _onLoginSuccess(role);
        return;
      }
    }

    _navigateTo('/login');
  }

  Future<void> _handleLogout(BuildContext context) async {
    if (_signingOut) return;
    _signingOut = true;
    final session = context.read<SessionProvider>();
    final cart = context.read<CartProvider>();
    final messenger = ScaffoldMessenger.of(context);
    try {
      NotificationService.instance.stopOrderNotificationsListener();
      await session.signOut();
      if (!mounted) return;
      cart.clear();
      await SessionStorageService().clearSession(keepEmail: true);
    } catch (_) {
      if (messenger.mounted) {
        messenger.showSnackBar(
          const SnackBar(content: Text('Could not finish signing out.')),
        );
      }
    } finally {
      _signingOut = false;
      if (mounted && FirebaseAuth.instance.currentUser == null) {
        _activeRole = UserRole.shopkeeper;
        _navigateTo('/login');
      }
    }
  }

  void _onLoginSuccess(UserRole role) {
    _activeRole = role;
    _navigateTo(_dashboardRoute);
  }

  Widget _renderScreen(BuildContext context, RouteSettings settings) {
    void goBack() => Navigator.of(context).maybePop();

    switch (settings.name) {
      case '/splash':
        return SplashScreen(
          onFinish: () => _handleSplashFinish(context),
        );

      case '/login':
        return LoginScreen(
          onLoginSuccess: _onLoginSuccess,
          onNavigateToRegister: () => _navigateTo('/register'),
          onNavigateToForgotPassword: () => _navigateTo('/forgot-password'),
          onPendingApproval: () => _navigateTo('/approval-pending'),
        );

      case '/register':
        return RegisterScreen(
          onRegisterSubmitted: () => _navigateTo('/approval-pending'),
          onNavigateToLogin: goBack,
        );

      case '/forgot-password':
        return ForgotPasswordScreen(
          onBackToLogin: goBack,
        );

      case '/approval-pending':
        return ApprovalPendingScreen(
          onBackToLogin: () => _handleLogout(context),
        );

      case '/shopkeeper-dashboard':
        return ShopkeeperDashboard(
          onNavigate: (route) => _navigateTo(route),
          onSelectProduct: (product) =>
              _navigateTo('/product-detail', product: product),
          onLogout: () => _handleLogout(context),
        );

      case '/wholesaler-dashboard':
        return WholesalerDashboard(
          onNavigate: (route) => _navigateTo(route),
          onSelectProduct: (product) =>
              _navigateTo('/product-detail', product: product),
          onLogout: () => _handleLogout(context),
        );

      case '/company-dashboard':
        return CompanyDashboard(
          onNavigate: (route) => _navigateTo(route),
          onSelectProduct: (product) =>
              _navigateTo('/product-detail', product: product),
          onLogout: () => _handleLogout(context),
        );

      case '/transporter-dashboard':
        return TransporterDashboard(
          onNavigate: (route) => _navigateTo(route),
          onLogout: () => _handleLogout(context),
        );

      case '/admin-dashboard':
        return AdminDashboard(onLogout: () => _handleLogout(context));

      case '/order-history':
        return _activeRole == UserRole.transporter
            ? const DeliveryRequestsScreen()
            : OrdersScreen(
                onBack: goBack,
                initialTab: 2,
                onHome: () => _navigateTo(_dashboardRoute));

      case '/profile':
      case '/edit-profile':
        return ProfileScreen(onBack: goBack);

      case '/notifications':
        return NotificationsScreen(
          onHomeTap: () => _navigateTo(_dashboardRoute),
          onProfileTap: () => _navigateTo('/profile'),
        );

      case '/catalog':
        return CatalogScreen(
          viewerRole: _activeRole,
          onSelectProduct: (product) =>
              _navigateTo('/product-detail', product: product),
          onAddToCart: (product) {},
          onBack: goBack,
        );

      case '/product-detail':
        return ProductDetailScreen(
          product: settings.arguments as Product?,
          onAddToCart: (product, qty) => _navigateTo('/cart'),
          onBack: goBack,
        );

      case '/compare':
        return PriceComparisonScreen(
          onBack: goBack,
          onSelectSupplier: (supplier) => _navigateTo('/cart'),
        );

      case '/cart':
        return CartScreen(
          onBack: goBack,
          onPlaceOrderSuccess: (isDelivery) =>
              _navigateTo(isDelivery ? '/map' : '/orders', replace: true),
        );

      case '/orders':
        return _activeRole == UserRole.transporter
            ? const DeliveryRequestsScreen()
            : OrdersScreen(
                onBack: goBack, onHome: () => _navigateTo(_dashboardRoute));

      case '/map':
        return OrderMapScreen(
          viewerRole: _activeRole,
          onBack: goBack,
        );

      case '/inventory':
        return InventoryScreen(
          onSelectProduct: (product) =>
              _navigateTo('/product-detail', product: product),
          onNavigateToPublish: () => _navigateTo(
              _activeRole == UserRole.wholesaler
                  ? '/publish-product-wholesaler'
                  : '/publish-product-company'),
          onBack: goBack,
        );

      case '/inventory-add':
        return InventoryScreen(
          autoOpenAddDialog: true,
          onSelectProduct: (product) =>
              _navigateTo('/product-detail', product: product),
          onNavigateToPublish: () => _navigateTo(
              _activeRole == UserRole.wholesaler
                  ? '/publish-product-wholesaler'
                  : '/publish-product-company'),
          onBack: goBack,
        );

      case '/publish-product-company':
      case '/publish-product-wholesaler':
        return PublishProductScreen(onBack: goBack);

      default:
        return Scaffold(
          appBar: AppBar(title: const Text('Page unavailable')),
          body: const Center(child: Text('Use Back to return to StockLink.')),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => SessionProvider()),
        ChangeNotifierProvider(create: (_) => CartProvider()),
      ],
      child: MaterialApp(
        title: 'StockLink B2B',
        debugShowCheckedModeBanner: false,


        theme: AppTheme.themeData,
        navigatorKey: _navigatorKey,
        onGenerateRoute: _createRoute,
        home: Builder(
          builder: (context) =>
              _renderScreen(context, const RouteSettings(name: '/splash')),
        ),
      ),
    );
  }
}
