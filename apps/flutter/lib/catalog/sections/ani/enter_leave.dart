import 'package:flutter/widgets.dart';

import '../../../data/demo_images.dart';
import '../../../shell/controls.dart';
import '../../../theme/palette.dart';
import '../../../theme/type.dart';
import '../../row.dart';
import '../lay/parts.dart';

// ANI-01 to ANI-03: things that enter and leave, content that changes, and two layouts that
// fade into each other. Nothing moves until a button is pressed.

/// Says an animation's state in words, for a readout.
String aniStatus(AnimationStatus status) {
  return switch (status) {
    AnimationStatus.forward => 'running forward',
    AnimationStatus.reverse => 'running back',
    AnimationStatus.completed => 'done',
    AnimationStatus.dismissed => 'at the start',
  };
}

/// One sample with a caption above it, at a fixed width so the samples line up.
class AniCell extends StatelessWidget {
  const AniCell({
    super.key,
    required this.caption,
    required this.child,
    this.width = 150,
    this.minHeight = 44,
  });

  final String caption;
  final Widget child;
  final double width;
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            caption,
            style: AppType.labelSmall.copyWith(
              color: Palette.of(context).onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          ConstrainedBox(
            constraints: BoxConstraints(minHeight: minHeight),
            child: Align(
              alignment: AlignmentDirectional.topStart,
              child: child,
            ),
          ),
        ],
      ),
    );
  }
}

/// ANI-01: a card that enters and leaves eight ways, all on one button.
class Ani01 extends StatefulWidget {
  const Ani01({super.key});

  @override
  State<Ani01> createState() => _Ani01State();
}

class _Ani01State extends State<Ani01> with SingleTickerProviderStateMixin {
  static const Duration _duration = Duration(milliseconds: 500);

  bool _shown = true;

