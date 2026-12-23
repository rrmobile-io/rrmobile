import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/widgets.dart';

import '../../sdk/markers.dart';
import '../../theme/palette.dart';
import '../data/shop_data.dart';
import 'shop_icons.dart';

/// A network photo of the shop, loaded and kept with `cached_network_image`. The product
/// renders have transparent backgrounds, so the photo sits on a soft backdrop, which is also
/// the box that shows while it loads; a photo that fails shows the same box with a picture
/// icon. It fills the space it is given: the caller sets the size, usually with an
/// [AspectRatio].
///
/// Give it a [url] (from [productPhotos] or [shopImage]), or a [slot] such as `hero-01`. With
/// [heroTag] the photo flies between screens; use the tag of [productHeroTag] in shop_routes
/// on both ends. The SDK is told the photo's URL with [RRImageUrl], as the other apps do.
///
/// In a widget test the image cache cannot reach its plugins, so the photo stays on its
/// loading box and never throws.
///
/// Used by the product card and row, the home carousel and banners, the details pager, the
/// bag rows and the photo search.
class ShopImage extends StatelessWidget {
  const ShopImage({
    super.key,
    this.url,
    this.slot,
    this.fit = BoxFit.contain,
    this.padding = 12,
    this.borderRadius = BorderRadius.zero,
    this.heroTag,
    this.semanticLabel,
  }) : assert(url != null || slot != null, 'Give a url or a slot');

  final String? url;
  final String? slot;
  final BoxFit fit;

  /// Space between the backdrop's edge and the photo.
  final double padding;
  final BorderRadius borderRadius;
  final Object? heroTag;

  /// What a screen reader says, such as the product's name. Null for a photo that decorates.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final address = url ?? shopImage(slot!);
    final backdrop = palette.surfaceContainerHigh;
    Widget photo = address.isEmpty
        ? _Box(color: backdrop, failed: true)
        : CachedNetworkImage(
            imageUrl: address,
            fit: fit,
            fadeInDuration: const Duration(milliseconds: 200),
            placeholder: (context, url) => _Box(color: backdrop),
            errorWidget: (context, url, error) =>
                _Box(color: backdrop, failed: true),
            errorListener: (error) {},
          );
    photo = RRImageUrl(url: address, child: photo);
    if (heroTag != null) {
      photo = Hero(tag: heroTag!, child: photo);
    }
    return Semantics(
      image: semanticLabel != null,
      label: semanticLabel,
      excludeSemantics: true,
      child: ClipRRect(
        borderRadius: borderRadius,
        child: ColoredBox(
          color: backdrop,
          child: Padding(
            padding: EdgeInsets.all(padding),
            child: SizedBox.expand(child: photo),
          ),
        ),
      ),
    );
  }
}

/// A round network photo with no padding, for avatars and category chips. Used by the home
/// screen's categories, the reviews and the profile.
class ShopAvatar extends StatelessWidget {
  const ShopAvatar({super.key, required this.slot, this.size = 40});

  final String slot;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: ShopImage(
        slot: slot,
        fit: BoxFit.cover,
        padding: 0,
        borderRadius: BorderRadius.circular(size / 2),
      ),
    );
  }
}

/// The backdrop that shows while a photo loads, and with an icon when it failed.
class _Box extends StatelessWidget {
  const _Box({required this.color, this.failed = false});

  final Color color;
  final bool failed;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: color,
      child: failed
          ? Center(
              child: ShopIcon(
                ShopIcons.photo,
                color: Palette.of(context).onSurfaceVariant,
              ),
            )
          : const SizedBox.expand(),
    );
  }
}
