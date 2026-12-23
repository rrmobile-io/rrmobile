import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../../data/demo_images.dart';
import '../../../shell/page_frame.dart';
import '../../../theme/palette.dart';
import '../../../theme/type.dart';
import '../../catalog_set.dart';
import '../../demo_link.dart';
import '../../row.dart';
import '../lay/parts.dart';

// ANI-07: a photo that flies from a list to a page of its own and back. While it flies, it
// is drawn in the navigator's overlay, away from both pages.

/// ANI-07 on the section screen: a button to the list of photos.
class Ani07 extends StatelessWidget {
  const Ani07({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        DemoButton(id: 'ANI-07-list', label: 'Open the photos'),
        const Readout('Tap a photo there: it flies to its own page.'),
      ],
    );
  }
}

/// The photos of the list, by product.
const List<int> _products = <int>[16, 15, 19, 22];

/// ANI-07's own screen: a list of photos, each a Hero. The third flies with a shuttle of its
/// own, and a switch turns the heroes off with HeroMode.
class Ani07Screen extends StatefulWidget {
  const Ani07Screen({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Ani07Screen> createState() => _Ani07ScreenState();
}

class _Ani07ScreenState extends State<Ani07Screen> {
  bool _heroes = true;
  String _last = 'none yet';

  Route<void> _route(int product) {
    Widget page(BuildContext context) =>
        _PhotoPage(product: product, set: widget.set);
    return switch (widget.set) {
      CatalogSet.material => m.MaterialPageRoute<void>(builder: page),
      CatalogSet.cupertino => c.CupertinoPageRoute<void>(builder: page),
    };
  }

  /// The fourth photo opens with a base PageRouteBuilder: a plain fade.
  Route<void> _fadeRoute(int product) {
    return PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 500),
      reverseTransitionDuration: const Duration(milliseconds: 500),
      pageBuilder: (context, _, _) =>
          _PhotoPage(product: product, set: widget.set),
      transitionsBuilder: (context, animation, _, child) =>
          FadeTransition(opacity: animation, child: child),
    );
  }

  Future<void> _open(int index) async {
    final product = _products[index];
    setState(() => _last = 'photo ${index + 1}, opened');
    await Navigator.of(context)
        .push(index == 3 ? _fadeRoute(product) : _route(product));
    if (mounted) {
      setState(() => _last = 'photo ${index + 1}, back');
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return SingleChildScrollView(
      key: const Key('ANI-07-list'),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          RowSwitch(
            key: const Key('ANI-07-heroes'),
            label: 'Heroes fly (HeroMode)',
            value: _heroes,
            onChanged: (value) => setState(() => _heroes = value),
          ),
          Readout(key: const Key('ANI-07-state'), 'Last: $_last'),
          const SizedBox(height: 12),
          HeroMode(
            enabled: _heroes,
            child: Column(
              children: <Widget>[
                for (var i = 0; i < _products.length; i++)
                  GestureDetector(
                    key: Key('ANI-07-item-${i + 1}'),
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _open(i),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        children: <Widget>[
                          Hero(
                            tag: 'ANI-07-photo-${_products[i]}',
                            flightShuttleBuilder: i == 2 ? _shuttle : null,
                            child: _Photo(product: _products[i], size: 64),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Text(
                              switch (i) {
                                2 => 'Photo 3, with a shuttle of its own',
                                3 => 'Photo 4, on a PageRouteBuilder',
                                _ => 'Photo ${i + 1}',
                              },
                              style: AppType.bodyLarge.copyWith(
                                color: palette.onSurface,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// What flies for the third photo: a round box with its number, not the photo.
  static Widget _shuttle(
    BuildContext flightContext,
    Animation<double> animation,
    HeroFlightDirection direction,
    BuildContext fromContext,
    BuildContext toContext,
  ) {
    return ClipOval(
      child: NumberBox(
        direction == HeroFlightDirection.push ? 'push' : 'pop',
        index: 0,
        width: null,
        height: null,
      ),
    );
  }
}

/// The page a photo flies to.
class _PhotoPage extends StatelessWidget {
  const _PhotoPage({required this.product, required this.set});

  final int product;
  final CatalogSet set;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return PageFrame(
      title: 'A photo of its own',
      child: SingleChildScrollView(
        key: const Key('ANI-07-detail'),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Hero(
              tag: 'ANI-07-photo-$product',
              child: _Photo(product: product, size: 280),
            ),
            const SizedBox(height: 16),
            Text(
              'Go back and the photo flies to the list again.',
              style: AppType.bodyMedium.copyWith(color: palette.onSurface),
            ),
          ],
        ),
      ),
    );
  }
}

class _Photo extends StatelessWidget {
  const _Photo({required this.product, required this.size});

  final int product;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.small),
      child: Image.network(
        productImage(product)!,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (context, _, _) =>
            NumberBox('$product', index: 4, width: size, height: size),
      ),
    );
  }
}
