import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../../../data/demo_images.dart';
import '../../../shell/controls.dart';
import '../../../theme/palette.dart';
import '../../../theme/type.dart';
import '../../row.dart';
import 'kit.dart';

// SCR-F04 to SCR-F07: every sliver on one screen, wheels, zooming, and lists that take only
// the height of their rows.

// ---------------------------------------------------------------------------------------------
// SCR-F04: one scroll view with each sliver, labelled, on a screen of its own.

class ScrF04Slivers extends StatefulWidget {
  const ScrF04Slivers({super.key});

  @override
  State<ScrF04Slivers> createState() => _ScrF04SliversState();
}

class _ScrF04SliversState extends State<ScrF04Slivers>
    with SingleTickerProviderStateMixin {
  /// Drives the SliverFadeTransition. It moves only when the switch is changed.
  late final AnimationController _fade = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 400),
    value: 1,
  );
  bool _shown = true;

  @override
  void dispose() {
    _fade.dispose();
    super.dispose();
  }

  void _toggle(bool shown) {
    setState(() => _shown = shown);
    _fade.animateTo(shown ? 1 : 0.25);
  }

  Widget _label(String name) {
    return SliverToBoxAdapter(
      key: Key('SCR-F04-label-$name'),
      child: ScrHeader(label: name),
    );
  }

  Widget _lines(String id, int count, [int tone = 0]) {
    return SliverList.builder(
      itemCount: count,
      itemBuilder: (context, index) => ScrLine(
        key: Key('SCR-F04-$id-${index + 1}'),
        label: '$id ${index + 1}',
        tone: index + tone,
      ),
    );
  }

  Widget _box(String id, String text, int tone, {double height = 64}) {
    return SliverToBoxAdapter(
      key: Key('SCR-F04-$id'),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: ScrBlock(label: text, tone: tone, height: height),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: RowSwitch(
            key: const Key('SCR-F04-shown'),
            label: 'Show the slivers that hide (SliverVisibility, SliverOffstage) and fade',
            value: _shown,
            onChanged: _toggle,
          ),
        ),
        Expanded(
          child: CustomScrollView(
            key: const Key('SCR-F04-list'),
            slivers: <Widget>[
              _label('SliverToBoxAdapter'),
              _box('adapter', 'One box widget', 0),
              _label('SliverPadding'),
              SliverPadding(
                key: const Key('SCR-F04-padding'),
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 8,
                ),
                sliver: _lines('Padded', 2),
              ),
              _label('SliverFixedExtentList, 36 high'),
              SliverFixedExtentList.builder(
                key: const Key('SCR-F04-fixed'),
                itemExtent: 36,
                itemCount: 3,
                itemBuilder: (context, index) =>
                    ScrBlock(label: 'Fixed ${index + 1}', tone: index),
              ),
              _label('SliverPrototypeExtentList'),
              SliverPrototypeExtentList.builder(
                key: const Key('SCR-F04-prototype'),
                prototypeItem: const ScrLine(label: 'Prototype'),
                itemCount: 3,
                itemBuilder: (context, index) =>
                    ScrLine(label: 'Prototype ${index + 1}', tone: index + 1),
              ),
              _label('SliverVariedExtentList'),
              SliverVariedExtentList.builder(
                key: const Key('SCR-F04-varied'),
                itemCount: 4,
                itemExtentBuilder: (index, dimensions) => 30.0 + index * 14,
                itemBuilder: (context, index) => ScrBlock(
                  label: 'Varied ${index + 1}: ${30 + index * 14} high',
                  tone: index + 2,
                ),
              ),
              _label('SliverOpacity 0.4'),
              SliverOpacity(
                key: const Key('SCR-F04-opacity'),
                opacity: 0.4,
                sliver: _lines('Faint', 2),
              ),
              _label('SliverVisibility'),
              SliverVisibility(
                key: const Key('SCR-F04-visibility'),
                visible: _shown,
                replacementSliver: _box(
                  'replacement',
                  'The replacement sliver',
                  3,
                  height: 40,
                ),
                sliver: _lines('Visible', 2),
              ),
              _label('SliverOffstage'),
              SliverOffstage(
                key: const Key('SCR-F04-offstage'),
                offstage: !_shown,
                sliver: _lines('Onstage', 2, 1),
              ),
              _label('SliverIgnorePointer'),
              SliverIgnorePointer(
                key: const Key('SCR-F04-ignore'),
                sliver: _lines('Untouchable', 2, 2),
              ),
              _label('DecoratedSliver'),
              DecoratedSliver(
                key: const Key('SCR-F04-decorated'),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: <Color>[
                      palette.accentContainer,
                      palette.secondaryContainer,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(AppRadius.medium),
                ),
                sliver: SliverPadding(
                  padding: const EdgeInsets.all(16),
                  sliver: SliverToBoxAdapter(
                    child: Text(
                      'A sliver with a decoration behind it',
                      style: AppType.bodyMedium.copyWith(
                        color: palette.onSurface,
                      ),
                    ),
                  ),
                ),
              ),
              _label(
                'SliverCrossAxisGroup: Expanded 2, Expanded 1, Constrained 80',
              ),
              SliverCrossAxisGroup(
                key: const Key('SCR-F04-cross'),
                slivers: <Widget>[
                  SliverCrossAxisExpanded(flex: 2, sliver: _lines('Wide', 3)),
                  SliverCrossAxisExpanded(
                    flex: 1,
                    sliver: _lines('Narrow', 4, 2),
                  ),
                  SliverConstrainedCrossAxis(
                    maxExtent: 80,
                    sliver: _lines('Fixed', 2, 4),
                  ),
                ],
              ),
              _label('SliverClipRect'),
              SliverClipRect(
                key: const Key('SCR-F04-clip'),
                sliver: _lines('Clipped', 2, 3),
              ),
              _label('SliverClipRRect, radius 16'),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                sliver: SliverClipRRect(
                  key: const Key('SCR-F04-cliprrect'),
                  borderRadius: BorderRadius.circular(16),
                  sliver: _lines('Rounded', 3, 1),
                ),
              ),
              _label('SliverAnimatedOpacity'),
              SliverAnimatedOpacity(
                key: const Key('SCR-F04-animated-opacity'),
                opacity: _shown ? 1 : 0.25,
                duration: const Duration(milliseconds: 400),
                sliver: _lines('Fading', 2),
              ),
              _label('SliverFadeTransition'),
              SliverFadeTransition(
                key: const Key('SCR-F04-fade'),
                opacity: _fade,
                sliver: _lines('Transition', 2, 2),
              ),
              _label('SliverLayoutBuilder'),
              SliverLayoutBuilder(
                key: const Key('SCR-F04-layout'),
                builder: (context, constraints) => SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      'Scroll offset: ${constraints.scrollOffset.round()}, '
                      'paint extent left: ${constraints.remainingPaintExtent.round()}',
                      style: AppType.monospace.copyWith(
                        color: palette.onSurface,
                      ),
                    ),
                  ),
                ),
              ),
              _label('SliverFillViewport, 0.6 of the screen each'),
              SliverFillViewport(
                key: const Key('SCR-F04-fill-viewport'),
                viewportFraction: 0.6,
                delegate: SliverChildBuilderDelegate(
                  (context, index) => Padding(
                    padding: const EdgeInsets.all(8),
                    child: ScrBlock(
                      label: 'Viewport page ${index + 1}',
                      tone: index,
                    ),
                  ),
                  childCount: 2,
                ),
              ),
              _label('SliverFillRemaining'),
              SliverFillRemaining(
                key: const Key('SCR-F04-fill-remaining'),
                hasScrollBody: false,
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: ScrBlock(
                    label: 'Fills what is left',
                    tone: 2,
                    height: 80,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------------------------
// SCR-F05: wheels. Each item is painted with a 3D transform.

class ScrF05Wheel extends StatefulWidget {
  const ScrF05Wheel({super.key});

  @override
  State<ScrF05Wheel> createState() => _ScrF05WheelState();
}

class _ScrF05WheelState extends State<ScrF05Wheel> {
  final FixedExtentScrollController _controller = FixedExtentScrollController(
    initialItem: 4,
  );
  int _selected = 4;
  int _looped = 0;
  double _diameter = 1.5;
  double _offAxis = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  List<Widget> _items(String id) => <Widget>[
    for (var i = 1; i <= 30; i++)
      Center(
        key: Key('SCR-F05-$id-$i'),
        child: Text('Item $i', style: AppType.bodyLarge),
      ),
  ];

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return DefaultTextStyle.merge(
      style: TextStyle(color: palette.onSurface),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    const Caption('ListWheelScrollView, magnifier'),
                    ScrFrame(
                      height: 180,
                      child: ListWheelScrollView(
                        key: const Key('SCR-F05-wheel'),
                        controller: _controller,
                        itemExtent: 36,
                        diameterRatio: _diameter,
                        perspective: 0.004,
                        offAxisFraction: _offAxis,
                        useMagnifier: true,
                        magnification: 1.3,
                        overAndUnderCenterOpacity: 0.6,
                        physics: const FixedExtentScrollPhysics(),
                        onSelectedItemChanged: (index) =>
                            setState(() => _selected = index),
                        children: _items('wheel'),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    const Caption('useDelegate, looping, off axis'),
                    ScrFrame(
                      height: 180,
                      child: ListWheelScrollView.useDelegate(
                        key: const Key('SCR-F05-looping'),
                        itemExtent: 36,
                        diameterRatio: 1.1,
                        perspective: 0.008,
                        offAxisFraction: 0.6,
                        physics: const FixedExtentScrollPhysics(),
                        onSelectedItemChanged: (index) =>
                            setState(() => _looped = index % 30),
                        childDelegate: ListWheelChildLoopingListDelegate(
                          children: _items('looping'),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Readout(
            'Wheel: Item ${_selected + 1} · Looping: Item ${_looped + 1}',
            key: const Key('SCR-F05-readout'),
          ),
          Caption(
            'diameterRatio of the first wheel: ${_diameter.toStringAsFixed(1)}',
          ),
          SetSlider(
            key: const Key('SCR-F05-diameter'),
            value: _diameter,
            min: 0.6,
            max: 3,
            onChanged: (value) => setState(() => _diameter = value),
          ),
          Caption(
            'offAxisFraction of the first wheel: ${_offAxis.toStringAsFixed(1)}',
          ),
          SetSlider(
            key: const Key('SCR-F05-off-axis'),
            value: _offAxis,
            min: -1,
            max: 1,
            onChanged: (value) => setState(() => _offAxis = value),
          ),
          const Caption(
            'ListWheelViewport used directly, held at a fixed offset',
          ),
          ScrFrame(
            height: 120,
            child: ListWheelViewport(
              key: const Key('SCR-F05-viewport'),
              itemExtent: 30,
              diameterRatio: 2,
              perspective: 0.006,
              offset: ViewportOffset.fixed(90),
              childDelegate: ListWheelChildListDelegate(
                children: _items('viewport'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------------------------
// SCR-F06: pan and zoom.

enum _ZoomKind { picture, grid }

class ScrF06Zoom extends StatefulWidget {
  const ScrF06Zoom({super.key});

  @override
  State<ScrF06Zoom> createState() => _ScrF06ZoomState();
}

class _ScrF06ZoomState extends State<ScrF06Zoom> {
  final TransformationController _picture = TransformationController();
  final TransformationController _grid = TransformationController();
  _ZoomKind _kind = _ZoomKind.picture;
  Size _viewport = Size.zero;

  TransformationController get _controller =>
      _kind == _ZoomKind.picture ? _picture : _grid;

  @override
  void initState() {
    super.initState();
    _picture.addListener(_changed);
    _grid.addListener(_changed);
  }

  @override
  void dispose() {
    _picture.dispose();
    _grid.dispose();
    super.dispose();
  }

  void _changed() => setState(() {});

  /// Zooms by [factor] around the middle of the box, as a pinch there would.
  void _zoom(double factor) {
    final cx = _viewport.width / 2;
    final cy = _viewport.height / 2;
    final around = Matrix4.translationValues(cx, cy, 0)
      ..multiply(Matrix4.diagonal3Values(factor, factor, 1))
      ..multiply(Matrix4.translationValues(-cx, -cy, 0));
    _controller.value = around..multiply(_controller.value);
  }

  Widget _pictureSample(BuildContext context) {
    final palette = Palette.of(context);
    final url = demoImage('catalog-photo-01');
    return InteractiveViewer(
      key: const Key('SCR-F06-picture'),
      transformationController: _picture,
      minScale: 0.5,
      maxScale: 6,
      child: Center(
        child: url == null
            ? ScrBlock(label: 'Picture', tone: 2, width: 280, height: 200)
            : Image.network(
                url,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) =>
                    ColoredBox(color: palette.accentContainer),
              ),
      ),
    );
  }

  Widget _gridSample() {
    return InteractiveViewer(
      key: const Key('SCR-F06-grid'),
      transformationController: _grid,
      constrained: false,
      boundaryMargin: const EdgeInsets.all(40),
      minScale: 0.3,
      maxScale: 4,
      child: Column(
        children: <Widget>[
          for (var row = 1; row <= 10; row++)
            Row(
              children: <Widget>[
                for (var column = 1; column <= 10; column++)
                  Padding(
                    padding: const EdgeInsets.all(2),
                    child: ScrBlock(
                      key: Key('SCR-F06-cell-$row-$column'),
                      label: '$row·$column',
                      tone: row + column,
                      width: 56,
                      height: 56,
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scale = _controller.value.getMaxScaleOnAxis();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: SetChoice<_ZoomKind>(
            key: const Key('SCR-F06-kind'),
            value: _kind,
            options: const <_ZoomKind, String>{
              _ZoomKind.picture: 'Picture',
              _ZoomKind.grid: 'Grid of boxes',
            },
            onChanged: (kind) => setState(() => _kind = kind),
          ),
        ),
        const SizedBox(height: 8),
        ScrFrame(
          height: 240,
          child: LayoutBuilder(
            builder: (context, constraints) {
              _viewport = constraints.biggest;
              return switch (_kind) {
                _ZoomKind.picture => _pictureSample(context),
                _ZoomKind.grid => _gridSample(),
              };
            },
          ),
        ),
        const SizedBox(height: 8),
        SampleRow(
          spacing: 8,
          children: <Widget>[
            SetButton(
              key: const Key('SCR-F06-in'),
              label: 'Zoom in',
              onPressed: () => _zoom(1.5),
            ),
            SetButton(
              key: const Key('SCR-F06-out'),
              label: 'Zoom out',
              onPressed: () => _zoom(1 / 1.5),
            ),
            SetButton(
              key: const Key('SCR-F06-reset'),
              label: 'Reset',
              onPressed: () => _controller.value = Matrix4.identity(),
            ),
          ],
        ),
        Readout(
          'Scale: ${scale.toStringAsFixed(2)}',
          key: const Key('SCR-F06-readout'),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------------------------
// SCR-F07: lists that take only the height of their rows, and a scroll view built by hand.

class ScrF07ShrinkWrap extends StatefulWidget {
  const ScrF07ShrinkWrap({super.key});

  @override
  State<ScrF07ShrinkWrap> createState() => _ScrF07ShrinkWrapState();
}

class _ScrF07ShrinkWrapState extends State<ScrF07ShrinkWrap> {
  int _rows = 2;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const Caption('ListView with shrinkWrap, not scrollable, in a Column'),
        ScrFrame(
          child: ListView(
            key: const Key('SCR-F07-shrinkwrap'),
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            children: <Widget>[
              for (var i = 1; i <= 3; i++)
                ScrLine(
                  key: Key('SCR-F07-fixed-$i'),
                  label: 'Row $i of 3',
                  tone: i,
                ),
            ],
          ),
        ),
        Caption('ListView with shrinkWrap, at most 180 high: $_rows rows'),
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 180),
          child: ScrFrame(
            child: ListView.builder(
              key: const Key('SCR-F07-growing'),
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              itemCount: _rows,
              itemBuilder: (context, index) => ScrLine(
                key: Key('SCR-F07-growing-${index + 1}'),
                label: 'Row ${index + 1}',
                tone: index,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        SampleRow(
          spacing: 8,
          children: <Widget>[
            SetButton(
              key: const Key('SCR-F07-add'),
              label: 'Add a row',
              onPressed: () => setState(() => _rows++),
            ),
            SetButton(
              key: const Key('SCR-F07-remove'),
              label: 'Remove a row',
              onPressed: _rows > 1 ? () => setState(() => _rows--) : null,
            ),
          ],
        ),
        const Caption(
          'Scrollable with a ShrinkWrappingViewport, at most 140 high',
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 140),
          child: ScrFrame(
            child: Scrollable(
              key: const Key('SCR-F07-shrinking-viewport'),
              viewportBuilder: (context, offset) => ShrinkWrappingViewport(
                offset: offset,
                slivers: <Widget>[
                  SliverList.builder(
                    itemCount: _rows,
                    itemBuilder: (context, index) => ScrLine(
                      label: 'Viewport row ${index + 1}',
                      tone: index + 2,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const Caption('Scrollable with a Viewport, built by hand'),
        ScrFrame(
          height: 140,
          child: Scrollable(
            key: const Key('SCR-F07-viewport'),
            viewportBuilder: (context, offset) => Viewport(
              offset: offset,
              slivers: <Widget>[
                const SliverToBoxAdapter(
                  child: ScrHeader(label: 'A Viewport and its slivers'),
                ),
                SliverList.builder(
                  itemCount: 20,
                  itemBuilder: (context, index) => ScrLine(
                    key: Key('SCR-F07-viewport-${index + 1}'),
                    label: 'Line ${index + 1}',
                    tone: index,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
