import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_map/flutter_map.dart' as fm;
import 'package:google_maps_flutter/google_maps_flutter.dart' as g;
import 'package:latlong2/latlong.dart' as ll;

import '../../../theme/palette.dart';
import '../../../theme/type.dart';
import '../../row.dart';

// PLC-04: a map from each map package. flutter_map is drawn by Flutter from tile pictures, so
// its tiles are images and its markers are widgets. Google's map is a native view, which draws
// its own tiles and pins.

/// Whether the build was given a Google Maps key. The repo holds none, and Google's map
/// crashes on Android without one, so the map is only built when the build says there is one:
/// --dart-define=RRMOBILE_MAPS_KEY_SET=true, with the key itself in the native project.
const bool mapsKeySet = bool.fromEnvironment('RRMOBILE_MAPS_KEY_SET');

/// A store of the made-up shop, the same six as the other apps, in one city.
@immutable
class _Store {
  const _Store(this.id, this.name, this.latitude, this.longitude);

  final String id;
  final String name;
  final double latitude;
  final double longitude;
}

const List<_Store> _stores = <_Store>[
  _Store('harbour', 'Shop Harbour Street', 37.7955, -122.3937),
  _Store('mill', 'Shop Mill Lane', 37.788, -122.4075),
  _Store('station', 'Shop Station Square', 37.7765, -122.3942),
  _Store('riverside', 'Shop Riverside', 37.7694, -122.4862),
  _Store('oldtown', 'Shop Old Town', 37.8002, -122.4378),
  _Store('northpark', 'Shop North Park', 37.8044, -122.466),
];

/// The fixed center of both maps, between the stores.
const double _centerLatitude = 37.787;
const double _centerLongitude = -122.44;
const double _zoom = 11.5;

class Plc04 extends StatelessWidget {
  const Plc04({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const Caption('FlutterMap, from flutter_map: OpenStreetMap tiles'),
        const _Frame(key: Key('PLC-04-flutter-map'), child: _OpenStreetMap()),
        const Caption('GoogleMap, from google_maps_flutter: a native view'),
        _googleMap(context),
      ],
    );
  }

  Widget _googleMap(BuildContext context) {
    final platformHasIt =
        kIsWeb ||
        defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
    if (!platformHasIt) {
      return PlatformNote(
        "google_maps_flutter has no map on $platformLabel. See Google's map on Android, "
        'iOS and the web.',
        key: const Key('PLC-04-google-note'),
      );
    }
    if (!mapsKeySet) {
      return const PlatformNote(
        "No map key. Google's map needs a key, and the repo holds none. To see it, put a "
        'key in the native project, which is never committed, and build with '
        '--dart-define=RRMOBILE_MAPS_KEY_SET=true.',
        key: Key('PLC-04-no-key'),
      );
    }
    final accent = Palette.of(context).accent;
    return _Frame(
      key: const Key('PLC-04-google-map'),
      child: g.GoogleMap(
        initialCameraPosition: const g.CameraPosition(
          target: g.LatLng(_centerLatitude, _centerLongitude),
          zoom: _zoom,
        ),
        myLocationEnabled: false,
        myLocationButtonEnabled: false,
        markers: <g.Marker>{
          for (final store in _stores)
            g.Marker(
              markerId: g.MarkerId(store.id),
              position: g.LatLng(store.latitude, store.longitude),
              infoWindow: g.InfoWindow(title: store.name),
            ),
        },
        polylines: <g.Polyline>{
          g.Polyline(
            polylineId: const g.PolylineId('route'),
            points: <g.LatLng>[
              for (final store in _stores)
                g.LatLng(store.latitude, store.longitude),
            ],
            color: accent,
            width: 3,
          ),
        },
      ),
    );
  }
}

/// A box of a fixed height with a border, around a map.
class _Frame extends StatelessWidget {
  const _Frame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: palette.outlineVariant),
        borderRadius: BorderRadius.circular(AppRadius.small),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.small),
        child: SizedBox(height: 240, child: child),
      ),
    );
  }
}

/// The map flutter_map draws, with the stores as markers and a line between them.
class _OpenStreetMap extends StatefulWidget {
  const _OpenStreetMap();

  @override
  State<_OpenStreetMap> createState() => _OpenStreetMapState();
}

class _OpenStreetMapState extends State<_OpenStreetMap> {
  // Kept in the state: a new provider would make the tile layer load every tile again.
  final _TileProvider _tiles = _TileProvider();

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final points = <ll.LatLng>[
      for (final store in _stores) ll.LatLng(store.latitude, store.longitude),
    ];
    return fm.FlutterMap(
      options: const fm.MapOptions(
        initialCenter: ll.LatLng(_centerLatitude, _centerLongitude),
        initialZoom: _zoom,
        // No turning, so north stays up as on the other maps.
        interactionOptions: fm.InteractionOptions(
          flags: fm.InteractiveFlag.all & ~fm.InteractiveFlag.rotate,
        ),
      ),
      children: <Widget>[
        fm.TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'io.rrmobile.demo.flutter',
          tileProvider: _tiles,
        ),
        fm.PolylineLayer(
          polylines: <fm.Polyline>[
            fm.Polyline(points: points, color: palette.accent, strokeWidth: 3),
          ],
        ),
        fm.MarkerLayer(
          markers: <fm.Marker>[
            for (final store in _stores)
              fm.Marker(
                key: Key('PLC-04-marker-${store.id}'),
                point: ll.LatLng(store.latitude, store.longitude),
                width: 22,
                height: 22,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: palette.accent,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: const Color(0xFFFFFFFF),
                      width: 3,
                    ),
                  ),
                ),
              ),
          ],
        ),
        // The tiles' license asks for this line on the map.
        Align(
          alignment: AlignmentDirectional.bottomEnd,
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

/// Loads each tile with Flutter's own NetworkImage, which goes through the app's HTTP client,
/// with the headers the tile layer sets, the User-Agent among them.
class _TileProvider extends fm.TileProvider {
  _TileProvider();

  @override
  ImageProvider getImage(fm.TileCoordinates coordinates, fm.TileLayer options) {
    return NetworkImage(getTileUrl(coordinates, options), headers: headers);
  }
}
