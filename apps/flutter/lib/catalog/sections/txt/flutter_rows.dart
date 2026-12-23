import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../../theme/palette.dart';
import '../../catalog_set.dart';
import '../../row.dart';

// Rows TXT-F01 to TXT-F04 of the Text section, which only Flutter has: a deep tree of spans,
// empty and odd text, text painted in code, and icons inside text.

/// TXT-F01: one paragraph of 40 spans, three levels deep, each overriding one style. Two
/// spans have a recognizer. It all stays one render object.
class TxtF01 extends StatefulWidget {
  const TxtF01({super.key});

  @override
  State<TxtF01> createState() => _TxtF01State();
}

class _TxtF01State extends State<TxtF01> {
  late final TapGestureRecognizer _first = TapGestureRecognizer()
    ..onTap = () => setState(() => _last = 'Tapped: span 1.1.1');
  late final TapGestureRecognizer _second = TapGestureRecognizer()
    ..onTap = () => setState(() => _last = 'Tapped: span 4.3.2');
  String _last = 'Tapped: nothing yet';

  @override
  void dispose() {
    _first.dispose();
    _second.dispose();
    super.dispose();
  }

  /// The one style a span at this place overrides, chosen in turn from a short list.
  TextStyle _styleFor(int index, Palette palette) {
    return switch (index % 7) {
      0 => const TextStyle(fontWeight: FontWeight.w700),
      1 => const TextStyle(fontStyle: FontStyle.italic),
      2 => TextStyle(color: palette.accent),
      3 => const TextStyle(fontSize: 17),
      4 => const TextStyle(decoration: TextDecoration.underline),
      5 => const TextStyle(letterSpacing: 2),
      _ => TextStyle(backgroundColor: palette.accentContainer),
    };
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    var index = 0;
    final spans = <InlineSpan>[
      // Four spans at the first level, each with three children, each with two: 40 in all.
      for (var a = 1; a <= 4; a++)
        TextSpan(
          text: '$a ',
          style: _styleFor(index++, palette),
          children: <InlineSpan>[
            for (var b = 1; b <= 3; b++)
              TextSpan(
                text: '$a.$b ',
                style: _styleFor(index++, palette),
                children: <InlineSpan>[
                  for (var d = 1; d <= 2; d++)
                    TextSpan(
                      text: '$a.$b.$d ',
                      style: _styleFor(index++, palette),
                      recognizer: a == 1 && b == 1 && d == 1
                          ? _first
                          : a == 4 && b == 3 && d == 2
                          ? _second
                          : null,
                    ),
                ],
              ),
          ],
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Caption('40 spans; tap "1.1.1" or "4.3.2"'),
        Text.rich(
          key: const Key('TXT-F01-paragraph'),
          TextSpan(children: spans),
        ),
        Readout(_last, key: const Key('TXT-F01-readout')),
      ],
    );
  }
}

/// TXT-F02: an empty string, spaces only, a line break only, a very long word, a zero-width
/// space, 5,000 letters, and a font size of 0.
class TxtF02 extends StatelessWidget {
  const TxtF02({super.key});

  static final String _longWord = 'Unbreakable' * 12;
  static final String _many = List<String>.generate(
    500,
    (index) => 'wool linen',
  ).join(' ').substring(0, 5000);

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    Widget boxed(Widget child) => DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: palette.outlineVariant),
      ),
      child: child,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Caption('An empty string'),
        boxed(const Text('', key: Key('TXT-F02-empty'))),
        const Caption('Spaces only'),
        boxed(const Text('     ', key: Key('TXT-F02-spaces'))),
        const Caption('A line break only'),
        boxed(const Text('\n', key: Key('TXT-F02-line-break'))),
        const Caption('One very long word, broken where the line ends'),
        boxed(Text(_longWord, key: const Key('TXT-F02-long-word'))),
        const Caption('Two words joined by a zero-width space'),
        boxed(const Text('Zero​width', key: Key('TXT-F02-zero-width'))),
        const Caption('5,000 letters, in a box 120 points high'),
        boxed(
          SizedBox(
            height: 120,
            width: double.infinity,
            child: ClipRect(
              child: Text(
                _many,
                key: const Key('TXT-F02-5000'),
                overflow: TextOverflow.clip,
              ),
            ),
          ),
        ),
        const Caption('A font size of 0'),
        boxed(
          const Text(
            'Invisible text',
            key: Key('TXT-F02-size-0'),
            style: TextStyle(fontSize: 0),
          ),
        ),
      ],
    );
  }
}

