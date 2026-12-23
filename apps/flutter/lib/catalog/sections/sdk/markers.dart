import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../../data/demo_images.dart';
import '../../../sdk/markers.dart';
import '../../../shell/controls.dart';
import '../../../theme/palette.dart';
import '../../../theme/type.dart';
import '../../catalog_set.dart';
import '../../demo_link.dart';
import '../../row.dart';
import '../plc/native_views.dart';
import '../plc/web_views.dart';
import 'parts.dart';

// Rows SDK-F01 to SDK-F04: the markers only the Flutter SDK has, the identifiers a recording
// takes from a widget, markers in the places where Flutter's tree is not what is painted, and
// an image URL given by hand.

/// SDK-F01: a card inside `RRBlock`, and a field inside `RRIgnore`.
class SdkF01 extends StatefulWidget {
  const SdkF01({super.key, required this.set});

  final CatalogSet set;

  @override
  State<SdkF01> createState() => _SdkF01State();
}

class _SdkF01State extends State<SdkF01> {
  final TextEditingController _code = TextEditingController(text: '4417');

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const Caption('A card inside RRBlock'),
        RRBlock(
          key: const Key('SDK-F01-block'),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: palette.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(AppRadius.medium),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Gift card',
                    style: AppType.titleMedium.copyWith(
                      color: palette.onSurface,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'DEMO-0000-1111-2222',
                    style: AppType.monospace.copyWith(color: palette.onSurface),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Balance \$50.00, made up for the demo',
                    style: AppType.bodySmall.copyWith(
                      color: palette.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const Caption('A field inside RRIgnore'),
        RRIgnore(
          key: const Key('SDK-F01-ignore'),
          child: SetField(
            key: const Key('SDK-F01-ignored-field'),
            set: widget.set,
            controller: _code,
            placeholder: 'Door code',
          ),
        ),
        const StatusLine(),
      ],
    );
  }
}

/// SDK-F02: boxes named in each way Flutter has, and keys that are not names.
class SdkF02 extends StatefulWidget {
  const SdkF02({super.key});

  @override
  State<SdkF02> createState() => _SdkF02State();
}

class _SdkF02State extends State<SdkF02> {
  // Kept in the state, so they stay the same from one build to the next.
  final GlobalKey _global = GlobalKey(debugLabel: 'SDK-F02-global');
  final UniqueKey _unique = UniqueKey();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const Caption('Names'),
        const _IdBox(
          label: 'A string key only',
          readout: "Key: 'SDK-F02-key' · Semantics: none · RRIdentifier: none",
          key: Key('SDK-F02-key'),
        ),
        Semantics(
          identifier: 'SDK-F02-semantics',
          container: true,
          child: const _IdBox(
            label: 'A Semantics identifier only',
            readout: "Key: none · Semantics: 'SDK-F02-semantics' · RRIdentifier: none",
          ),
        ),
        const RRIdentifier(
          identifier: 'SDK-F02-rr',
          child: _IdBox(
            label: 'RRIdentifier only',
            readout: "Key: none · Semantics: none · RRIdentifier: 'SDK-F02-rr'",
          ),
        ),
        // The marker is outside, so it wins over the two names inside it.
        RRIdentifier(
          identifier: 'SDK-F02-all-rr',
          child: Semantics(
            identifier: 'SDK-F02-all-semantics',
            container: true,
            child: const _IdBox(
              key: Key('SDK-F02-all-key'),
              label: 'All three, with different values',
              readout:
                  "Key: 'SDK-F02-all-key' · Semantics: 'SDK-F02-all-semantics' · "
                  "RRIdentifier: 'SDK-F02-all-rr'",
            ),
          ),
        ),
        const _IdBox(
          label: 'None',
          readout: 'Key: none · Semantics: none · RRIdentifier: none',
        ),
        const Caption('Keys that are not names'),
        const _IdBox(
          key: ValueKey<int>(42),
          label: 'A ValueKey of a number',
          readout: 'Key: ValueKey<int>(42), not a string',
        ),
        _IdBox(
          key: _global,
          label: 'A GlobalKey',
          readout: 'Key: a GlobalKey, which has no value',
        ),
        _IdBox(
          key: _unique,
          label: 'A UniqueKey',
          readout: 'Key: a UniqueKey, which has no value',
        ),
      ],
    );
  }
}

/// A box of SDK-F02. It has a background, so it is a box of its own on screen.
class _IdBox extends StatelessWidget {
  const _IdBox({super.key, required this.label, required this.readout});

  final String label;
  final String readout;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: palette.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(AppRadius.small),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                label,
                style: AppType.bodyMedium.copyWith(color: palette.onSurface),
              ),
              Readout(readout),
            ],
          ),
        ),
      ),
    );
  }
}

/// SDK-F03: `RRMask` where the widget tree is not what is painted.
class SdkF03 extends StatefulWidget {
  const SdkF03({super.key, required this.set});

  final CatalogSet set;

