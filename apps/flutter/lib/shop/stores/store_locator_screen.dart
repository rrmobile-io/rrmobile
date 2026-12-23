import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:url_launcher/url_launcher.dart';

import '../components/components.dart';
import '../data/shop_account.dart';
import '../data/shop_state.dart';
import '../shop_routes.dart';
import 'store_map.dart';
import 'store_sheet.dart';

/// How much of the sheet shows over the map at rest, as in the other apps.
const double _peekHeight = 240;

/// SHP-11: the stores, on a map with a sheet that stays over it. It covers the tab bar.
///
/// For a recorder: the map gives no structure (Google's is a native view, flutter_map's tiles
/// are pictures), and a sheet is on the screen the whole time, with the map still usable behind
/// it. The sheet is a [DraggableScrollableSheet] that rests at its peek and cannot be closed.
///
/// With [choosing], the checkout asked for a pick-up store: the selected store gets a button
/// that puts it in the shop's state and goes back to the checkout.
class StoreLocatorScreen extends StatefulWidget {
  const StoreLocatorScreen({super.key, this.choosing = false});

  /// True when the checkout opened it to choose a pick-up store.
  final bool choosing;

  @override
  State<StoreLocatorScreen> createState() => _StoreLocatorScreenState();
}

class _StoreLocatorScreenState extends State<StoreLocatorScreen> {
  String? _selectedId;

  void _select(String id) => setState(() => _selectedId = id);

  /// Hands the store to a maps app for directions, which leaves the app. Where there is no
  /// maps app, or no plugin to reach one, a toast says so.
  Future<void> _directions(Store store) async {
    var opened = false;
    try {
      opened = await launchUrl(
        _directionsUri(store),
        mode: LaunchMode.externalApplication,
      );
    } on Exception {
      opened = false;
    } on UnimplementedError {
      opened = false;
    }
    if (!opened && mounted) {
      showShopToast(context, 'No maps app on this phone.');
    }
  }

  void _choose(Store store) {
    ShopScope.read(context).setPickUpStore(store.id);
    closeShopScreen(context);
  }

  @override
  Widget build(BuildContext context) {
    return ShopPage(
      key: const Key('SHP-11'),
      keyPrefix: 'SHP-11',
      title: widget.choosing ? 'Choose a store' : 'Stores',
      actions: const <Widget>[ShopSettingsButton()],
      body: LayoutBuilder(
        builder: (context, constraints) {
          final height = constraints.maxHeight;
          final peek = height <= 0
              ? 0.3
              : (_peekHeight / height).clamp(0.15, 0.9).toDouble();
          final max = peek < 0.92 ? 0.92 : peek;
          return Stack(
            children: <Widget>[
              Positioned.fill(
                child: StoreMap(
                  selectedId: _selectedId,
                  onSelect: _select,
                  bottomPadding: _peekHeight,
                ),
              ),
              DraggableScrollableSheet(
                initialChildSize: peek,
                minChildSize: peek,
                maxChildSize: max,
                snap: true,
                builder: (context, controller) => StoreSheet(
                  controller: controller,
                  selectedId: _selectedId,
                  choosing: widget.choosing,
                  onSelect: _select,
                  onDirections: _directions,
                  onChoose: _choose,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Directions to a store in the maps app of the platform: Apple's on iOS and macOS, a geo link
/// that any maps app on Android answers, and Google's directions page elsewhere.
Uri _directionsUri(Store store) {
  final point = '${store.latitude},${store.longitude}';
  if (!kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS)) {
    return Uri.https('maps.apple.com', '/', <String, String>{
      'daddr': point,
      'q': store.name,
    });
  }
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    return Uri.parse('geo:$point?q=$point(${Uri.encodeComponent(store.name)})');
  }
  return Uri.https('www.google.com', '/maps/dir/', <String, String>{
    'api': '1',
    'destination': point,
  });
}
