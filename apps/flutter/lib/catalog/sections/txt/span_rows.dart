import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:url_launcher/link.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../theme/palette.dart';
import '../../../theme/type.dart';
import '../../row.dart';

// Rows TXT-04 to TXT-07 of the Text section: spans with their own styles, links, widgets
// inside a sentence, and RichText beside Text.

/// The address the links of TXT-05 open: the project's own site.
final Uri _siteUrl = Uri.parse('https://www.rrmobile.io/');

/// TXT-04: one paragraph made of spans, each with a style of its own.
class Txt04 extends StatelessWidget {
  const Txt04({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Caption('Text.rich with TextSpan children'),
        Text.rich(
          key: const Key('TXT-04-spans'),
          TextSpan(
            text: 'Plain, ',
            children: <InlineSpan>[
              const TextSpan(
                text: 'bold, ',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const TextSpan(
                text: 'italic, ',
                style: TextStyle(fontStyle: FontStyle.italic),
              ),
              TextSpan(
                text: 'colored, ',
                style: TextStyle(color: palette.accent),
              ),
              TextSpan(
                text: 'on a background, ',
                style: TextStyle(backgroundColor: palette.accentContainer),
              ),
              const TextSpan(
                text: 'underlined, ',
                style: TextStyle(decoration: TextDecoration.underline),
              ),
              const TextSpan(
                text: 'struck through, ',
                style: TextStyle(decoration: TextDecoration.lineThrough),
              ),
              const TextSpan(text: 'larger, ', style: TextStyle(fontSize: 22)),
              const TextSpan(text: 'smaller, ', style: TextStyle(fontSize: 10)),
              const TextSpan(
                text: 'and old-style figures 0123456789.',
                style: TextStyle(
                  fontFeatures: <FontFeature>[FontFeature.oldstyleFigures()],
                ),
              ),
            ],
          ),
        ),
        const Caption('A price: a large number and a small currency'),
        Text.rich(
          key: const Key('TXT-04-price'),
          TextSpan(
            children: <InlineSpan>[
              const TextSpan(
                text: '129',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
              ),
              TextSpan(
                text: '.00 EUR',
                style: TextStyle(fontSize: 14, color: palette.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// TXT-05: spans that open a URL, a span that runs an action, a span with a cursor and a
/// hover callback, and the Link widget of url_launcher.
class Txt05 extends StatefulWidget {
  const Txt05({super.key});

  @override
  State<Txt05> createState() => _Txt05State();
}

class _Txt05State extends State<Txt05> {
  late final TapGestureRecognizer _siteTap = TapGestureRecognizer()
    ..onTap = () => _open('site');
  late final TapGestureRecognizer _actionTap = TapGestureRecognizer()
    ..onTap = () => _report('Tapped: the action span');
  late final TapGestureRecognizer _hoverTap = TapGestureRecognizer()
    ..onTap = () => _report('Tapped: the hover span');

  String _last = 'Tapped: nothing yet';

  @override
  void dispose() {
    _siteTap.dispose();
    _actionTap.dispose();
    _hoverTap.dispose();
    super.dispose();
  }

  void _report(String text) {
    setState(() => _last = text);
  }

  Future<void> _open(String which) async {
    _report('Tapped: the $which link');
    try {
      final opened = await launchUrl(_siteUrl);
      if (!opened && mounted) {
        _report('Tapped: the $which link, which could not open');
      }
    } on Object {
      // A platform with no browser, or a test with no plugins, cannot open the link.
      if (mounted) {
        _report('Tapped: the $which link, which could not open');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final linkStyle = TextStyle(
      color: palette.accent,
      decoration: TextDecoration.underline,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Caption('TextSpan.recognizer: a link and an action'),
        Text.rich(
          key: const Key('TXT-05-links'),
          TextSpan(
            text: 'Read about ',
            children: <InlineSpan>[
              TextSpan(
                text: 'session replay',
                style: linkStyle,
                recognizer: _siteTap,
              ),
              const TextSpan(text: ', or '),
              TextSpan(
                text: 'run an action',
                style: linkStyle,
                recognizer: _actionTap,
              ),
              const TextSpan(text: ' in the app.'),
            ],
          ),
        ),
        const Caption('A span with mouseCursor, onEnter and onExit'),
        Text.rich(
          key: const Key('TXT-05-hover'),
          TextSpan(
            text: 'Point at ',
            children: <InlineSpan>[
              TextSpan(
                text: 'this span',
                style: linkStyle,
                recognizer: _hoverTap,
                mouseCursor: SystemMouseCursors.click,
                onEnter: (_) => _report('Pointer: on the span'),
                onExit: (_) => _report('Pointer: off the span'),
              ),
              const TextSpan(text: ' with a mouse.'),
            ],
          ),
        ),
        const Caption('Link, from url_launcher'),
        Link(
          uri: _siteUrl,
          target: LinkTarget.blank,
          builder: (context, followLink) => GestureDetector(
            key: const Key('TXT-05-link-widget'),
            behavior: HitTestBehavior.opaque,
            onTap: followLink == null
                ? null
                : () {
                    _report('Tapped: the Link widget');
                    followLink();
                  },
            child: Text('www.rrmobile.io', style: linkStyle),
          ),
        ),
        Readout(_last, key: const Key('TXT-05-readout')),
      ],
    );
  }
}

/// TXT-06: a picture, an icon and a small button inside a sentence, with each alignment.
class Txt06 extends StatefulWidget {
  const Txt06({super.key});

  @override
  State<Txt06> createState() => _Txt06State();
}

class _Txt06State extends State<Txt06> {
  int _taps = 0;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Caption('A picture at the line height, and a taller one'),
        Text.rich(
          key: const Key('TXT-06-image-line'),
          TextSpan(
            text: 'The bag ',
            children: <InlineSpan>[
              WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: Image.asset(
                  'assets/catalog/gfx/catalog_bag.png',
                  key: const Key('TXT-06-image-small'),
                  width: 18,
                  height: 18,
                ),
              ),
              const TextSpan(text: ' is back, and so is the tall one '),
              WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: Image.asset(
                  'assets/catalog/gfx/catalog_bag.png',
                  key: const Key('TXT-06-image-tall'),
                  width: 44,
                  height: 44,
                ),
              ),
              const TextSpan(text: ' in the same line.'),
            ],
          ),
        ),
        const Caption('An icon in a sentence'),
        Text.rich(
          key: const Key('TXT-06-icon-line'),
          TextSpan(
            text: 'Delivery ',
            children: <InlineSpan>[
              WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: Icon(
                  c.CupertinoIcons.cube_box,
                  key: const Key('TXT-06-icon'),
                  size: 18,
                  color: palette.accent,
                ),
              ),
              const TextSpan(text: ' in two days.'),
            ],
          ),
        ),
        const Caption(
          'Each PlaceholderAlignment, with a box taller than the line',
        ),
        for (final alignment in PlaceholderAlignment.values)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text.rich(
              key: Key('TXT-06-align-${alignment.name}'),
              TextSpan(
                text: '${alignment.name} ',
                children: <InlineSpan>[
                  WidgetSpan(
                    alignment: alignment,
                    baseline: TextBaseline.alphabetic,
                    child: Container(
                      width: 22,
                      height: 30,
                      color: palette.accentContainer,
                    ),
                  ),
                  const TextSpan(text: ' text after'),
                ],
              ),
            ),
          ),
        const Caption('A small button inside a sentence'),
        Text.rich(
          key: const Key('TXT-06-button-line'),
          TextSpan(
            text: 'Add one more ',
            children: <InlineSpan>[
              WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: GestureDetector(
                  key: const Key('TXT-06-button'),
                  onTap: () => setState(() => _taps++),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: palette.primary,
                      borderRadius: BorderRadius.circular(AppRadius.small),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      child: Text(
                        'Add',
                        style: AppType.labelMedium.copyWith(
                          color: palette.onPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const TextSpan(text: ' to your bag.'),
            ],
          ),
        ),
        Readout('Taps: $_taps', key: const Key('TXT-06-readout')),
      ],
    );
  }
}

/// TXT-07: RichText, which takes no style from around it, beside Text, which does.
class Txt07 extends StatelessWidget {
  const Txt07({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return DefaultTextStyle.merge(
      style: TextStyle(color: palette.accent, fontWeight: FontWeight.w600),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Caption('Under a DefaultTextStyle with the accent color'),
          const Text(
            'Text takes the color and weight from around it.',
            key: Key('TXT-07-text'),
          ),
          const SizedBox(height: 6),
          RichText(
            key: const Key('TXT-07-richtext'),
            text: TextSpan(
              text: 'RichText takes nothing: it is given its own style.',
              style: TextStyle(color: palette.onSurface, fontSize: 14),
            ),
          ),
          const SizedBox(height: 6),
          RichText(
            key: const Key('TXT-07-richtext-bare'),
            text: const TextSpan(
              text: 'A RichText with no style at all, in the engine default.',
            ),
          ),
        ],
      ),
    );
  }
}
