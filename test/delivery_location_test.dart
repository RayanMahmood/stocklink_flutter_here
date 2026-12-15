import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:stocklink/core/delivery_location.dart';
import 'package:stocklink/widgets/delivery_destination_map.dart';

void main() {
  test('rejects missing and out-of-range order coordinates', () {
    expect(deliveryPoint(null, 73), isNull);
    expect(deliveryPoint(33, null), isNull);
    expect(deliveryPoint(0, 0), isNull);
    expect(deliveryPoint(double.nan, 73), isNull);
    expect(deliveryPoint(91, 73), isNull);
    expect(deliveryPoint(33, 181), isNull);
    expect(deliveryPoint(0, 73), const LatLng(0, 73));
    expect(deliveryPoint(33.7, 73.1), const LatLng(33.7, 73.1));
  });

  test('joins the saved address and city without duplicating the city', () {
    expect(
        formatDeliveryAddress(' Main Road ', ' Lahore '), 'Main Road, Lahore');
    expect(formatDeliveryAddress('Main Road, LAHORE', 'Lahore'),
        'Main Road, LAHORE');
    expect(formatDeliveryAddress('', 'Lahore'), 'Lahore');
  });

  test('builds driving directions to the saved pin using the device origin',
      () {
    final uri = googleMapsDrivingDirections(
      address: 'Main Road',
      city: 'Lahore',
      latitude: 31.52,
      longitude: 74.35,
    )!;
    expect(uri.path, '/maps/dir/');
    expect(uri.queryParameters, {
      'api': '1',
      'destination': '31.52,74.35',
      'travelmode': 'driving',
      'dir_action': 'navigate',
    });
  });

  test('uses the full order address when a saved pin is missing', () {
    final uri = googleMapsDrivingDirections(
      address: 'Main Road & Garden Street',
      city: 'Lahore',
      latitude: 0,
      longitude: 0,
    );
    expect(uri?.queryParameters['destination'],
        'Main Road & Garden Street, Lahore');
    expect(googleMapsDrivingDirections(address: '', city: 'Lahore'), isNull);
  });

  test('previews a route from the pickup address to another city', () {
    final uri = googleMapsDrivingDirections(
      origin: 'Main Road, Rawalpindi',
      address: '',
      city: 'Lahore',
    )!;
    expect(uri.queryParameters['origin'], 'Main Road, Rawalpindi');
    expect(uri.queryParameters['destination'], 'Lahore');
    expect(uri.queryParameters['dir_action'], isNull);
  });

  testWidgets('delivery map starts on the saved pin and can recenter on mobile',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    const point = LatLng(31.52, 74.35);
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: DeliveryDestinationMap(
              point: point, approximate: false, showMapsPreview: false),
        ),
      ),
    ));
    await tester.pump();

    final map = tester.widget<FlutterMap>(find.byType(FlutterMap));
    expect(map.options.initialCenter, point);
    expect(
        tester
            .widget<MarkerLayer>(find.byType(MarkerLayer))
            .markers
            .single
            .point,
        point);
    expect(find.text('Saved delivery pin'), findsOneWidget);
    expect(find.textContaining('Destination locked'), findsOneWidget);
    await tester.drag(find.byType(FlutterMap), const Offset(55, 0));
    await tester.pump();
    await tester.tap(find.byType(FlutterMap));
    // Allow the map to distinguish a single tap from a double tap.
    await tester.pump(const Duration(milliseconds: 350));
    expect(
        tester
            .widget<MarkerLayer>(find.byType(MarkerLayer))
            .markers
            .single
            .point,
        point);
    await tester.tap(find.byTooltip('Center on delivery'));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
