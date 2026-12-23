import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_map/flutter_map.dart' as fm;
import 'package:google_maps_flutter/google_maps_flutter.dart' as g;
import 'package:latlong2/latlong.dart' as ll;

import '../../theme/palette.dart';
import '../../theme/type.dart';
import '../data/shop_account.dart';

/// Whether the build was given a Google Maps key. The repo holds none, and Google's map
/// crashes on Android without one, so it is only built when the build says there is one:
/// --dart-define=RRMOBILE_MAPS_KEY_SET=true, with the key itself in the native project.
const bool _mapsKeySet = bool.fromEnvironment('RRMOBILE_MAPS_KEY_SET');

/// Google's map runs on Android, iOS and the web, and only with a key.
bool get _googleMapShows =>
    _mapsKeySet &&
    (kIsWeb ||
        defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS);

/// The zoom a chosen store is shown at.
const double _storeZoom = 14;

/// The store locator's map, with a marker per store: Google's map where it runs and the build
/// has a key, and otherwise the map flutter_map draws from OpenStreetMap tiles. Both are content
/// a recorder cannot read as widgets: Google's is a native view, and flutter_map's tiles are
/// pictures. A tap on a marker selects its store; when [selectedId] changes, the map moves to
/// that store.
class StoreMap extends StatefulWidget {
  const StoreMap({
    super.key,
    required this.selectedId,
    required this.onSelect,
    required this.bottomPadding,
  });

  final String? selectedId;
  final ValueChanged<String> onSelect;

  /// The height the sheet covers at the bottom, kept clear when every store is fitted in.
  final double bottomPadding;

  @override
  State<StoreMap> createState() => _StoreMapState();
}

