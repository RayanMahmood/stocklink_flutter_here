import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

enum _MapStyle {
  street('Street', 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
      '© OpenStreetMap contributors', 19),
  satellite(
      'Satellite',
      'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}',
      'Tiles © Esri and imagery providers',
      19),
  terrain('Terrain', 'https://{s}.tile.opentopomap.org/{z}/{x}/{y}.png',
      '© OpenStreetMap contributors • © OpenTopoMap', 17);

  const _MapStyle(this.label, this.tiles, this.attribution, this.zoom);
  final String label;
  final String tiles;
  final String attribution;
  final int zoom;
}

class DeliveryDestinationMap extends StatefulWidget {
  const DeliveryDestinationMap(
      {super.key,
      required this.point,
      required this.approximate,
      this.showMapsPreview = true});

  final LatLng point;
  final bool approximate;
  final bool showMapsPreview;

  @override
  State<DeliveryDestinationMap> createState() => _DeliveryDestinationMapState();
}

class _DeliveryDestinationMapState extends State<DeliveryDestinationMap> {
  final _controller = MapController();
  _MapStyle _style = _MapStyle.street;
  bool _ready = false;
  bool _tileFailed = false;
  int _retry = 0;

  double get _zoom => widget.approximate ? 14 : 16;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // Preserve the order map's existing user-initiated Maps link.
  Future<void> _openExternalMapNavigation() async {
    final lat = widget.point.latitude;
    final lng = widget.point.longitude;
    final uri =
        Uri.parse('https://www.google.com/maps/search/?api=1&query=$lat,$lng');
    try {
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
    } catch (_) {
      // A browser or map application may be unavailable.
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open the external map.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final generation = (_style, _retry);
    final height = (MediaQuery.sizeOf(context).height * 0.36)
        .clamp(180.0, 360.0)
        .toDouble();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: height,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Stack(
              fit: StackFit.expand,
              children: [
                FlutterMap(
                  mapController: _controller,
                  options: MapOptions(
                    initialCenter: widget.point,
                    initialZoom: _zoom,
                    maxZoom: 19,
                    onMapReady: () {
                      if (mounted) setState(() => _ready = true);
                    },
                  ),
                  children: [
                    TileLayer(
                      key: ValueKey(generation),
                      urlTemplate: _style.tiles,
                      maxNativeZoom: _style.zoom,
                      subdomains: const ['a', 'b', 'c'],
                      userAgentPackageName:
                          'com.example.stocklink_flutter_starter',
                      errorTileCallback: (tile, error, stackTrace) {
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (mounted &&
                              generation == (_style, _retry) &&
                              !_tileFailed) {
                            setState(() => _tileFailed = true);
                          }
                        });
                      },
                    ),
                    MarkerLayer(markers: [
                      Marker(
                        point: widget.point,
                        width: 48,
                        height: 48,
                        alignment: Alignment.topCenter,
                        child: Tooltip(
                          message: widget.approximate
                              ? 'Approximate delivery location'
                              : 'Saved delivery pin',
                          child: Icon(Icons.location_on,
                              color: Theme.of(context).colorScheme.error,
                              size: 44),
                        ),
                      ),
                    ]),
                  ],
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: Card(
                      child: Column(children: [
                    IconButton(
                      tooltip: 'Center on delivery',
                      onPressed: _ready
                          ? () => _controller.move(widget.point, _zoom)
                          : null,
                      icon: const Icon(Icons.my_location),
                    ),
                    PopupMenuButton<_MapStyle>(
                      tooltip: 'Map style',
                      initialValue: _style,
                      icon: const Icon(Icons.layers_outlined),
                      onSelected: (style) => setState(() {
                        _style = style;
                        _tileFailed = false;
                      }),
                      itemBuilder: (context) => [
                        for (final style in _MapStyle.values)
                          PopupMenuItem(value: style, child: Text(style.label)),
                      ],
                    ),
                  ])),
                ),
              ],
            ),
          ),
        ),
        Text(_style.attribution, style: Theme.of(context).textTheme.bodySmall),
        Text(widget.approximate
            ? 'Approximate pin. Confirm the address with the receiver.'
            : 'Saved delivery pin'),
        if (!widget.showMapsPreview)
          const Row(
            children: [
              Icon(Icons.lock_outline, size: 16),
              SizedBox(width: 6),
              Expanded(
                  child: Text('Destination locked. Pan or pinch to zoom.')),
            ],
          ),
        Wrap(
          spacing: 8,
          children: [
            if (_tileFailed)
              TextButton(
                onPressed: () => setState(() {
                  _retry++;
                  _tileFailed = false;
                }),
                child: const Text('Retry map tiles'),
              ),
            if (widget.showMapsPreview)
              TextButton.icon(
                onPressed: _openExternalMapNavigation,
                icon: const Icon(Icons.open_in_new),
                label: const Text('Open in Google Maps'),
              ),
          ],
        ),
      ],
    );
  }
}