  // Drives the explicit transitions. It starts at the end, so nothing moves on open.
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _duration,
    value: 1,
  )..addStatusListener((_) => setState(() {}));

  late final Animation<Offset> _slide = Tween<Offset>(
    begin: const Offset(-1.2, 0),
    end: Offset.zero,
  ).animate(_controller);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _toggle() {
    setState(() => _shown = !_shown);
    if (_shown) {
      _controller.forward();
    } else {
      _controller.reverse();
    }
  }

  Widget _card(String label, int index) {
    return NumberBox(label, index: index, width: 130, height: 36);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SetButton(
          key: const Key('ANI-01-toggle'),
          label: _shown ? 'Hide the cards' : 'Show the cards',
          onPressed: _toggle,
        ),
        Readout(
          key: const Key('ANI-01-state'),
          'Cards: ${_shown ? 'shown' : 'hidden'}; transitions ${aniStatus(_controller.status)}',
        ),
        const SizedBox(height: 8),
        Wrap(
          key: const Key('ANI-01-samples'),
          spacing: 12,
          runSpacing: 10,
          children: <Widget>[
            AniCell(
              caption: 'AnimatedOpacity',
              child: AnimatedOpacity(
                opacity: _shown ? 1 : 0,
                duration: _duration,
                child: _card('Opacity', 0),
              ),
            ),
            AniCell(
              caption: 'AnimatedSize',
              child: AnimatedSize(
                duration: _duration,
                alignment: AlignmentDirectional.topStart,
                child: _shown
                    ? _card('Size', 1)
                    : const SizedBox(width: 130, height: 0),
              ),
            ),
            AniCell(
              caption: 'FadeTransition',
              child: FadeTransition(
                opacity: _controller,
                child: _card('Fade', 2),
              ),
            ),
            AniCell(
              caption: 'SizeTransition',
              child: SizeTransition(
                sizeFactor: _controller,
                alignment: AlignmentDirectional.topStart,
                child: _card('Size', 3),
              ),
            ),
            AniCell(
              caption: 'SlideTransition',
              child: ClipRect(
                child: SlideTransition(
                  position: _slide,
                  child: _card('Slide', 4),
                ),
              ),
            ),
            AniCell(
              caption: 'ScaleTransition',
              child: ScaleTransition(
                scale: _controller,
                child: _card('Scale', 5),
              ),
            ),
            AniCell(
              caption: 'AnimatedSlide',
              child: ClipRect(
                child: AnimatedSlide(
                  offset: _shown ? Offset.zero : const Offset(1.2, 0),
                  duration: _duration,
                  child: _card('Slide', 0),
                ),
              ),
            ),
            AniCell(
              caption: 'AnimatedScale',
              child: AnimatedScale(
                scale: _shown ? 1 : 0,
                duration: _duration,
                child: _card('Scale', 1),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// ANI-02: a number that changes with a fade, a slide and a scale. While a change runs, the
/// old and the new child are both in the tree.
class Ani02 extends StatefulWidget {
  const Ani02({super.key});

  @override
  State<Ani02> createState() => _Ani02State();
}

class _Ani02State extends State<Ani02> {
  static const Duration _duration = Duration(milliseconds: 450);

  int _count = 0;

  Widget _number(BuildContext context, int index) {
    return NumberBox(
      '$_count',
      key: ValueKey<int>(_count),
      index: index,
      width: 56,
      height: 44,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            SetButton(
              key: const Key('ANI-02-minus'),
              label: '−1',
              onPressed: () => setState(() => _count--),
            ),
            const SizedBox(width: 12),
            SetButton(
              key: const Key('ANI-02-plus'),
              label: '+1',
              onPressed: () => setState(() => _count++),
            ),
          ],
        ),
        Readout(key: const Key('ANI-02-count'), 'Count: $_count'),
        const SizedBox(height: 8),
        Wrap(
          key: const Key('ANI-02-samples'),
          spacing: 12,
          runSpacing: 10,
          children: <Widget>[
            AniCell(
              width: 96,
              caption: 'Fade',
              child: AnimatedSwitcher(
                duration: _duration,
                child: _number(context, 0),
              ),
            ),
            AniCell(
              width: 96,
              caption: 'Slide',
              child: ClipRect(
                child: AnimatedSwitcher(
                  duration: _duration,
                  transitionBuilder: (child, animation) {
                    final entering = child.key == ValueKey<int>(_count);
                    final offset = Tween<Offset>(
                      begin: Offset(0, entering ? 1 : -1),
                      end: Offset.zero,
                    ).animate(animation);
                    return SlideTransition(position: offset, child: child);
                  },
                  child: _number(context, 1),
                ),
              ),
            ),
            AniCell(
              width: 96,
              caption: 'Scale, layoutBuilder',
              child: AnimatedSwitcher(
                duration: _duration,
                transitionBuilder: (child, animation) =>
                    ScaleTransition(scale: animation, child: child),
                // The old and the new child side by side in a Row, not on top of each
                // other, so both can be seen while the change runs.
                layoutBuilder: (current, previous) => Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[...previous, ?current],
                ),
                child: _number(context, 2),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// ANI-03: two layouts of different heights that fade into each other, and a photo that
/// fades in over a placeholder when it is loaded.
class Ani03 extends StatefulWidget {
  const Ani03({super.key});

  @override
  State<Ani03> createState() => _Ani03State();
}

class _Ani03State extends State<Ani03> {
  bool _second = false;
  int _loads = 0;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final text = AppType.bodyMedium.copyWith(color: palette.onSurface);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SetButton(
          key: const Key('ANI-03-switch'),
          label: 'Switch the layout',
          onPressed: () => setState(() => _second = !_second),
        ),
        Readout('Showing: the ${_second ? 'tall' : 'short'} layout'),
        const Caption('AnimatedCrossFade'),
        AnimatedCrossFade(
          key: const Key('ANI-03-layout'),
          duration: const Duration(milliseconds: 500),
          crossFadeState: _second
              ? CrossFadeState.showSecond
              : CrossFadeState.showFirst,
          firstChild: Row(
            key: const Key('ANI-03-short'),
            children: <Widget>[
              const NumberBox('1', index: 0, width: 32, height: 32),
              const SizedBox(width: 10),
              Flexible(child: Text('A short layout, one line', style: text)),
            ],
          ),
          secondChild: Column(
            key: const Key('ANI-03-tall'),
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const NumberBox('2', index: 1, width: 120, height: 60),
              const SizedBox(height: 8),
              Text('A tall layout,', style: text),
              Text('with three lines', style: text),
              Text('under a box.', style: text),
            ],
          ),
        ),
        const Caption('FadeInImage: a photo over a placeholder'),
        SetButton(
          key: const Key('ANI-03-load'),
          label: _loads == 0 ? 'Load the photo' : 'Load it again',
          onPressed: () => setState(() => _loads++),
        ),
        const SizedBox(height: 8),
        if (_loads == 0)
          const NumberBox('not loaded', index: 4, width: 120, height: 90)
        else
          FadeInImage(
            key: ValueKey<String>('ANI-03-photo-$_loads'),
            width: 120,
            height: 90,
            fit: BoxFit.cover,
            placeholder: const AssetImage(
              'assets/catalog/gfx/catalog_tile.png',
            ),
            image: NetworkImage(demoImage('catalog-photo-01')!),
            imageErrorBuilder: (context, _, _) =>
                const NumberBox('no photo', index: 3, width: 120, height: 90),
          ),
        Readout('Loads: $_loads'),
      ],
    );
  }
}
