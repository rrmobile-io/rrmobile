import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../../data/demo_images.dart';
import '../../../sdk/markers.dart';
import '../../../shell/controls.dart';
import '../../../theme/palette.dart';
import '../../../theme/type.dart';
import '../../row.dart';
import 'tiles.dart';

/// GFX-03: pictures loaded by URL, with every loader the list names, and what each shows
/// while it loads and when it fails.
class Gfx03 extends StatefulWidget {
  const Gfx03({super.key});

  @override
  State<Gfx03> createState() => _Gfx03State();
}

class _Gfx03State extends State<Gfx03> {
  /// Each press of the reload button makes new widgets, which start new loads.
  int _attempt = 1;

  /// What each sample last reported, by its key.
  final Map<String, String> _states = <String, String>{};

  void _report(String tag, String state) {
    if (_states[tag] == state) {
      return;
    }
    // The builders report during a build, so the readout changes on the next frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() => _states[tag] = state);
      }
    });
  }

  /// A builder for `Image.loadingBuilder` that reports the progress and shows it as text.
  ImageLoadingBuilder _loading(String tag) {
    return (context, child, progress) {
      if (progress == null) {
        _report(tag, 'loaded');
        return child;
      }
      final total = progress.expectedTotalBytes;
      final percent = total == null || total == 0
          ? null
          : (progress.cumulativeBytesLoaded * 100 / total).round();
      _report(tag, 'loading');
      return GfxSlot(percent == null ? 'Loading' : 'Loading $percent%');
    };
  }

  ImageErrorWidgetBuilder _error(String tag) {
    return (context, error, stack) {
      _report(tag, 'failed');
      return const GfxSlot('Could not load', error: true);
    };
  }

  Widget _tile(String tag, String label, Widget child, {double width = 150}) {
    return SizedBox(
      width: width,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          GfxTile(
            tileKey: Key(tag),
            label: label,
            width: width,
            height: 100,
            child: child,
          ),
          Text(
            'State: ${_states[tag] ?? 'not started'}',
            key: Key('$tag-state'),
            style: AppType.bodySmall.copyWith(
              color: Palette.of(context).onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final photo = demoImage('catalog-photo-01')!;
    final slow = demoImage('catalog-slow-01')!;
    final missing = demoImage('catalog-missing-01')!;
    final notImage = demoImage('catalog-notimage-01')!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: SetButton(
            key: const Key('GFX-03-reload'),
            label: 'Load them all again',
            onPressed: () => setState(() {
              _attempt += 1;
              _states.clear();
              // Forget the pictures, so the loads really start again.
              PaintingBinding.instance.imageCache.clear();
            }),
          ),
        ),
        Readout('Attempt: $_attempt'),
        const SizedBox(height: 8),
        KeyedSubtree(
          key: ValueKey<int>(_attempt),
          child: SampleRow(
            children: <Widget>[
              _tile(
                'GFX-03-network',
                'Image.network',
                Image.network(
                  photo,
                  fit: BoxFit.contain,
                  loadingBuilder: _loading('GFX-03-network'),
                  errorBuilder: _error('GFX-03-network'),
                ),
              ),
              _tile(
                'GFX-03-slow',
                'Held back 3 seconds: a loading builder',
                Image.network(
                  slow,
                  fit: BoxFit.cover,
                  loadingBuilder: _loading('GFX-03-slow'),
                  errorBuilder: _error('GFX-03-slow'),
                ),
              ),
              _tile(
                'GFX-03-provider',
                'Image with a NetworkImage',
                Image(
                  image: NetworkImage(photo),
                  fit: BoxFit.contain,
                  loadingBuilder: _loading('GFX-03-provider'),
                  errorBuilder: _error('GFX-03-provider'),
                ),
              ),
              _tile(
                'GFX-03-fade',
                'FadeInImage, a bundled placeholder',
                FadeInImage.assetNetwork(
                  placeholder: GfxAssets.pattern,
                  image: slow,
                  fit: BoxFit.cover,
                  imageErrorBuilder: _error('GFX-03-fade'),
                ),
              ),
              _tile(
                'GFX-03-resize',
                'ResizeImage, decoded 60 pixels wide',
                // ResizeImage hides the URL inside the provider it wraps.
                RRImageUrl(
                  url: photo,
                  child: Image(
                    image: ResizeImage(NetworkImage(photo), width: 60),
                    fit: BoxFit.contain,
                    loadingBuilder: _loading('GFX-03-resize'),
                    errorBuilder: _error('GFX-03-resize'),
                  ),
                ),
              ),
              _tile(
                'GFX-03-cached',
                'CachedNetworkImage',
                CachedNetworkImage(
                  imageUrl: photo,
                  fit: BoxFit.contain,
                  progressIndicatorBuilder: (context, url, progress) {
                    _report('GFX-03-cached', 'loading');
                    return const GfxSlot('Loading');
                  },
                  imageBuilder: (context, provider) {
                    _report('GFX-03-cached', 'loaded');
                    return Image(image: provider, fit: BoxFit.contain);
                  },
                  errorWidget: (context, url, error) {
                    _report('GFX-03-cached', 'failed');
                    return const GfxSlot('Could not load', error: true);
                  },
                  errorListener: (error) {},
                ),
              ),
              _tile(
                'GFX-03-cached-provider',
                'CachedNetworkImageProvider',
                RRImageUrl(
                  url: photo,
                  child: Image(
                    image: CachedNetworkImageProvider(
                      photo,
                      errorListener: (error) {},
                    ),
                    fit: BoxFit.contain,
                    loadingBuilder: _loading('GFX-03-cached-provider'),
                    errorBuilder: _error('GFX-03-cached-provider'),
                  ),
                ),
              ),
              _tile(
                'GFX-03-missing',
                'A path that does not exist',
                Image.network(
                  missing,
                  loadingBuilder: _loading('GFX-03-missing'),
                  errorBuilder: _error('GFX-03-missing'),
                ),
              ),
              _tile(
                'GFX-03-not-image',
                'An answer that is not a picture',
                Image.network(
                  notImage,
                  loadingBuilder: _loading('GFX-03-not-image'),
                  errorBuilder: _error('GFX-03-not-image'),
                ),
              ),
              _tile(
                'GFX-03-background',
                'A box with a NetworkImage background',
                DecoratedBox(
                  decoration: BoxDecoration(
                    image: DecorationImage(
                      image: NetworkImage(photo),
                      fit: BoxFit.cover,
                      onError: (error, stack) {},
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (kIsWeb)
          const Padding(
            padding: EdgeInsets.only(top: 12),
            child: PlatformNote(
              'On the web a network picture the browser will not hand to Flutter '
              'is shown as an <img> element in a platform view.',
            ),
          ),
      ],
    );
  }
}

/// GFX-04: a picture whose URL holds a secret, and one sent with a secret header.
class Gfx04 extends StatelessWidget {
  const Gfx04({super.key});

  /// A made-up header, as an app that signs its requests would send. The server ignores it.
  static const Map<String, String> _headers = <String, String>{
    'Authorization': 'Bearer demo-not-a-real-token-77b1',
  };

  @override
  Widget build(BuildContext context) {
    final url = demoImage('catalog-token-01')!;
    final plain = demoImage('catalog-photo-01')!;
    final palette = Palette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SampleRow(
          children: <Widget>[
            GfxTile(
              tileKey: const Key('GFX-04-image'),
              label: 'A token in the query',
              width: 150,
              height: 100,
              child: Image.network(
                url,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stack) =>
                    const GfxSlot('Could not load', error: true),
              ),
            ),
            GfxTile(
              tileKey: const Key('GFX-04-headers'),
              label: 'A token in a header',
              width: 150,
              height: 100,
              child: Image.network(
                plain,
                headers: _headers,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stack) =>
                    const GfxSlot('Could not load', error: true),
              ),
            ),
          ],
        ),
        const Caption('The address it is loaded from'),
        Text(
          url,
          key: const Key('GFX-04-url'),
          style: AppType.monospace.copyWith(color: palette.onSurface),
        ),
        const Caption('The header sent with the second picture'),
        Text(
          'Authorization: ${_headers['Authorization']}',
          key: const Key('GFX-04-header'),
          style: AppType.monospace.copyWith(color: palette.onSurface),
        ),
      ],
    );
  }
}
