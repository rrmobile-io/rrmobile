import 'package:flutter/widgets.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../shell/controls.dart';
import '../../../theme/palette.dart';
import '../../row.dart';

// Rows TXT-10 to TXT-12 of the Text section: fonts and scripts, inherited style, and every
// decoration a TextStyle has.

/// TXT-10: the default font, generic families, the bundled font in two weights, font
/// variations, a font fetched at run time, emoji and several scripts.
class Txt10 extends StatefulWidget {
  const Txt10({super.key});

  @override
  State<Txt10> createState() => _Txt10State();
}

class _Txt10State extends State<Txt10> {
  /// The style of the font google_fonts fetched, once it has loaded.
  TextStyle? _fetched;
  String _status = 'Fetched font: not loaded';
  bool _loading = false;

  /// Loads a font from Google Fonts. Nothing is fetched until the button is pressed, and a
  /// failure, such as no network, is reported in the readout.
  Future<void> _fetch() async {
    setState(() {
      _loading = true;
      _status = 'Fetched font: loading';
    });
    try {
      final style = GoogleFonts.getFont('Lobster', fontSize: 20);
      await GoogleFonts.pendingFonts(<TextStyle>[style]);
      if (!mounted) {
        return;
      }
      setState(() {
        _fetched = style;
        _status = 'Fetched font: Lobster loaded';
      });
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _status = 'Fetched font: failed (${error.runtimeType})');
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Caption('The default font of the platform'),
        const Text('The quick brown fox', key: Key('TXT-10-system')),
        const Caption('A monospaced and a serif family, by generic names'),
        const Text(
          'Monospaced 0123456789',
          key: Key('TXT-10-mono'),
          style: TextStyle(
            fontFamily: 'monospace',
            fontFamilyFallback: <String>[
              'Menlo',
              'Consolas',
              'DejaVu Sans Mono',
              'Courier New',
            ],
          ),
        ),
        const Text(
          'Serif: the quick brown fox',
          key: Key('TXT-10-serif'),
          style: TextStyle(
            fontFamily: 'serif',
            fontFamilyFallback: <String>[
              'Georgia',
              'Times New Roman',
              'Noto Serif',
              'DejaVu Serif',
            ],
          ),
        ),
        const Caption('A bundled font, RobotoCondensed, regular and bold'),
        const Text(
          'RobotoCondensed regular',
          key: Key('TXT-10-family-regular'),
          style: TextStyle(fontFamily: 'RobotoCondensed'),
        ),
        const Text(
          'RobotoCondensed bold',
          key: Key('TXT-10-family-bold'),
          style: TextStyle(
            fontFamily: 'RobotoCondensed',
            fontWeight: FontWeight.w700,
          ),
        ),
        const Caption(
          'FontVariation on the platform font: the weight axis at 200, 500 and 850. '
          'Where the platform font has no such axis, the three look the same.',
        ),
        for (final weight in <double>[200, 500, 850])
          Text(
            'Variable weight ${weight.round()}',
            key: Key('TXT-10-variation-${weight.round()}'),
            style: TextStyle(
              fontVariations: <FontVariation>[FontVariation.weight(weight)],
            ),
          ),
        const Caption('A font google_fonts fetches at run time'),
        Text(
          'Lobster, from Google Fonts',
          key: const Key('TXT-10-fetched'),
          style: _fetched ?? const TextStyle(fontSize: 20),
        ),
        const SizedBox(height: 6),
        SetButton(
          key: const Key('TXT-10-fetch'),
          label: 'Fetch the font',
          onPressed: _loading || _fetched != null ? null : _fetch,
        ),
        Readout(_status, key: const Key('TXT-10-readout')),
        const Caption('Emoji'),
        const Text(
          'Shop 🛍️ 👗 👟 ❤️ 👍🏽 👩‍💻 🇩🇪',
          key: Key('TXT-10-emoji'),
          style: TextStyle(fontSize: 20),
        ),
        const Caption('Arabic, Hebrew, and both mixed with Latin'),
        const Text('مرحبا بك في المتجر', key: Key('TXT-10-arabic')),
        const Text('ברוכים הבאים לחנות', key: Key('TXT-10-hebrew')),
        const Text(
          'Order 1042 is ready: الطلب جاهز، and שלום for 129 EUR.',
          key: Key('TXT-10-mixed'),
        ),
        const Caption('Devanagari, Thai, Chinese, Japanese and Korean'),
        const Text('दुकान में आपका स्वागत है', key: Key('TXT-10-devanagari')),
        const Text('ยินดีต้อนรับสู่ร้านค้า', key: Key('TXT-10-thai')),
        const Text(
          '欢迎光临本店 · ショップへようこそ · 상점에 오신 것을 환영합니다',
          key: Key('TXT-10-cjk'),
        ),
      ],
    );
  }
}

