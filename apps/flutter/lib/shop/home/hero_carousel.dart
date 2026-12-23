import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../theme/palette.dart';
import '../../theme/type.dart';
import '../components/components.dart';

/// One wide card of the home carousel: a photo, a short line above a title, and the
/// category it opens.
@immutable
class _Hero {
  const _Hero({
    required this.slot,
    required this.kicker,
    required this.title,
    required this.categoryId,
  });

  final String slot;
  final String kicker;
  final String title;
  final String categoryId;
}

const List<_Hero> _heroes = <_Hero>[
  _Hero(
    slot: 'hero-01',
    kicker: 'New season',
    title: 'The evening edit',
    categoryId: 'dresses',
  ),
  _Hero(
    slot: 'hero-02',
    kicker: 'Carry it all',
    title: 'Bags that work',
    categoryId: 'bags',
  ),
  _Hero(
    slot: 'hero-03',
    kicker: 'Summer shade',
    title: 'Sunglasses',
    categoryId: 'sunglasses',
  ),
];

const double _heroHeight = 240;

/// The home screen's carousel: three wide cards in a [PageView] that snaps from card to card,
/// with the next card peeking in at the side, and dots below that follow the page. It turns
/// only when the user swipes, as in the other apps. Made of base widgets, the same in both
/// sets. Tapping a card opens its category with [onOpen].
class HeroCarousel extends StatefulWidget {
  const HeroCarousel({super.key, required this.onOpen});

  final ValueChanged<String> onOpen;

  @override
  State<HeroCarousel> createState() => _HeroCarouselState();
}

class _HeroCarouselState extends State<HeroCarousel> {
  PageController? _controller;
  double _fraction = 0;
  int _page = 0;

  /// A controller for the card width of [width]. A new width (a turned phone, a split
  /// screen) makes a new controller that keeps the page.
  PageController _controllerFor(double width) {
    final cardWidth = math.min(width - 56, 420.0);
    final fraction = ((cardWidth + 8) / width).clamp(0.1, 1.0);
    final existing = _controller;
    if (existing != null && fraction == _fraction) {
      return existing;
    }
    _fraction = fraction;
    final controller = PageController(
      initialPage: _page,
      viewportFraction: fraction,
    );
    _controller = controller;
    if (existing != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => existing.dispose());
    }
    return controller;
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Column(
      children: <Widget>[
        LayoutBuilder(
          builder: (context, constraints) {
            final controller = _controllerFor(constraints.maxWidth);
            return SizedBox(
              height: _heroHeight,
              child: PageView.builder(
                key: const Key('SHP-04-hero'),
                controller: controller,
                itemCount: _heroes.length,
                onPageChanged: (page) => setState(() => _page = page),
                itemBuilder: (context, index) => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: _HeroCard(
                    key: Key('SHP-04-hero-$index'),
                    hero: _heroes[index],
                    onTap: () => widget.onOpen(_heroes[index].categoryId),
                  ),
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 10),
        ExcludeSemantics(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              for (var index = 0; index < _heroes.length; index += 1)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: index == _page ? 22 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: index == _page
                        ? palette.primary
                        : palette.outlineVariant,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// A card of the carousel: the photo on a soft backdrop, a dark fade at the bottom, and the
/// two lines of text over it.
class _HeroCard extends StatelessWidget {
  const _HeroCard({super.key, required this.hero, required this.onTap});

  final _Hero hero;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final radius = BorderRadius.circular(AppRadius.extraLarge);
    return ShopTappable(
      onTap: onTap,
      borderRadius: radius,
      semanticLabel: '${hero.kicker}: ${hero.title}',
      child: ClipRRect(
        borderRadius: radius,
        child: ColoredBox(
          color: palette.surfaceContainerHigh,
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              PositionedDirectional(
                top: 8,
                bottom: 56,
                start: 0,
                end: 0,
                child: ShopImage(slot: hero.slot, padding: 0),
              ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: <double>[0.5, 1],
                    colors: <Color>[Color(0x00000000), Color(0x8C000000)],
                  ),
                ),
              ),
              PositionedDirectional(
                start: 16,
                end: 16,
                bottom: 16,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      hero.kicker.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppType.labelMedium.copyWith(
                        color: const Color(0xD9FFFFFF),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      hero.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppType.titleLarge.copyWith(
                        color: const Color(0xFFFFFFFF),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
