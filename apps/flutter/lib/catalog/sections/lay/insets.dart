import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../../shell/controls.dart';
import '../../../theme/palette.dart';
import '../../../theme/type.dart';
import '../../catalog_set.dart';
import '../../demo_link.dart';
import '../../row.dart';
import 'parts.dart';

// LAY-13 and LAY-14: the safe area and its insets, and the layout direction.

String _insets(EdgeInsets insets) {
  String n(double value) => value.toStringAsFixed(0);
  return 'top ${n(insets.top)}, bottom ${n(insets.bottom)}, '
      'left ${n(insets.left)}, right ${n(insets.right)}';
}

/// LAY-13 on the section screen: the insets as this page sees them, inside the frame's own
/// SafeArea, and a button to the screen that draws under the system bars.
class Lay13 extends StatelessWidget {
  const Lay13({super.key});

  @override
  Widget build(BuildContext context) {
    final query = MediaQuery.of(context);
    final noInsets =
        kIsWeb ||
        defaultTargetPlatform == TargetPlatform.macOS ||
        defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.linux;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Caption('This page, inside the frame’s SafeArea'),
        Readout('padding: ${_insets(query.padding)}'),
        Readout('viewPadding: ${_insets(query.viewPadding)}'),
        Readout('viewInsets: ${_insets(query.viewInsets)}'),
        const SizedBox(height: 12),
        DemoButton(id: 'LAY-13-edge', label: 'Open the edge-to-edge screen'),
        if (noInsets) ...<Widget>[
          const SizedBox(height: 12),
          PlatformNote(
            'On $platformLabel the window has no system bars and no keyboard inset, so '
            'every inset reads 0. Android and iOS show them.',
          ),
        ],
      ],
    );
  }
}

/// LAY-13's own screen: drawn under the status bar and the home indicator, with the insets in
/// a readout, a SliverSafeArea that keeps its list clear of them, and a field the keyboard's
/// inset moves up.
class Lay13Screen extends StatelessWidget {
  const Lay13Screen({super.key, required this.set});

  final CatalogSet set;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final query = MediaQuery.of(context);
    final content = ColoredBox(
      key: const Key('LAY-13-edge-background'),
      color: palette.accentContainer,
      child: Column(
        children: <Widget>[
          Expanded(
            child: CustomScrollView(
              key: const Key('LAY-13-content'),
              slivers: <Widget>[
                SliverSafeArea(
                  bottom: false,
                  sliver: SliverPadding(
                    padding: const EdgeInsets.all(20),
                    sliver: SliverList.list(
                      children: <Widget>[
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: SetButton(
                            key: const Key('LAY-13-back'),
                            label: 'Back',
                            onPressed: () => Navigator.of(context).maybePop(),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'The colored background runs under the system bars. '
                          'The list sits in a SliverSafeArea.',
                          style: AppType.bodyMedium.copyWith(
                            color: palette.onAccentContainer,
                          ),
                        ),
                        Readout(
                          key: const Key('LAY-13-inset-top'),
                          'padding: ${_insets(query.padding)}',
                        ),
                        Readout('viewPadding: ${_insets(query.viewPadding)}'),
                        Readout(
                          key: const Key('LAY-13-inset-bottom'),
                          'viewInsets: ${_insets(query.viewInsets)}',
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          // The field is lifted by the keyboard's inset, and by the home indicator when there
          // is no keyboard.
          SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                8,
                20,
                12 + query.viewInsets.bottom,
              ),
              child: switch (set) {
                CatalogSet.material => const m.TextField(
                  key: Key('LAY-13-field'),
                  decoration: m.InputDecoration(
                    labelText: 'A field the keyboard moves',
                    border: m.OutlineInputBorder(),
                  ),
                ),
                CatalogSet.cupertino => const c.CupertinoTextField(
                  key: Key('LAY-13-field'),
                  placeholder: 'A field the keyboard moves',
                ),
              },
            ),
          ),
        ],
      ),
    );
    // The screen handles the keyboard's inset itself, so the scaffold must not.
    return switch (set) {
      CatalogSet.material => m.Scaffold(
        resizeToAvoidBottomInset: false,
        body: content,
      ),
      CatalogSet.cupertino => c.CupertinoPageScaffold(
        resizeToAvoidBottomInset: false,
        child: content,
      ),
    };
  }
}

/// LAY-14: the same samples left to right and right to left, side by side.
class Lay14 extends StatelessWidget {
  const Lay14({super.key, required this.set});

  final CatalogSet set;

  Widget _both(String id, Widget Function(BuildContext context) build) {
    Widget side(TextDirection direction) {
      return Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              direction == TextDirection.ltr ? 'ltr' : 'rtl',
              style: AppType.labelSmall,
            ),
            const SizedBox(height: 4),
            Directionality(
              key: Key('LAY-14-$id-${direction.name}'),
              textDirection: direction,
              child: Builder(builder: build),
            ),
          ],
        ),
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        side(TextDirection.ltr),
        const SizedBox(width: 12),
        side(TextDirection.rtl),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final page = Directionality.of(context);
    final icon = switch (set) {
      CatalogSet.material => m.Icons.arrow_forward,
      CatalogSet.cupertino => c.CupertinoIcons.forward,
    };
    // The same glyph with matchTextDirection off. It is a constant, so release builds can
    // still trim the icon fonts.
    final fixed = switch (set) {
      CatalogSet.material => const IconData(
        0xe09b,
        fontFamily: 'MaterialIcons',
      ),
      CatalogSet.cupertino => const IconData(
        0xf3d1,
        fontFamily: c.CupertinoIcons.iconFont,
        fontPackage: c.CupertinoIcons.iconFontPackage,
      ),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Readout(
          'This page is ${page == TextDirection.ltr ? 'left to right' : 'right to left'}',
        ),
        const Caption('A row of boxes and a text'),
        _both(
          'row',
          (context) => Row(
            children: <Widget>[
              const NumberBox('1', index: 0, width: 32, height: 32),
              const SizedBox(width: 4),
              const NumberBox('2', index: 1, width: 32, height: 32),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  'Start here',
                  style: AppType.bodySmall.copyWith(
                    color: Palette.of(context).onSurface,
                  ),
                ),
              ),
            ],
          ),
        ),
        const Caption('EdgeInsetsDirectional: start 40, end 8'),
        _both(
          'padding',
          (context) => const LayArea(
            child: Padding(
              padding: EdgeInsetsDirectional.only(
                start: 40,
                end: 8,
                top: 4,
                bottom: 4,
              ),
              child: NumberBox('S', index: 2, width: null, height: 28),
            ),
          ),
        ),
        const Caption(
          'PositionedDirectional start 8, and AlignmentDirectional.centerEnd',
        ),
        _both(
          'positioned',
          (context) => const LayArea(
            height: 60,
            child: Stack(
              children: <Widget>[
                PositionedDirectional(
                  start: 8,
                  top: 8,
                  child: NumberBox('P', index: 3, width: 28, height: 28),
                ),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: NumberBox('E', index: 4, width: 28, height: 28),
                ),
              ],
            ),
          ),
        ),
        const Caption('An icon with matchTextDirection, and one without'),
        _both(
          'icon',
          (context) => Row(
            children: <Widget>[
              Icon(icon, size: 28, color: Palette.of(context).accent),
              const SizedBox(width: 12),
              Icon(fixed, size: 28, color: Palette.of(context).onSurface),
            ],
          ),
        ),
      ],
    );
  }
}
