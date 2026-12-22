import 'package:flutter/widgets.dart';

// Stand-ins for the privacy markers of the Flutter SDK. The SDK does not exist yet, so each
// returns its child and marks nothing. When the SDK has its markers, this file exports them
// under the same names and nothing else in the app changes.

/// Marks its child as blocked: the SDK records a box of the same size and nothing inside it.
class RRBlock extends StatelessWidget {
  const RRBlock({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}

/// Marks the inputs inside its child as ignored: what is typed into them is not recorded.
class RRIgnore extends StatelessWidget {
  const RRIgnore({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}

/// Marks its child as masked: its text is recorded as stars.
class RRMask extends StatelessWidget {
  const RRMask({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}

/// Marks its child as unmasked: its text is recorded as it is, even where the default masks it.
class RRUnmask extends StatelessWidget {
  const RRUnmask({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}

/// Names its child for the SDK's selectors and mask keywords. It wins over a `Key` and a
/// `Semantics` identifier.
class RRIdentifier extends StatelessWidget {
  const RRIdentifier({
    super.key,
    required this.identifier,
    required this.child,
  });

  final String identifier;
  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}

/// Gives the SDK the URL of the picture inside its child, for a picture whose provider has none
/// the SDK can read.
class RRImageUrl extends StatelessWidget {
  const RRImageUrl({super.key, required this.url, required this.child});

  final String url;
  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}
