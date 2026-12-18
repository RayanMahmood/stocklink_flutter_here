import 'package:stocklink/screens/shared/product_detail_screen.dart';
import 'package:stocklink/widgets/marketplace_search.dart';
import 'package:stocklink/widgets/status_badge.dart';
import 'package:stocklink/widgets/stocklink_icon_tile.dart';
import 'package:stocklink/widgets/stocklink_navigation.dart';
import 'package:stocklink/widgets/profile_photo_button.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stocklink/screens/auth/login_screen.dart';
import 'package:stocklink/screens/auth/register_screen.dart';
import 'package:stocklink/theme/app_theme.dart';
import 'package:stocklink/screens/dashboards/admin_dashboard.dart';
import 'package:stocklink/screens/transporter/delivery_requests_screen.dart';
import 'package:provider/provider.dart';
import 'package:stocklink/models/models.dart';
import 'package:stocklink/providers/session_provider.dart';
import 'package:stocklink/screens/auth/role_selection_screen.dart';
import 'package:stocklink/screens/shared/approval_pending_screen.dart';
import 'package:stocklink/widgets/dashboard_shell.dart';
import 'package:stocklink/widgets/empty_state.dart';
import 'package:stocklink/widgets/product_grid_card.dart';
import 'package:stocklink/widgets/responsive_layout.dart';

class _LayoutSession extends ChangeNotifier implements SessionProvider {
  @override
  AppUser? profile;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('all roles can open the profile photo control', (tester) async {
    for (final role in [
      'admin',
      'shopkeeper',
      'wholesaler',
      'company',
      'transporter'
    ]) {
      final session = _LayoutSession()
        ..profile = AppUser(
          uid: role,
          role: role,
          approvalStatus: 'approved',
          displayName: 'Test',
          email: 'test@example.org',
        );
      await tester.pumpWidget(ChangeNotifierProvider<SessionProvider>.value(
        value: session,
        child: const MaterialApp(home: Scaffold(body: ProfilePhotoButton())),
      ));
      expect(find.text('T'), findsOneWidget);
      expect(find.byTooltip('View profile or change photo').hitTestable(),
          findsOneWidget);
      if (role == 'admin') {
        await tester.tap(find.byType(ProfilePhotoButton));
        await tester.pumpAndSettle();
        expect(find.text('Upload profile photo'), findsOneWidget);
        await tester.pageBack();
        await tester.pumpAndSettle();
      }
    }
  });

