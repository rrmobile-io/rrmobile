import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../../data/demo_images.dart';
import '../../../theme/palette.dart';
import '../../../theme/type.dart';
import '../../catalog_set.dart';
import '../../demo_link.dart';
import '../../row.dart';
import 'kit.dart';

// SCR-08 and SCR-09: pagers and carousels.

const int _pageCount = 5;

/// A full page of a pager: a colored box with its number.
class _Page extends StatelessWidget {
  const _Page({super.key, required this.number});

  final int number;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Padding(
      padding: const EdgeInsets.all(6),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: scrTone(palette, number),
          borderRadius: BorderRadius.circular(AppRadius.medium),
        ),
        child: Center(
          child: Text(
            'Page $number',
            style: AppType.titleLarge.copyWith(
              color: scrOnTone(palette, number),
            ),
          ),
        ),
      ),
    );
  }
}

/// Dots that show which page is in front, made by the app from base widgets.
class _Dots extends StatelessWidget {
  const _Dots({
    super.key,
    required this.count,
    required this.current,
    this.axis = Axis.horizontal,
  });

  final int count;
  final int current;
  final Axis axis;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Flex(
      direction: axis,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (var i = 0; i < count; i++)
          Padding(
            padding: const EdgeInsets.all(4),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i == current ? palette.primary : palette.outlineVariant,
              ),
            ),
          ),
      ],
    );
  }
}

