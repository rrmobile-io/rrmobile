import 'package:flutter/widgets.dart';

/// The address of a picture, where its provider gives one (rule 47).
String? pictureUrl(ImageProvider? provider) {
  ImageProvider? inner = provider;
  for (int i = 0; i < 4 && inner is ResizeImage; i++) {
    inner = inner.imageProvider;
  }
  if (inner == null) {
    return null;
  }
  if (inner is NetworkImage) {
    return inner.url;
  }
  try {
    final dynamic other = inner;
    // ignore: avoid_dynamic_calls
    final Object? url = other.url;
    return url is String ? url : null;
  } catch (_) {
    return null;
  }
}

/// How a picture fills its box (specs/platforms/flutter.md, Images and icons, rule 1). Null
/// is `contain`.
String? pictureFit(BoxFit? fit) {
  switch (fit) {
    case BoxFit.cover:
    case BoxFit.fitWidth:
    case BoxFit.fitHeight:
      return 'cover';
    case BoxFit.fill:
      return 'fill';
    case BoxFit.contain:
    case BoxFit.none:
    case BoxFit.scaleDown:
    case null:
      return null;
  }
}