  testWidgets('admin tabs share width and Audit Logs stays reachable',
      (tester) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    for (final width in [320.0, 390.0, 448.0, 280.0]) {
      await tester.binding.setSurfaceSize(Size(width, 640));
      await tester.pumpWidget(MaterialApp(
        home: DefaultTabController(
          length: 5,
          child: Scaffold(body: Builder(builder: (context) {
            return AdminNavigation(
                controller: DefaultTabController.of(context));
          })),
        ),
      ));
      final tabs = find.byType(Tab);
      expect(tabs, findsNWidgets(5));
      final step =
          tester.getCenter(tabs.at(1)).dx - tester.getCenter(tabs.first).dx;
      for (var i = 2; i < 5; i++) {
        expect(
            tester.getCenter(tabs.at(i)).dx -
                tester.getCenter(tabs.at(i - 1)).dx,
            closeTo(step, .1));
      }
      if (width >= 320) {
        expect(tester.getRect(tabs.last).right, lessThanOrEqualTo(width));
      }
      await tester.ensureVisible(tabs.last);
      await tester.tap(find.text('Audit Logs'));
      await tester.pumpAndSettle();
      expect(
          tester
              .widget<AdminNavigation>(find.byType(AdminNavigation))
              .controller
              .index,
          4);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('admin metrics and filters share a single row', (tester) async {
    for (final width in [320.0, 360.0, 390.0, 448.0]) {
      await tester.binding.setSurfaceSize(Size(width, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 26),
            child: EqualWidthStrip(
              children: [
                for (final name in ['Role', 'City', 'Status'])
                  DropdownButton<String>(
                    isExpanded: true,
                    value: name,
                    items: [DropdownMenuItem(value: name, child: Text(name))],
                    onChanged: (_) {},
                  ),
              ],
            ),
          ),
        ),
      ));
      final fields = find.byType(DropdownButton<String>);
      final first = tester.getRect(fields.first);
      final last = tester.getRect(fields.last);
      expect(last.top, first.top);
      expect(last.width, closeTo(first.width, 0.01));
      expect(last.right, closeTo(width - 26, 0.01));
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('audit buttons form two rows and scroll on short phones',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 320));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.themeData,
      home: AccountAuditDialog(
        title: const Text('Account audit'),
        content: const SizedBox(height: 400),
        actions: [
          for (final label in ['Reject / Block', 'Edit', 'Delete'])
            ElevatedButton.icon(
              onPressed: () {},
              icon: const Icon(Icons.edit, size: 15),
              label: Text(label),
            ),
        ],
      ),
    ));
    await tester.ensureVisible(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Delete').hitTestable(), findsOneWidget);
    final buttons = find.byWidgetPredicate((w) => w is ElevatedButton);
    expect(tester.getTopLeft(buttons.at(1)).dy,
        tester.getTopLeft(buttons.last).dy);
    expect(tester.getTopLeft(buttons.first).dy,
        tester.getTopLeft(find.byType(OutlinedButton)).dy);
    expect(tester.takeException(), isNull);
  });

  Future<void> show(
    WidgetTester tester,
    Widget widget, {
    required Size size,
    required double scale,
  }) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ChangeNotifierProvider<SessionProvider>(
        create: (_) => _LayoutSession(),
        child: MaterialApp(
          theme: AppTheme.themeData,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(scale),
            ),
            child: child!,
          ),
          home: widget,
        ),
      ),
    );

    await tester.pumpAndSettle();
  }

  testWidgets('the same phone width keeps its layout across pixel densities',
      (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    Rect? reference;
    for (final ratio in [2.0, 3.0, 4.0]) {
      tester.view.devicePixelRatio = ratio;
      tester.view.physicalSize = Size(360 * ratio, 800 * ratio);
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Builder(builder: (context) {
            return Padding(
              padding: EdgeInsets.all(phoneGutter(context)),
              child: const ResponsiveTiles(
                minimumTileWidth: 144,
                children: [Text('Role'), Text('City'), Text('Status')],
              ),
            );
          }),
        ),
      ));
      await tester.pumpAndSettle();
      final status = tester.getRect(find.text('Status'));
      reference ??= status;
      expect(status, reference);
      expect(status.left, tester.getTopLeft(find.text('Role')).dx);
      expect(status.right,
          closeTo(tester.getTopRight(find.text('City')).dx, 0.01));
    }
  });

  testWidgets('account badges follow available card width and text size',
      (tester) async {
    for (final width in [320.0, 360.0, 448.0, 780.0]) {
      for (final scale in [1.0, 2.0]) {
        await show(
            tester,
            const Scaffold(
              body: Padding(
                padding: EdgeInsets.all(32),
                child: ResponsivePair(
                  minimumWidth: 320,
                  leading: Text('Business name and contact'),
                  trailing: Text('Approved'),
                ),
              ),
            ),
            size: Size(width, 800),
            scale: scale);
        final name = tester.getRect(find.text('Business name and contact'));
        final status = tester.getRect(find.text('Approved'));
        if (width - 64 < 320 * scale) {
          expect(status.top, greaterThan(name.bottom));
        } else {
          expect(status.left, greaterThan(name.right));
        }
        expect(tester.takeException(), isNull);
      }
    }
  });

  testWidgets('Accept delivery stays on the right when the fee wraps',
      (tester) async {
    for (final width in [320.0, 390.0, 448.0]) {
      for (final scale in [1.0, 2.0]) {
        var accepted = false;
        await show(
            tester,
            Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(32),
                child: DeliveryFeeRow(
                  fee: 'Rs 2,500',
                  available: true,
                  onAccept: () => accepted = true,
                ),
              ),
            ),
            size: Size(width, 700),
            scale: scale);
        final button = find.byType(FilledButton);
        expect(tester.getTopRight(button).dx, closeTo(width - 32, 0.1));
        await tester.tap(button);
        expect(accepted, isTrue);
        expect(tester.takeException(), isNull);
      }
    }
  });

  testWidgets('card actions fill each row with a gap between controls',
      (tester) async {
    for (final scale in [1.0, 2.0]) {
      await show(
          tester,
          Scaffold(
            body: CardActions(
              children: [
                OutlinedButton.icon(
                    onPressed: () {},
                    icon: const Icon(Icons.description),
                    label: const Text('Audit & Documents')),
                OutlinedButton(onPressed: () {}, child: const Text('Edit')),
                FilledButton(
                    onPressed: () {}, child: const Text('Reject / Block')),
              ],
            ),
          ),
          size: const Size(360, 800),
          scale: scale);
      final first = tester
          .getRect(find.byWidgetPredicate((w) => w is OutlinedButton).first);
      final second = tester
          .getRect(find.byWidgetPredicate((w) => w is OutlinedButton).last);
      final last = tester.getRect(find.byType(FilledButton));
      expect(first.width, second.width);
      expect(first.height, scale == 1 ? second.height : greaterThan(0));
      expect(scale == 1 ? second.left - first.right : second.top - first.bottom,
          8);
      expect(last.top - second.bottom, 8);
      expect(last.width, 360);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('login actions remain reachable with large text and a keyboard',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    addTearDown(tester.view.resetViewInsets);
    for (final size in [const Size(320, 568), const Size(640, 320)]) {
      await show(tester, const LoginScreen(), size: size, scale: 2);
      expect(tester.takeException(), isNull);
      tester.view.viewInsets = FakeViewPadding(
        bottom: tester.view.devicePixelRatio * 148,
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Register'));
      await tester.pumpAndSettle();
      expect(find.text('Register').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
      tester.view.resetViewInsets();
    }
  });

  testWidgets('catalogue keeps two columns on common phone widths',
      (tester) async {
    for (final width in [320.0, 360.0, 390.0, 448.0]) {
      await show(tester, Scaffold(body: Builder(builder: (context) {
        return GridView(
          padding: const EdgeInsets.all(16),
          gridDelegate: ProductGridLayout(
            textScaler: MediaQuery.textScalerOf(context),
            spacing: 14,
            baseHeight: 292,
          ),
          children: const [Text('First'), Text('Second')],
        );
      })), size: Size(width, 640), scale: 1);
      expect(tester.getTopLeft(find.text('Second')).dy,
          tester.getTopLeft(find.text('First')).dy,
          reason: 'Width $width');
    }
  });

  testWidgets('product cards fit narrow phone grids with long content',
      (tester) async {
    const product = Product(
      id: 'fixture',
      title: 'Industrial fasteners with a long product name',
      supplierName: 'Supplier with a long business name',
      category: 'Building materials and hardware',
      price: 987654321,
      stockCount: 1000000,
      description: '',
    );

    for (final scale in [1.0, 2.0]) {
      await show(tester, Scaffold(body: Builder(builder: (context) {
        return GridView.builder(
          padding: const EdgeInsets.all(16),
          gridDelegate: ProductGridLayout(
            textScaler: MediaQuery.textScalerOf(context),
            spacing: 14,
            baseHeight: 292,
          ),
          itemCount: 2,
          itemBuilder: (context, index) =>
              const ProductGridCard(product: product),
        );
      })), size: const Size(320, 568), scale: scale);
      expect(tester.takeException(), isNull);
      expect(find.text('+ Add'), findsWidgets);
    }
  });

  testWidgets('empty results can scroll above the keyboard', (tester) async {
    await show(
      tester,
      const Scaffold(
        body: EmptyState(
          icon: Icons.inbox_outlined,
          title: 'No matching orders',
          message: 'Try a different city or date.',
          action: Text('Reset filters'),
        ),
      ),
      size: const Size(320, 180),
      scale: 2,
    );
    await tester.ensureVisible(find.text('Reset filters'));
    await tester.pumpAndSettle();
    expect(find.text('Reset filters').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('dashboard content remains scrollable on a short phone',
      (tester) async {
    await show(
      tester,
      DashboardShell(
        role: UserRole.transporter,
        userName: 'Long transporter business name',
        title: 'Transporter Dashboard',
        subtitle: 'Assigned deliveries and completed orders',
        stats: const [
          StatCard(label: 'Dispatch assignments', value: '12 active'),
          StatCard(label: 'Completed deliveries', value: '120 delivered'),
        ],
        body: ListView(
          children: const [Text('Delivery action')],
        ),
      ),
      size: const Size(568, 320),
      scale: 2,
    );
    expect(tester.takeException(), isNull);
    final scrollable = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
      find.text('Delivery action'),
      100,
      scrollable: scrollable,
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Delivery action').hitTestable(), findsOneWidget);
  });

  testWidgets('account screens fit large text on a small phone',
      (tester) async {
    for (final screen in [
      const RegisterScreen(),
      const RoleSelectionScreen(),
      const ApprovalPendingScreen(),
    ]) {
      await show(tester, screen, size: const Size(320, 568), scale: 2);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('three trading metrics share a row at phone widths',
      (tester) async {
    for (final width in [320.0, 360.0, 412.0, 448.0]) {
      await show(
          tester,
          DashboardShell(
            role: UserRole.wholesaler,
            userName: 'Supplier',
            title: 'Supplier',
            subtitle: 'Sales, purchases and inventory',
            stats: const [
              StatCard(label: 'Listings', value: '100'),
              StatCard(label: 'Sales', value: '12'),
              StatCard(label: 'Purchases', value: '57'),
            ],
            body: ListView(children: const [Text('Overview')]),
          ),
          size: Size(width, 760),
          scale: 1);
      final y = tester.getTopLeft(find.text('Listings')).dy;
      expect(tester.getTopLeft(find.text('Sales')).dy, y);
      expect(tester.getTopLeft(find.text('Purchases')).dy, y);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('driver destinations remain usable with labels hidden',
      (tester) async {
    var selected = -1;
    await show(
        tester,
        Scaffold(
          bottomNavigationBar: StockLinkNavigation(
            index: 2,
            driver: true,
            onSelected: (i) => selected = i,
          ),
        ),
        size: const Size(568, 320),
        scale: 2);
    expect(find.byIcon(Icons.grid_view_outlined), findsNothing);
    await tester.tap(find.byIcon(Icons.map_outlined));
    await tester.pumpAndSettle();
    expect(selected, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('clearing the search resets the visible text and filter',
      (tester) async {
    var query = '';
    await show(
        tester,
        Scaffold(
            body: MarketplaceSearch(
          hint: 'Search products',
          onChanged: (value) => query = value,
        )),
        size: const Size(320, 568),
        scale: 1.5);
    await tester.enterText(find.byType(TextField), ' steel ');
    await tester.pump();
    expect(query, 'steel');
    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    expect(query, isEmpty);
    expect(find.byTooltip('Clear search'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('long screen titles and delivery statuses fit at large text',
      (tester) async {
    await show(
        tester,
        Scaffold(
          appBar: AppBar(
            leading: const BackButton(),
            title: const StockLinkScreenTitle('Demerits and reports',
                icon: Icons.shield_outlined),
          ),
          body: const Padding(
            padding: EdgeInsets.all(16),
            child: StatusBadge('Awaiting pickup from the supplier'),
          ),
        ),
        size: const Size(320, 568),
        scale: 2);
    expect(find.byType(StockLinkIconTile), findsNothing);
    expect(
        tester.getSize(find.byType(StatusBadge)).width, lessThanOrEqualTo(288));
    expect(tester.takeException(), isNull);
  });

  testWidgets('product quantity starts at the minimum and stops at stock',
      (tester) async {
    const product = Product(
      id: 'fixture',
      title: 'Industrial fasteners with a long product name',
      supplierName: 'A wholesale business with a long name',
      category: 'Hardware',
      price: 125,
      stockCount: 6,
      minimumQuantity: 5,
      isAvailable: true,
      description: 'Fasteners',
    );
    await show(tester, const ProductDetailScreen(product: product),
        size: const Size(320, 568), scale: 1.4);
    expect(find.text('Min. order 5'), findsOneWidget);
    expect(
        tester
            .widget<IconButton>(
                find.widgetWithIcon(IconButton, Icons.remove_rounded))
            .onPressed,
        isNull);
    final increase = find.byTooltip('Increase quantity');
    await tester.ensureVisible(increase);
    await tester.pumpAndSettle();
    await tester.tap(increase);
    await tester.pumpAndSettle();
    expect(find.text('6'), findsOneWidget);
    expect(
        tester
            .widget<IconButton>(
                find.widgetWithIcon(IconButton, Icons.add_rounded))
            .onPressed,
        isNull);
    expect(tester.takeException(), isNull);
  });
}
