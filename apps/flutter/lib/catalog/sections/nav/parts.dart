import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../../theme/palette.dart';
import '../../../theme/type.dart';
import '../../catalog_set.dart';

// Small pieces the screens of the NAV section share: the button that closes a screen, the rows
// of a long list, and the screen a Cupertino catalog shows for a screen that is Material only.

/// Closes a row's own screen and goes back to the catalog. It asks the app's root navigator,
/// so it works from inside a navigator of the screen's own.
void closeDemo(BuildContext context) {
  Navigator.of(context, rootNavigator: true).maybePop();
}

/// The button that closes a row's own screen: an icon button in Material, a text button in
/// Cupertino.
class DemoCloseButton extends StatelessWidget {
  const DemoCloseButton({super.key, required this.set, required this.id});

  final CatalogSet set;

  /// The screen's ID; the button's key is the ID and `-close`.
  final String id;

  @override
  Widget build(BuildContext context) {
    return switch (set) {
      CatalogSet.material => m.IconButton(
        key: Key('$id-close'),
        tooltip: 'Close',
        icon: const Icon(m.Icons.close),
        onPressed: () => closeDemo(context),
      ),
      CatalogSet.cupertino => c.CupertinoButton(
        key: Key('$id-close'),
        padding: EdgeInsets.zero,
        onPressed: () => closeDemo(context),
        child: const Text('Close'),
      ),
    };
  }
}

/// The made-up items of the section's lists.
String itemLabel(int index) => 'Item ${index + 1}';

/// One row of a long list: a list tile of the set.
Widget listRow(CatalogSet set, int index, {VoidCallback? onTap}) {
  return switch (set) {
    CatalogSet.material => m.ListTile(
      leading: m.CircleAvatar(child: Text('${index + 1}')),
      title: Text(itemLabel(index)),
      subtitle: const Text('A row of the list'),
      onTap: onTap,
    ),
    CatalogSet.cupertino => c.CupertinoListTile(
      leading: const Icon(c.CupertinoIcons.doc_text),
      title: Text(itemLabel(index)),
      subtitle: const Text('A row of the list'),
      onTap: onTap,
    ),
  };
}

/// A long list, as the body of a screen.
class LongList extends StatelessWidget {
  const LongList({super.key, required this.set, this.count = 40, this.listKey});

  final CatalogSet set;
  final int count;
  final Key? listKey;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      key: listKey,
      itemCount: count,
      itemBuilder: (context, index) => listRow(set, index),
    );
  }
}

/// A long list, as slivers under a sliver bar.
Widget longSliverList(CatalogSet set, {int count = 40}) {
  return SliverList.builder(
    itemCount: count,
    itemBuilder: (context, index) => listRow(set, index),
  );
}

/// What the Cupertino catalog shows for a screen that only the Material catalog has a button
/// for. The screen is listed once for both sets, so a link to it still opens something.
class MaterialOnlyScreen extends StatelessWidget {
  const MaterialOnlyScreen({super.key, required this.id, required this.title});

  final String id;
  final String title;

  @override
  Widget build(BuildContext context) {
    return c.CupertinoPageScaffold(
      navigationBar: c.CupertinoNavigationBar(
        leading: DemoCloseButton(set: CatalogSet.cupertino, id: id),
        middle: Text(title),
      ),
      child: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Text(
              'This screen is in the Material catalog only.',
              textAlign: TextAlign.center,
              style: AppType.bodyLarge.copyWith(
                color: Palette.of(context).onSurfaceVariant,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A line of text on a row's own screen, in the app's own colors.
class ScreenText extends StatelessWidget {
  const ScreenText(this.text, {super.key, this.style});

  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: (style ?? AppType.bodyMedium).copyWith(
        color: Palette.of(context).onSurface,
      ),
    );
  }
}

/// Lays its child out as if the window were [width] wide. When the width is more than the
/// room there is, the child is scaled down to fit, so a phone can show a tablet's layout.
class WidthFrame extends StatelessWidget {
  const WidthFrame({super.key, required this.width, required this.child});

  final double width;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final room = constraints.maxWidth;
        final height = constraints.maxHeight;
        if (width <= room) {
          return Align(
            alignment: AlignmentDirectional.topStart,
            child: SizedBox(width: width, height: height, child: child),
          );
        }
        return FittedBox(
          fit: BoxFit.contain,
          alignment: AlignmentDirectional.topStart,
          child: SizedBox(
            width: width,
            height: height * width / room,
            child: MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(size: Size(width, height * width / room)),
              child: child,
            ),
          ),
        );
      },
    );
  }
}