class _StoreMapState extends State<StoreMap>
    with SingleTickerProviderStateMixin {
  // flutter_map: its controller, and a short animation from where it is to a store.
  final fm.MapController _osm = fm.MapController();
  bool _osmReady = false;
  late final AnimationController _flight = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
  );
  ll.LatLng? _fromCenter;
  double _fromZoom = _storeZoom;
  ll.LatLng? _toCenter;

  // Kept in the state: a new provider would make the tile layer load every tile again.
  final _TileProvider _tiles = _TileProvider();

  g.GoogleMapController? _google;

  @override
  void initState() {
    super.initState();
    _flight.addListener(_fly);
  }

  @override
  void didUpdateWidget(StoreMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedId != oldWidget.selectedId) {
      final store = storeById(widget.selectedId);
      if (store != null) {
        _focus(store);
      }
    }
  }

  @override
  void dispose() {
    _flight.dispose();
    _osm.dispose();
    _google?.dispose();
    super.dispose();
  }

  Future<void> _focus(Store store) async {
    if (_googleMapShows) {
      try {
        await _google?.animateCamera(
          g.CameraUpdate.newLatLngZoom(
            g.LatLng(store.latitude, store.longitude),
            _storeZoom,
          ),
        );
      } on Exception {
        // The map's plugin is not there: the map stays where it is.
      }
      return;
    }
    if (!_osmReady) {
      return;
    }
    _fromCenter = _osm.camera.center;
    _fromZoom = _osm.camera.zoom;
    _toCenter = ll.LatLng(store.latitude, store.longitude);
    _flight.forward(from: 0);
  }

  void _fly() {
    final from = _fromCenter;
    final to = _toCenter;
    if (from == null || to == null) {
      return;
    }
    final t = Curves.easeInOut.transform(_flight.value);
    _osm.move(
      ll.LatLng(
        from.latitude + (to.latitude - from.latitude) * t,
        from.longitude + (to.longitude - from.longitude) * t,
      ),
      _fromZoom + (_storeZoom - _fromZoom) * t,
    );
  }

  @override
  Widget build(BuildContext context) {
    return _googleMapShows ? _googleMap(context) : _openStreetMap(context);
  }

  Widget _googleMap(BuildContext context) {
    final points = <g.LatLng>[
      for (final store in stores) g.LatLng(store.latitude, store.longitude),
    ];
    final center = g.LatLng(
      points.map((p) => p.latitude).reduce((a, b) => a + b) / points.length,
      points.map((p) => p.longitude).reduce((a, b) => a + b) / points.length,
    );
    return g.GoogleMap(
      key: const Key('SHP-11-map'),
      initialCameraPosition: g.CameraPosition(target: center, zoom: 12),
      padding: EdgeInsets.only(bottom: widget.bottomPadding),
      myLocationEnabled: false,
      myLocationButtonEnabled: false,
      onMapCreated: (controller) => _google = controller,
      markers: <g.Marker>{
        for (final store in stores)
          g.Marker(
            markerId: g.MarkerId(store.id),
            position: g.LatLng(store.latitude, store.longitude),
            infoWindow: g.InfoWindow(title: store.name, snippet: store.street),
            icon: g.BitmapDescriptor.defaultMarkerWithHue(
              store.openNow
                  ? g.BitmapDescriptor.hueOrange
                  : g.BitmapDescriptor.hueAzure,
            ),
            onTap: () => widget.onSelect(store.id),
          ),
      },
    );
  }

  Widget _openStreetMap(BuildContext context) {
    final points = <ll.LatLng>[
      for (final store in stores) ll.LatLng(store.latitude, store.longitude),
    ];
    return fm.FlutterMap(
      key: const Key('SHP-11-map'),
      mapController: _osm,
      options: fm.MapOptions(
        initialCameraFit: fm.CameraFit.bounds(
          bounds: fm.LatLngBounds.fromPoints(points),
          padding: EdgeInsets.fromLTRB(32, 32, 32, widget.bottomPadding + 32),
        ),
        onMapReady: () => _osmReady = true,
        // No turning, so north stays up as on the other maps.
        interactionOptions: const fm.InteractionOptions(
          flags: fm.InteractiveFlag.all & ~fm.InteractiveFlag.rotate,
        ),
      ),
      children: <Widget>[
        fm.TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'io.rrmobile.demo.flutter',
          tileProvider: _tiles,
        ),
        fm.MarkerLayer(
          markers: <fm.Marker>[
            for (final store in stores)
              fm.Marker(
                point: ll.LatLng(store.latitude, store.longitude),
                width: 44,
                height: 44,
                child: _Pin(
                  key: Key('SHP-11-marker-${store.id}'),
                  store: store,
                  selected: store.id == widget.selectedId,
                  onTap: () => widget.onSelect(store.id),
                ),
              ),
          ],
        ),
        // The tiles' license asks for this line on the map. It sits at the top, clear of the
        // sheet.
        Align(
          alignment: AlignmentDirectional.topEnd,
          child: ColoredBox(
            color: const Color(0xCCFFFFFF),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              child: Text(
                '© OpenStreetMap contributors',
                style: AppType.labelSmall.copyWith(
                  color: const Color(0xFF121212),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// A store's marker on flutter_map's map: a dot in the accent for an open store and in the
/// outline colour for a closed one, larger while selected. A widget, so it can be tapped.
class _Pin extends StatelessWidget {
  const _Pin({
    super.key,
    required this.store,
    required this.selected,
    required this.onTap,
  });

  final Store store;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final size = selected ? 30.0 : 22.0;
    return Semantics(
      label: store.name,
      button: true,
      selected: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Center(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: store.openNow ? palette.accent : palette.outline,
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFFFFFFFF), width: 3),
              boxShadow: const <BoxShadow>[
                BoxShadow(
                  color: Color(0x40000000),
                  blurRadius: 4,
                  offset: Offset(0, 1),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Loads each tile with Flutter's own NetworkImage, which goes through the app's HTTP client,
/// with the headers the tile layer sets, the User-Agent among them.
class _TileProvider extends fm.TileProvider {
  _TileProvider();

  @override
  ImageProvider getImage(fm.TileCoordinates coordinates, fm.TileLayer options) {
    return _QuietTile(
      NetworkImage(getTileUrl(coordinates, options), headers: headers),
    );
  }
}

/// A tile's [NetworkImage], with a listener of its own until the tile has loaded or failed. A
/// tile the map no longer needs is let go before it loads, and a picture that then fails with
/// no one listening is reported as an error of the app; offline, every tile would be. With
/// this listener a failed tile is only a gap in the map, which the tile layer handles.
class _QuietTile extends ImageProvider<NetworkImage> {
  const _QuietTile(this.image);

  final NetworkImage image;

  @override
  Future<NetworkImage> obtainKey(ImageConfiguration configuration) =>
      image.obtainKey(configuration);

  @override
  ImageStreamCompleter loadImage(
    NetworkImage key,
    ImageDecoderCallback decode,
  ) {
    final completer = key.loadImage(key, decode);
    late final ImageStreamListener listener;
    listener = ImageStreamListener(
      (image, synchronousCall) => completer.removeListener(listener),
      onError: (error, stackTrace) => completer.removeListener(listener),
    );
    completer.addListener(listener);
    return completer;
  }
}
