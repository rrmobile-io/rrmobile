import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../../shell/controls.dart';
import '../../../theme/palette.dart';
import '../../catalog_set.dart';
import '../../row.dart';

// Rows TXT-01 to TXT-03 of the Text section: the type scale of each set, how text is cut and
// wrapped, and text that shrinks to fit its box.

const String _paragraph =
    'Brushed wool, two chest pockets and horn buttons. Cut a little longer at '
    'the back, so it stays tucked in when you reach for the top shelf.';

/// A thin outline around a sample, so the edges of the text's box can be seen.
class _Outlined extends StatelessWidget {
  const _Outlined({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: Palette.of(context).outlineVariant),
      ),
      child: child,
    );
  }
}

/// TXT-01: the set's own text styles, the font weights, italic, colors and alignment.
class Txt01 extends StatelessWidget {
  const Txt01({super.key, required this.set});

  final CatalogSet set;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final styles = switch (set) {
      CatalogSet.material => _materialStyles(context),
      CatalogSet.cupertino => _cupertinoStyles(context),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Caption(
          set == CatalogSet.material
              ? 'The fifteen styles of the Material text theme'
              : 'The Cupertino text styles',
        ),
        for (final entry in styles.entries)
          Text(
            entry.key,
            key: Key('TXT-01-scale-${entry.key}'),
            style: entry.value,
          ),
        const Caption('Font weights, w100 to w900'),
        for (final weight in FontWeight.values)
          Text(
            'Weight ${weight.value}',
            key: Key('TXT-01-weight-${weight.value}'),
            style: TextStyle(fontWeight: weight),
          ),
        const Caption('Italic'),
        const Text(
          'Italic text',
          key: Key('TXT-01-italic'),
          style: TextStyle(fontStyle: FontStyle.italic),
        ),
        const Caption('Colors'),
        Text(
          'Primary',
          key: const Key('TXT-01-color-primary'),
          style: TextStyle(color: palette.primary),
        ),
        Text(
          'Accent',
          key: const Key('TXT-01-color-accent'),
          style: TextStyle(color: palette.accent),
        ),
        Text(
          'Muted',
          key: const Key('TXT-01-color-muted'),
          style: TextStyle(color: palette.onSurfaceVariant),
        ),
        Text(
          'Error',
          key: const Key('TXT-01-color-error'),
          style: TextStyle(color: palette.error),
        ),
        const Caption('Alignment'),
        for (final align in TextAlign.values)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: _Outlined(
              child: SizedBox(
                width: double.infinity,
                child: Text(
                  align == TextAlign.justify
                      ? 'justify: $_paragraph'
                      : align.name,
                  key: Key('TXT-01-align-${align.name}'),
                  textAlign: align,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Map<String, TextStyle?> _materialStyles(BuildContext context) {
    final theme = m.Theme.of(context).textTheme;
    return <String, TextStyle?>{
      'displayLarge': theme.displayLarge,
      'displayMedium': theme.displayMedium,
      'displaySmall': theme.displaySmall,
      'headlineLarge': theme.headlineLarge,
      'headlineMedium': theme.headlineMedium,
      'headlineSmall': theme.headlineSmall,
      'titleLarge': theme.titleLarge,
      'titleMedium': theme.titleMedium,
      'titleSmall': theme.titleSmall,
      'bodyLarge': theme.bodyLarge,
      'bodyMedium': theme.bodyMedium,
      'bodySmall': theme.bodySmall,
      'labelLarge': theme.labelLarge,
      'labelMedium': theme.labelMedium,
      'labelSmall': theme.labelSmall,
    };
  }

  Map<String, TextStyle?> _cupertinoStyles(BuildContext context) {
    final theme = c.CupertinoTheme.of(context).textTheme;
    return <String, TextStyle?>{
      'textStyle': theme.textStyle,
      'actionTextStyle': theme.actionTextStyle,
      'actionSmallTextStyle': theme.actionSmallTextStyle,
      'navTitleTextStyle': theme.navTitleTextStyle,
      'navLargeTitleTextStyle': theme.navLargeTitleTextStyle,
      'navActionTextStyle': theme.navActionTextStyle,
      'tabLabelTextStyle': theme.tabLabelTextStyle,
      'pickerTextStyle': theme.pickerTextStyle,
      'dateTimePickerTextStyle': theme.dateTimePickerTextStyle,
    };
  }
}

/// TXT-02: maximum lines, each overflow, no soft wrap, width basis, strut and height behavior.
class Txt02 extends StatelessWidget {
  const Txt02({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Caption('maxLines: 1, with an ellipsis'),
        const Text(
          _paragraph,
          key: Key('TXT-02-lines-1'),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const Caption('maxLines: 2, with an ellipsis'),
        const Text(
          _paragraph,
          key: Key('TXT-02-lines-2'),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        const Caption('maxLines: none, the whole paragraph'),
        const Text(_paragraph, key: Key('TXT-02-lines-0')),
        for (final overflow in TextOverflow.values) ...<Widget>[
          Caption('One line, TextOverflow.${overflow.name}'),
          _Outlined(
            child: SizedBox(
              width: 220,
              child: ClipRect(
                child: Text(
                  _paragraph,
                  key: Key('TXT-02-overflow-${overflow.name}'),
                  maxLines: 1,
                  softWrap: false,
                  overflow: overflow,
                ),
              ),
            ),
          ),
        ],
        const Caption('softWrap: false, clipped by its box'),
        const _Outlined(
          child: ClipRect(
            child: Text(
              _paragraph,
              key: Key('TXT-02-softwrap-off'),
              softWrap: false,
              overflow: TextOverflow.clip,
            ),
          ),
        ),
        const Caption('TextWidthBasis.parent: the box is as wide as it may be'),
        const _Outlined(
          child: Text(
            'Two short lines\nof text',
            key: Key('TXT-02-width-parent'),
            textWidthBasis: TextWidthBasis.parent,
          ),
        ),
        const Caption(
          'TextWidthBasis.longestLine: the box fits the longest line',
        ),
        const Align(
          alignment: AlignmentDirectional.centerStart,
          child: _Outlined(
            child: Text(
              'Two short lines\nof text, wrapped by the box at a long width',
              key: Key('TXT-02-width-longest'),
              textWidthBasis: TextWidthBasis.longestLine,
            ),
          ),
        ),
        const Caption('StrutStyle: every line at least 28 points high'),
        const Text(
          _paragraph,
          key: Key('TXT-02-strut'),
          strutStyle: StrutStyle(
            fontSize: 14,
            height: 2,
            forceStrutHeight: true,
          ),
        ),
        const Caption(
          'TextHeightBehavior: no extra height above the first line or below the last',
        ),
        const _Outlined(
          child: Text(
            'Tall lines, trimmed at the top and the bottom.',
            key: Key('TXT-02-height-behavior'),
            style: TextStyle(height: 2.4),
            textHeightBehavior: TextHeightBehavior(
              applyHeightToFirstAscent: false,
              applyHeightToLastDescent: false,
            ),
          ),
        ),
      ],
    );
  }
}

/// TXT-03: a text in a FittedBox that scales down as a slider narrows the box. The paragraph
/// keeps its font size; a transform above it makes it smaller.
class Txt03 extends StatefulWidget {
  const Txt03({super.key});

  @override
  State<Txt03> createState() => _Txt03State();
}

class _Txt03State extends State<Txt03> {
  double _width = 260;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = _width.clamp(40.0, constraints.maxWidth);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Caption('FittedBox with BoxFit.scaleDown'),
            _Outlined(
              key: const Key('TXT-03-box'),
              child: SizedBox(
                width: width,
                height: 40,
                child: const FittedBox(
                  key: Key('TXT-03-fitted'),
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    'Free delivery on every order',
                    style: TextStyle(fontSize: 22),
                  ),
                ),
              ),
            ),
            SetSlider(
              key: const Key('TXT-03-slider'),
              value: _width,
              min: 40,
              max: 320,
              onChanged: (value) => setState(() => _width = value),
            ),
            Readout(
              'Box width: ${width.round()}',
              key: const Key('TXT-03-readout'),
            ),
          ],
        );
      },
    );
  }
}