/// SCR-08: five pages across, with the next page showing at the edge, and the dots. The pager
/// that goes down is on a screen of its own.
class Scr08Pager extends StatefulWidget {
  const Scr08Pager({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Scr08Pager> createState() => _Scr08PagerState();
}

class _Scr08PagerState extends State<Scr08Pager>
    with SingleTickerProviderStateMixin {
  final PageController _controller = PageController(viewportFraction: 0.85);

  /// Only drives Material's TabPageSelector. It is not a widget, so it is no Material in the
  /// Cupertino tree.
  late final m.TabController _dots = m.TabController(
    length: _pageCount,
    vsync: this,
  );
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    _dots.dispose();
    super.dispose();
  }

  void _onPage(int page) {
    setState(() => _page = page);
    _dots.animateTo(page);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const Caption('PageView, viewportFraction 0.85'),
        SizedBox(
          height: 150,
          child: PageView(
            key: const Key('SCR-08-horizontal'),
            controller: _controller,
            onPageChanged: _onPage,
            children: <Widget>[
              for (var i = 1; i <= _pageCount; i++)
                _Page(key: Key('SCR-08-page-$i'), number: i),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Center(
          child: switch (widget.set) {
            CatalogSet.material => m.TabPageSelector(
              key: const Key('SCR-08-dots'),
              controller: _dots,
              indicatorSize: 10,
            ),
            CatalogSet.cupertino => _Dots(
              key: const Key('SCR-08-dots'),
              count: _pageCount,
              current: _page,
            ),
          },
        ),
        Readout(
          'Page ${_page + 1} of $_pageCount',
          key: const Key('SCR-08-readout'),
        ),
        const SizedBox(height: 10),
        DemoButton(id: 'SCR-08-vertical', label: 'Open the vertical pager'),
      ],
    );
  }
}

/// The screen of SCR-08: five pages down, built by PageView.builder, with dots at the side.
class Scr08VerticalPager extends StatefulWidget {
  const Scr08VerticalPager({super.key});

  @override
  State<Scr08VerticalPager> createState() => _Scr08VerticalPagerState();
}

class _Scr08VerticalPagerState extends State<Scr08VerticalPager> {
  final PageController _controller = PageController(viewportFraction: 0.9);
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsetsDirectional.only(start: 16, bottom: 8),
          child: Readout(
            'Page ${_page + 1} of $_pageCount',
            key: const Key('SCR-08-vertical-readout'),
          ),
        ),
        Expanded(
          child: Row(
            children: <Widget>[
              Expanded(
                child: PageView.builder(
                  key: const Key('SCR-08-vertical-pager'),
                  controller: _controller,
                  scrollDirection: Axis.vertical,
                  itemCount: _pageCount,
                  onPageChanged: (page) => setState(() => _page = page),
                  itemBuilder: (context, index) => _Page(
                    key: Key('SCR-08-vertical-page-${index + 1}'),
                    number: index + 1,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: _Dots(
                  count: _pageCount,
                  current: _page,
                  axis: Axis.vertical,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// A product photo by URL, with a block in its place when it does not load.
class _Photo extends StatelessWidget {
  const _Photo({required this.product});

  final int product;

  @override
  Widget build(BuildContext context) {
    final url = productImage(product);
    final fallback = ScrBlock(label: 'Photo $product', tone: product);
    if (url == null) {
      return fallback;
    }
    return Image.network(
      url,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) => fallback,
    );
  }
}

/// SCR-09: photos in carousels, the item in front larger.
class Scr09Carousel extends StatefulWidget {
  const Scr09Carousel({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Scr09Carousel> createState() => _Scr09CarouselState();
}

class _Scr09CarouselState extends State<Scr09Carousel> {
  final PageController _pages = PageController(viewportFraction: 0.7);
  String _last = 'none';

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  List<Widget> _photos(String layout) => <Widget>[
    for (var i = 1; i <= 8; i++)
      KeyedSubtree(
        key: Key('SCR-09-$layout-$i'),
        child: _Photo(product: i),
      ),
  ];

  void _tapped(String layout, int index) {
    setState(() => _last = '$layout, photo ${index + 1}');
  }

  Widget _material() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const Caption('CarouselView: uncontained, itemExtent 200'),
        SizedBox(
          height: 150,
          child: m.CarouselView(
            key: const Key('SCR-09-uncontained'),
            itemExtent: 200,
            shrinkExtent: 120,
            onTap: (index) => _tapped('uncontained', index),
            children: _photos('uncontained'),
          ),
        ),
        const Caption('CarouselView.weighted: hero, weights 1, 7, 1'),
        SizedBox(
          height: 150,
          child: m.CarouselView.weighted(
            key: const Key('SCR-09-hero'),
            flexWeights: const <int>[1, 7, 1],
            itemSnapping: true,
            onTap: (index) => _tapped('hero', index),
            children: _photos('hero'),
          ),
        ),
        const Caption('CarouselView.weighted: multi-browse, weights 3, 2, 1'),
        SizedBox(
          height: 150,
          child: m.CarouselView.weighted(
            key: const Key('SCR-09-multi'),
            flexWeights: const <int>[3, 2, 1],
            itemSnapping: true,
            onTap: (index) => _tapped('multi-browse', index),
            children: _photos('multi'),
          ),
        ),
        const Caption(
          'CarouselView.weighted: centered hero, consumeMaxWeight off',
        ),
        SizedBox(
          height: 150,
          child: m.CarouselView.weighted(
            key: const Key('SCR-09-centered'),
            flexWeights: const <int>[1, 3, 1],
            consumeMaxWeight: false,
            itemSnapping: true,
            onTap: (index) => _tapped('centered hero', index),
            children: _photos('centered'),
          ),
        ),
        Readout('Tapped: $_last', key: const Key('SCR-09-readout')),
      ],
    );
  }

  /// The Cupertino form: a pager with pages narrower than the box, each scaled by how far it is
  /// from the front. The scale follows the scroll, frame by frame.
  Widget _cupertino() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const Caption('PageView, viewportFraction 0.7, scaled as it scrolls'),
        SizedBox(
          height: 180,
          child: PageView.builder(
            key: const Key('SCR-09-pager'),
            controller: _pages,
            itemCount: 8,
            itemBuilder: (context, index) => AnimatedBuilder(
              animation: _pages,
              builder: (context, child) {
                var page = _pages.initialPage.toDouble();
                if (_pages.hasClients && _pages.position.haveDimensions) {
                  page = _pages.page ?? page;
                }
                final distance = (page - index).abs().clamp(0.0, 1.0);
                return Transform.scale(
                  scale: 1 - distance * 0.18,
                  child: Opacity(opacity: 1 - distance * 0.4, child: child),
                );
              },
              child: GestureDetector(
                key: Key('SCR-09-pager-${index + 1}'),
                onTap: () => _tapped('pager', index),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.medium),
                    child: _Photo(product: index + 1),
                  ),
                ),
              ),
            ),
          ),
        ),
        Readout('Tapped: $_last', key: const Key('SCR-09-readout')),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return switch (widget.set) {
      CatalogSet.material => _material(),
      CatalogSet.cupertino => _cupertino(),
    };
  }
}
