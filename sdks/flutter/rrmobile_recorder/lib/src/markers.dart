import 'package:flutter/widgets.dart';

import 'options.dart';

/// A widget that tells the recorder something about its child and shows nothing itself. It adds
/// no render object, so it changes neither layout nor painting, and it may wrap a sliver.
///
/// What it says holds for the first thing its child paints, and everything inside that.
abstract class RRMarker extends StatelessWidget {
  const RRMarker({super.key, this.enabled = true, required this.child});

  /// False makes the marker do nothing, so an app can turn it off without changing its tree.
  final bool enabled;
  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}

/// Blocks its child: the recording holds a box of its size and nothing of what it shows. Its
/// painting code is not run.
class RRBlock extends RRMarker {
  const RRBlock({super.key, super.enabled, required super.child});
}

/// Keeps the changes of the inputs and controls inside it out of the recording.
class RRIgnore extends RRMarker {
  const RRIgnore({super.key, super.enabled, required super.child});
}

/// Masks every text and typed value inside it.
class RRMask extends RRMarker {
  const RRMask({super.key, super.enabled, required super.child});
}

/// Records the texts and typed values inside it as they are. A password is still masked,
/// unless its field is alone in the marker: nothing else inside it is a text, another input
/// or a picture.
class RRUnmask extends RRMarker {
  const RRUnmask({super.key, super.enabled, required super.child});
}

/// Gives its child an identifier, for the selectors of the options and for the people who read
/// a recording. It wins over a `Semantics` identifier and over a string `Key`.
class RRIdentifier extends RRMarker {
  const RRIdentifier({
    super.key,
    super.enabled,
    required this.identifier,
    required super.child,
  });

  final String identifier;
}

/// Gives the first image inside it an address, where the recorder cannot read one.
class RRImageUrl extends RRMarker {
  const RRImageUrl({
    super.key,
    super.enabled,
    required this.url,
    required super.child,
  });

  final String url;
}

/// Marks the web view its child shows as one whose pages are recorded, on Android and iOS.
class RRWebView extends RRMarker {
  const RRWebView({
    super.key,
    super.enabled,
    required this.options,
    required super.child,
  });

  final WebViewOptions options;
}