  @override
  State<SdkF03> createState() => _SdkF03State();
}

class _SdkF03State extends State<SdkF03> {
  final OverlayPortalController _portal = OverlayPortalController();
  int _dialogs = 0;

  Future<void> _openDialog() async {
    setState(() => _dialogs++);
    const title = Text('A dialog');
    const content = Text(
      'The button that opened this dialog is inside RRMask. The dialog is in the '
      "navigator's overlay, which the marker does not reach.",
    );
    switch (widget.set) {
      case CatalogSet.material:
        await m.showDialog<void>(
          context: context,
          builder: (context) => m.AlertDialog(
            key: const Key('SDK-F03-dialog'),
            title: title,
            content: content,
            actions: <Widget>[
              m.TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Close'),
              ),
            ],
          ),
        );
      case CatalogSet.cupertino:
        await c.showCupertinoDialog<void>(
          context: context,
          builder: (context) => c.CupertinoAlertDialog(
            key: const Key('SDK-F03-dialog'),
            title: title,
            content: content,
            actions: <Widget>[
              c.CupertinoDialogAction(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Close'),
              ),
            ],
          ),
        );
    }
  }

  void _togglePortal() {
    setState(_portal.toggle);
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final line = AppType.bodyMedium.copyWith(color: palette.onSurface);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const Caption('Around a widget with no render object of its own'),
        RRMask(
          key: const Key('SDK-F03-no-box'),
          child: DefaultTextStyle.merge(
            style: const TextStyle(fontStyle: FontStyle.italic),
            child: Text(
              'A text under a DefaultTextStyle, which paints nothing',
              style: line,
            ),
          ),
        ),
        const Caption('Around a sliver'),
        SizedBox(
          height: 140,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.small),
            child: ColoredBox(
              color: palette.surfaceContainerLow,
              child: CustomScrollView(
                key: const Key('SDK-F03-slivers'),
                slivers: <Widget>[
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(
                        'Not marked: a sliver of one box',
                        style: line,
                      ),
                    ),
                  ),
                  RRMask(
                    key: const Key('SDK-F03-sliver'),
                    child: SliverList.builder(
                      itemCount: 6,
                      itemBuilder: (context, index) => Padding(
                        padding: const EdgeInsetsDirectional.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        child: Text(
                          'In RRMask: sliver row ${index + 1}',
                          style: line,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const Caption('In every third row of a ListView.builder'),
        SizedBox(
          height: 200,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.small),
            child: ColoredBox(
              color: palette.surfaceContainerLow,
              child: ListView.builder(
                key: const Key('SDK-F03-list'),
                itemCount: 30,
                itemExtent: 44,
                itemBuilder: (context, index) {
                  final content = Padding(
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: 16,
                    ),
                    child: Row(
                      children: <Widget>[
                        Expanded(child: Text('Row ${index + 1}', style: line)),
                        Text(
                          index % 3 == 0 ? 'in RRMask' : 'no marker',
                          style: AppType.labelSmall.copyWith(
                            color: palette.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  );
                  return index % 3 == 0
                      ? RRMask(key: Key('SDK-F03-row-$index'), child: content)
                      : content;
                },
              ),
            ),
          ),
        ),
        const Caption('Around a button that opens a dialog'),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: RRMask(
            key: const Key('SDK-F03-dialog-marker'),
            child: SetButton(
              key: const Key('SDK-F03-dialog-open'),
              label: 'Open the dialog',
              onPressed: _openDialog,
            ),
          ),
        ),
        Readout('Dialogs opened: $_dialogs'),
        const Caption(
          'Around an OverlayPortal, whose child is painted elsewhere',
        ),
        RRMask(
          key: const Key('SDK-F03-portal'),
          child: OverlayPortal(
            controller: _portal,
            overlayChildBuilder: (context) => PositionedDirectional(
              start: 24,
              end: 24,
              bottom: 32,
              child: _PortalCard(onClose: _togglePortal),
            ),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: SetButton(
                key: const Key('SDK-F03-portal-toggle'),
                label: _portal.isShowing
                    ? 'Hide the overlay child'
                    : 'Show the overlay child',
                onPressed: _togglePortal,
              ),
            ),
          ),
        ),
        Readout(
          'Overlay child: ${_portal.isShowing ? 'shown' : 'hidden'}',
          key: const Key('SDK-F03-portal-state'),
        ),
        const Caption('Around a Hero, which flies to the next screen'),
        Row(
          children: <Widget>[
            const RRMask(
              key: Key('SDK-F03-hero-marker'),
              child: Hero(tag: 'SDK-F03-hero', child: HeroTile(size: 56)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: DemoButton(id: 'SDK-F03-hero', label: 'Fly the Hero'),
            ),
          ],
        ),
        const Caption('Around a web view'),
        const RRMask(
          key: Key('SDK-F03-web'),
          child: SmallWebView(
            html: _maskedPage,
            height: 120,
            key: Key('SDK-F03-web-view'),
          ),
        ),
        const Caption('Around a native view'),
        const RRMask(
          key: Key('SDK-F03-native'),
          child: NativeLabel(
            text: 'A native label inside RRMask.',
            key: Key('SDK-F03-native-view'),
          ),
        ),
      ],
    );
  }
}

/// A page of the app's own for the web view of SDK-F03, so it needs no network.
const String _maskedPage = '''<!DOCTYPE html>
<html><head><meta name="viewport" content="width=device-width, initial-scale=1">
<style>body{font-family:-apple-system,Roboto,sans-serif;margin:12px;color:#121212;background:#FAF7F2}</style>
</head><body><h3>Order 1042</h3><p>Masked by the marker around this web view.</p></body></html>''';

/// The card the OverlayPortal of SDK-F03 shows in the overlay.
class _PortalCard extends StatelessWidget {
  const _PortalCard({required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return DecoratedBox(
      key: const Key('SDK-F03-portal-child'),
      decoration: BoxDecoration(
        color: palette.inverseSurface,
        borderRadius: BorderRadius.circular(AppRadius.medium),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Text(
                'The child of the OverlayPortal, painted in the overlay, outside the marker.',
                style: AppType.bodyMedium.copyWith(
                  color: palette.inverseOnSurface,
                ),
              ),
            ),
            GestureDetector(
              onTap: onClose,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Text(
                  'Close',
                  style: AppType.labelLarge.copyWith(
                    color: palette.accentOnInverse,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The tile the Hero of SDK-F03 carries.
class HeroTile extends StatelessWidget {
  const HeroTile({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: palette.accentContainer,
        borderRadius: BorderRadius.circular(size / 4),
      ),
      child: Text(
        '1042',
        style: AppType.labelLarge.copyWith(
          color: palette.onAccentContainer,
          fontSize: size / 4,
        ),
      ),
    );
  }
}

/// The screen the Hero of SDK-F03 flies to.
class HeroScreen extends StatelessWidget {
  const HeroScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: RRMask(
        child: Hero(tag: 'SDK-F03-hero', child: HeroTile(size: 200)),
      ),
    );
  }
}

/// SDK-F04: a picture from a provider of the app's own, with its URL set on `RRImageUrl`.
class SdkF04 extends StatelessWidget {
  const SdkF04({super.key});

  @override
  Widget build(BuildContext context) {
    final url = demoImage('catalog-photo-01') ?? '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Caption('Without the marker: the SDK finds no URL'),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.small),
          child: Image(
            key: const Key('SDK-F04-bare'),
            image: SlotImage('catalog-photo-01'),
            width: 120,
            height: 120,
            fit: BoxFit.cover,
            errorBuilder: _failed,
          ),
        ),
        const Caption('With RRImageUrl'),
        RRImageUrl(
          key: const Key('SDK-F04-marked'),
          url: url,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.small),
            child: Image(
              image: SlotImage('catalog-photo-01'),
              width: 120,
              height: 120,
              fit: BoxFit.cover,
              errorBuilder: _failed,
            ),
          ),
        ),
        Readout('URL on the marker: $url', key: const Key('SDK-F04-url')),
      ],
    );
  }
}

/// What SDK-F04 shows in place of a picture that did not load.
Widget _failed(BuildContext context, Object error, StackTrace? stack) {
  final palette = Palette.of(context);
  return SizedBox(
    width: 120,
    height: 120,
    child: ColoredBox(
      color: palette.surfaceContainerHigh,
      child: Center(
        child: Text(
          'Not loaded',
          style: AppType.bodySmall.copyWith(color: palette.onSurfaceVariant),
        ),
      ),
    ),
  );
}

/// A picture provider of the app's own. It takes a slot, not a URL, and keeps the URL to
/// itself, so a recorder that reads the providers it knows finds nothing to read here.
@immutable
class SlotImage extends ImageProvider<SlotImage> {
  const SlotImage(this.slot);

  final String slot;

  @override
  Future<SlotImage> obtainKey(ImageConfiguration configuration) {
    return SynchronousFuture<SlotImage>(this);
  }

  @override
  ImageStreamCompleter loadImage(SlotImage key, ImageDecoderCallback decode) {
    return _ForwardingCompleter(
      NetworkImage(demoImage(key.slot) ?? '').resolve(ImageConfiguration.empty),
    );
  }

  @override
  bool operator ==(Object other) => other is SlotImage && other.slot == slot;

  @override
  int get hashCode => slot.hashCode;
}

/// Passes on the frames and errors of another image stream.
class _ForwardingCompleter extends ImageStreamCompleter {
  _ForwardingCompleter(this._source) {
    _listener = ImageStreamListener(
      (image, synchronousCall) => setImage(image),
      onError: (error, stack) => reportError(exception: error, stack: stack),
    );
    _source.addListener(_listener);
  }

  final ImageStream _source;
  late final ImageStreamListener _listener;

  @override
  void onDisposed() {
    _source.removeListener(_listener);
    super.onDisposed();
  }
}