/// TXT-11: a DefaultTextStyle whose color and font its texts take, a text that overrides
/// them, a span that inherits nothing, and DefaultTextHeightBehavior.
class Txt11 extends StatelessWidget {
  const Txt11({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Caption('DefaultTextStyle: accent, RobotoCondensed, 17'),
        DefaultTextStyle(
          key: const Key('TXT-11-parent'),
          style: TextStyle(
            color: palette.accent,
            fontFamily: 'RobotoCondensed',
            fontSize: 17,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Text(
                'This text takes the style from around it.',
                key: Key('TXT-11-default'),
              ),
              Text(
                'This one sets its own color and weight.',
                key: const Key('TXT-11-override'),
                style: TextStyle(
                  color: palette.onSurface,
                  fontWeight: FontWeight.w700,
                ),
              ),
              DefaultTextStyle.merge(
                style: const TextStyle(fontStyle: FontStyle.italic),
                child: const Text(
                  'DefaultTextStyle.merge adds italic and keeps the rest.',
                  key: Key('TXT-11-merge'),
                ),
              ),
              Text.rich(
                key: const Key('TXT-11-no-inherit'),
                TextSpan(
                  text: 'A span with inherit: true, ',
                  children: <InlineSpan>[
                    TextSpan(
                      text: 'and one with inherit: false.',
                      style: TextStyle(
                        inherit: false,
                        color: palette.onSurfaceVariant,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const Caption(
          'DefaultTextHeightBehavior: no extra height above the first line',
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            border: Border.all(color: palette.outlineVariant),
          ),
          child: const DefaultTextHeightBehavior(
            textHeightBehavior: TextHeightBehavior(
              applyHeightToFirstAscent: false,
            ),
            child: Text(
              'Tall lines, the first one trimmed at the top.\nA second line.',
              key: Key('TXT-11-height-behavior'),
              style: TextStyle(height: 2.2),
            ),
          ),
        ),
      ],
    );
  }
}

/// TXT-12: shadows, spacing, line height, every decoration and its style, a gradient and a
/// stroke as the foreground, a background paint, and font features.
class Txt12 extends StatelessWidget {
  const Txt12({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Caption('shadows'),
        Text(
          'A text with two shadows',
          key: const Key('TXT-12-shadow'),
          style: TextStyle(
            fontSize: 20,
            shadows: <Shadow>[
              Shadow(
                color: palette.accent.withValues(alpha: 0.6),
                offset: const Offset(2, 2),
                blurRadius: 3,
              ),
              Shadow(color: palette.outline, offset: const Offset(-1, -1)),
            ],
          ),
        ),
        const Caption('letterSpacing 3, and wordSpacing 12'),
        const Text(
          'Spaced letters',
          key: Key('TXT-12-letter-spacing'),
          style: TextStyle(letterSpacing: 3),
        ),
        const Text(
          'Words far apart here',
          key: Key('TXT-12-word-spacing'),
          style: TextStyle(wordSpacing: 12),
        ),
        for (final distribution in TextLeadingDistribution.values) ...<Widget>[
          Caption('height 2.0, leadingDistribution ${distribution.name}'),
          DecoratedBox(
            decoration: BoxDecoration(color: palette.surfaceContainer),
            child: Text(
              'Line one\nLine two',
              key: Key('TXT-12-line-height-${distribution.name}'),
              style: TextStyle(height: 2, leadingDistribution: distribution),
            ),
          ),
        ],
        const Caption(
          'decoration: underline, overline, line-through, two at once',
        ),
        const Text(
          'Underline',
          key: Key('TXT-12-decoration-underline'),
          style: TextStyle(decoration: TextDecoration.underline),
        ),
        const Text(
          'Overline',
          key: Key('TXT-12-decoration-overline'),
          style: TextStyle(decoration: TextDecoration.overline),
        ),
        const Text(
          'Line-through',
          key: Key('TXT-12-decoration-line-through'),
          style: TextStyle(decoration: TextDecoration.lineThrough),
        ),
        Text(
          'Underline and line-through',
          key: const Key('TXT-12-decoration-two'),
          style: TextStyle(
            decoration: TextDecoration.combine(<TextDecoration>[
              TextDecoration.underline,
              TextDecoration.lineThrough,
            ]),
          ),
        ),
        const Caption(
          'decorationStyle, with decorationColor and decorationThickness',
        ),
        for (final style in TextDecorationStyle.values)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              'decorationStyle ${style.name}',
              key: Key('TXT-12-decoration-style-${style.name}'),
              style: TextStyle(
                decoration: TextDecoration.underline,
                decorationStyle: style,
                decorationColor: palette.accent,
                decorationThickness: 2,
              ),
            ),
          ),
        const Caption('foreground: a gradient shader, and a stroke'),
        Text(
          'Gradient text',
          key: const Key('TXT-12-foreground-gradient'),
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            foreground: Paint()
              ..shader = LinearGradient(
                colors: <Color>[palette.accent, palette.primary],
              ).createShader(const Rect.fromLTWH(0, 0, 220, 30)),
          ),
        ),
        Text(
          'Outlined text',
          key: const Key('TXT-12-foreground-stroke'),
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.2
              ..color = palette.onSurface,
          ),
        ),
        const Caption('background: a paint behind the text'),
        Text(
          'A paint behind the letters',
          key: const Key('TXT-12-background'),
          style: TextStyle(
            background: Paint()..color = palette.accentContainer,
          ),
        ),
        const Caption('fontFeatures: small caps, and tabular figures'),
        const Text(
          'Small Caps Where The Font Has Them',
          key: Key('TXT-12-small-caps'),
          style: TextStyle(
            fontFeatures: <FontFeature>[FontFeature.enable('smcp')],
          ),
        ),
        const Text(
          '1111.11',
          key: Key('TXT-12-tabular-1'),
          style: TextStyle(
            fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
          ),
        ),
        const Text(
          '8888.88',
          key: Key('TXT-12-tabular-2'),
          style: TextStyle(
            fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