/// TXT-F03: text that no text widget holds: painted with TextPainter, drawn with
/// Canvas.drawParagraph, and the label of a Banner, which the framework paints.
class TxtF03 extends StatelessWidget {
  const TxtF03({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final direction = Directionality.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Caption('A CustomPainter with TextPainter'),
        CustomPaint(
          key: const Key('TXT-F03-text-painter'),
          size: const Size(double.infinity, 40),
          painter: _TextPainterSample(
            color: palette.onSurface,
            accent: palette.accent,
            direction: direction,
          ),
        ),
        const Caption(
          'A paragraph built with ParagraphBuilder, drawn with drawParagraph',
        ),
        CustomPaint(
          key: const Key('TXT-F03-paragraph'),
          size: const Size(double.infinity, 44),
          painter: _ParagraphSample(
            color: palette.onSurface,
            direction: direction,
          ),
        ),
        const Caption('A Banner in the corner of a box'),
        SizedBox(
          height: 90,
          width: double.infinity,
          child: Banner(
            key: const Key('TXT-F03-banner'),
            message: 'SALE',
            location: BannerLocation.topEnd,
            color: palette.accent,
            child: DecoratedBox(
              decoration: BoxDecoration(color: palette.surfaceContainer),
            ),
          ),
        ),
      ],
    );
  }
}

class _TextPainterSample extends CustomPainter {
  _TextPainterSample({
    required this.color,
    required this.accent,
    required this.direction,
  });

  final Color color;
  final Color accent;
  final TextDirection direction;

  @override
  void paint(Canvas canvas, Size size) {
    final painter = TextPainter(
      text: TextSpan(
        text: 'Painted with ',
        style: TextStyle(color: color, fontSize: 16),
        children: <InlineSpan>[
          TextSpan(
            text: 'TextPainter',
            style: TextStyle(color: accent, fontWeight: FontWeight.w700),
          ),
        ],
      ),
      textDirection: direction,
    )..layout(maxWidth: size.width);
    painter.paint(canvas, Offset(0, (size.height - painter.height) / 2));
    painter.dispose();
  }

  @override
  bool shouldRepaint(_TextPainterSample oldDelegate) =>
      color != oldDelegate.color ||
      accent != oldDelegate.accent ||
      direction != oldDelegate.direction;
}

class _ParagraphSample extends CustomPainter {
  _ParagraphSample({required this.color, required this.direction});

  final Color color;
  final TextDirection direction;

  @override
  void paint(Canvas canvas, Size size) {
    final builder =
        ui.ParagraphBuilder(
            ui.ParagraphStyle(fontSize: 15, textDirection: direction),
          )
          ..pushStyle(ui.TextStyle(color: color))
          ..addText('A paragraph from dart:ui, ')
          ..pushStyle(ui.TextStyle(fontStyle: FontStyle.italic))
          ..addText('with no widget around it.');
    final paragraph = builder.build()
      ..layout(ui.ParagraphConstraints(width: size.width));
    canvas.drawParagraph(paragraph, Offset.zero);
    paragraph.dispose();
  }

  @override
  bool shouldRepaint(_ParagraphSample oldDelegate) =>
      color != oldDelegate.color || direction != oldDelegate.direction;
}

/// TXT-F04: an Icon inside a sentence through WidgetSpan, a span set in an icon font among
/// ordinary letters, and an icon of font_awesome_flutter, drawn with its own FaIcon widget.
class TxtF04 extends StatelessWidget {
  const TxtF04({super.key, required this.set});

  final CatalogSet set;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final icon = switch (set) {
      CatalogSet.material => m.Icons.local_shipping,
      CatalogSet.cupertino => c.CupertinoIcons.cart,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Caption('An Icon in a WidgetSpan'),
        Text.rich(
          key: const Key('TXT-F04-widget-span'),
          TextSpan(
            text: 'Your order ',
            children: <InlineSpan>[
              WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: Icon(icon, size: 18, color: palette.accent),
              ),
              const TextSpan(text: ' is on its way.'),
            ],
          ),
        ),
        const Caption('A TextSpan whose fontFamily is the icon font'),
        Text.rich(
          key: const Key('TXT-F04-font-span'),
          TextSpan(
            text: 'Letters, then ',
            children: <InlineSpan>[
              TextSpan(
                text: String.fromCharCode(icon.codePoint),
                style: TextStyle(
                  fontFamily: icon.fontFamily,
                  package: icon.fontPackage,
                  color: palette.accent,
                ),
              ),
              const TextSpan(text: ' an icon, then letters again.'),
            ],
          ),
        ),
        const Caption('An icon of font_awesome_flutter'),
        Text.rich(
          key: const Key('TXT-F04-font-awesome'),
          TextSpan(
            text: 'Shop now ',
            children: <InlineSpan>[
              WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: FaIcon(
                  FontAwesomeIcons.bagShopping,
                  size: 16,
                  color: palette.onSurface,
                ),
              ),
              const TextSpan(text: ' and save.'),
            ],
          ),
        ),
      ],
    );
  }
}
