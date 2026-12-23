import 'package:flutter/services.dart';

// The size guide, shown in a web view on the product details screen. It is the same page as
// the other example apps', bundled with the app in assets/shop/size_guide.html. The app puts
// "light" or "dark" in place of {{theme}} before loading it. Nothing is loaded from the network,
// and the page has no JavaScript.

/// Where the page is in the app's assets.
const String sizeGuideAsset = 'assets/shop/size_guide.html';

/// The size guide's HTML, ready to load, in the light or the dark theme.
Future<String> loadSizeGuideHtml({
  required bool dark,
  AssetBundle? bundle,
}) async {
  final page = await (bundle ?? rootBundle).loadString(sizeGuideAsset);
  return page.replaceAll('{{theme}}', dark ? 'dark' : 'light');
}
