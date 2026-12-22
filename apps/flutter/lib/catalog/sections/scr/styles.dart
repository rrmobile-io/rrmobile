import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;
import 'package:two_dimensional_scrollables/two_dimensional_scrollables.dart';

import '../../../data/demo_images.dart';
import '../../../shell/controls.dart';
import '../../../theme/palette.dart';
import '../../../theme/type.dart';
import '../../catalog_set.dart';
import '../../row.dart';
import 'kit.dart';

// SCR-51 to SCR-54: list styles, edit mode, trees and effects tied to the scroll position.

// ---------------------------------------------------------------------------------------------
// SCR-51: the same rows in each Cupertino list style. Cupertino only.

class Scr51ListStyles extends StatelessWidget {
  const Scr51ListStyles({super.key});

  List<Widget> _rows(String style) => <Widget>[
    c.CupertinoListTile(
      key: Key('SCR-51-$style-notifications'),
      title: const Text('Notifications'),
      additionalInfo: const Text('On'),
      trailing: const c.CupertinoListTileChevron(),
    ),
    c.CupertinoListTile(
      key: Key('SCR-51-$style-sounds'),
      title: const Text('Sounds'),
      subtitle: const Text('Ringtone: Chime'),
      trailing: const c.CupertinoListTileChevron(),
    ),
    c.CupertinoListTile(
      key: Key('SCR-51-$style-focus'),
      title: const Text('Focus'),
      additionalInfo: const Text('Off'),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const Caption('CupertinoListSection, plain, with a header'),
        c.CupertinoListSection(
          key: const Key('SCR-51-plain-header'),
          header: const Text('Plain'),
          children: _rows('plain-header'),
        ),
        const Caption('CupertinoListSection, plain, no header'),
        c.CupertinoListSection(
          key: const Key('SCR-51-plain'),
          topMargin: 0,
          children: _rows('plain'),
        ),
        const Caption(
          'CupertinoListSection.insetGrouped, with a header and a footer',
        ),
        c.CupertinoListSection.insetGrouped(
          key: const Key('SCR-51-inset-header'),
          header: const Text('Inset grouped'),
          footer: const Text('A footer under the section.'),
          children: _rows('inset-header'),
        ),
        const Caption('CupertinoListSection.insetGrouped, no header'),
        c.CupertinoListSection.insetGrouped(
          key: const Key('SCR-51-inset'),
          children: _rows('inset'),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------------------------
// SCR-52: an edit mode with drag handles and check marks.

class Scr52EditMode extends StatefulWidget {
  const Scr52EditMode({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Scr52EditMode> createState() => _Scr52EditModeState();
}

class _Scr52EditModeState extends State<Scr52EditMode> {
  final List<int> _items = <int>[1, 2, 3, 4, 5, 6];
  final List<int> _sliverItems = <int>[1, 2, 3, 4, 5];
  final Set<int> _checked = <int>{};
  bool _editing = false;

  void _reorder(List<int> items, int from, int to) {
    setState(() => items.insert(to, items.removeAt(from)));
  }

  void _check(int item, bool? value) {
    setState(() {
      if (value ?? false) {
        _checked.add(item);
      } else {
        _checked.remove(item);
      }
    });
  }

  Widget _materialRow(BuildContext context, int index) {
    final item = _items[index];
    if (_editing) {
      return m.CheckboxListTile(
        key: Key('SCR-52-item-$item'),
        controlAffinity: m.ListTileControlAffinity.leading,
        value: _checked.contains(item),
        onChanged: (value) => _check(item, value),
        title: Text('Task $item'),
        secondary: ReorderableDragStartListener(
          key: Key('SCR-52-handle-$item'),
          index: index,
          child: const m.Icon(m.Icons.drag_handle),
        ),
      );
    }
    return ReorderableDelayedDragStartListener(
      key: Key('SCR-52-item-$item'),
      index: index,
      child: m.ListTile(
        title: Text('Task $item'),
        subtitle: _checked.contains(item) ? const Text('Checked') : null,
      ),
    );
  }

  Widget _cupertinoRow(BuildContext context, int index) {
    final palette = Palette.of(context);
    final item = _items[index];
    final tile = c.CupertinoListTile(
      backgroundColor: palette.surfaceContainerLowest,
      leading: _editing
          ? c.CupertinoCheckbox(
              key: Key('SCR-52-check-$item'),
              value: _checked.contains(item),
              onChanged: (value) => _check(item, value),
            )
          : null,
      title: Text('Task $item'),
      additionalInfo: !_editing && _checked.contains(item)
          ? const Text('Checked')
          : null,
      trailing: _editing
          ? ReorderableDragStartListener(
              key: Key('SCR-52-handle-$item'),
              index: index,
              child: const Icon(c.CupertinoIcons.line_horizontal_3),
            )
          : null,
    );
    return KeyedSubtree(
      key: Key('SCR-52-item-$item'),
      child: _editing
          ? tile
          : ReorderableDelayedDragStartListener(index: index, child: tile),
    );
  }

  @override
  Widget build(BuildContext context) {
    final list = switch (widget.set) {
      CatalogSet.material => m.ReorderableListView.builder(
        key: const Key('SCR-52-list'),
        buildDefaultDragHandles: false,
        itemCount: _items.length,
        onReorderItem: (from, to) => _reorder(_items, from, to),
        itemBuilder: _materialRow,
      ),
      CatalogSet.cupertino => ReorderableList(
        key: const Key('SCR-52-list'),
        itemCount: _items.length,
        onReorderItem: (from, to) => _reorder(_items, from, to),
        itemBuilder: _cupertinoRow,
      ),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: SetButton(
            key: const Key('SCR-52-edit'),
            label: _editing ? 'Done' : 'Edit',
            filled: _editing,
            onPressed: () => setState(() => _editing = !_editing),
          ),
        ),
        Caption(
          _editing
              ? 'Edit mode: drag a handle, tick a check mark'
              : 'Press and hold a row to drag it',
        ),
        ScrFrame(height: 300, child: list),
        Readout(
          'Order: ${_items.join(', ')} · Checked: '
          '${_checked.isEmpty ? 'none' : (_checked.toList()..sort()).join(', ')}',
          key: const Key('SCR-52-readout'),
        ),
        const Caption('SliverReorderableList, with a drag handle on each row'),
        ScrFrame(
          height: 180,
          child: CustomScrollView(
            key: const Key('SCR-52-sliver'),
            slivers: <Widget>[
              SliverReorderableList(
                itemCount: _sliverItems.length,
                onReorderItem: (from, to) => _reorder(_sliverItems, from, to),
                itemBuilder: (context, index) {
                  final item = _sliverItems[index];
                  return ScrLine(
                    key: Key('SCR-52-sliver-$item'),
                    label: 'Step $item',
                    tone: item,
                    trailing: ReorderableDragStartListener(
                      index: index,
                      child: const Padding(
                        padding: EdgeInsets.all(4),
                        child: Text('≡'),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
        Readout(
          'Steps: ${_sliverItems.join(', ')}',
          key: const Key('SCR-52-sliver-readout'),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------------------------
// SCR-53: folders that open and close, three levels deep.

/// The folders, as names and children. Each tree widget turns them into its own nodes.
class _Folder {
  const _Folder(this.name, [this.children = const <_Folder>[]]);

  final String name;
  final List<_Folder> children;
}

const List<_Folder> _folders = <_Folder>[
  _Folder('Documents', <_Folder>[
    _Folder('Invoices', <_Folder>[
      _Folder('Invoice 1001.pdf'),
      _Folder('Invoice 1002.pdf'),
    ]),
    _Folder('Letters', <_Folder>[_Folder('Welcome.txt')]),
    _Folder('Notes.txt'),
  ]),
  _Folder('Photos', <_Folder>[
    _Folder('Holiday', <_Folder>[
      _Folder('Beach 01.jpg'),
      _Folder('Beach 02.jpg'),
      _Folder('Hills.jpg'),
    ]),
    _Folder('Profile.jpg'),
  ]),
  _Folder('Music', <_Folder>[
    _Folder('Playlists', <_Folder>[_Folder('Morning.m3u')]),
  ]),
  _Folder('Read me.txt'),
];

List<TreeViewNode<String>> _viewNodes(
  List<_Folder> folders,
) => <TreeViewNode<String>>[
  for (final folder in folders)
    TreeViewNode<String>(folder.name, children: _viewNodes(folder.children)),
];

List<TreeSliverNode<String>> _sliverNodes(List<_Folder> folders) =>
    <TreeSliverNode<String>>[
      for (final folder in folders)
        TreeSliverNode<String>(
          folder.name,
          children: _sliverNodes(folder.children),
        ),
    ];

/// One line of a tree: indented by its depth, with an arrow when it has children.
class _TreeLine extends StatelessWidget {
  const _TreeLine({
    required this.id,
    required this.name,
    required this.depth,
    required this.hasChildren,
    required this.expanded,
    required this.onTap,
  });

  final String id;
  final String name;
  final int depth;
  final bool hasChildren;
  final bool expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return GestureDetector(
      key: Key('$id-${name.toLowerCase().replaceAll(' ', '-')}'),
      behavior: HitTestBehavior.opaque,
      onTap: hasChildren ? onTap : null,
      child: Padding(
        padding: EdgeInsetsDirectional.only(start: 12.0 + depth * 20, end: 12),
        child: Row(
          children: <Widget>[
            SizedBox(
              width: 20,
              child: hasChildren
                  ? AnimatedRotation(
                      turns: expanded ? 0.25 : 0,
                      duration: const Duration(milliseconds: 150),
                      child: Text(
                        '▸',
                        style: AppType.bodyMedium.copyWith(
                          color: palette.onSurfaceVariant,
                        ),
                      ),
                    )
                  : null,
            ),
            Text(
              name,
              style: (hasChildren ? AppType.labelLarge : AppType.bodyMedium)
                  .copyWith(color: palette.onSurface),
            ),
          ],
        ),
      ),
    );
  }
}

class Scr53Tree extends StatefulWidget {
  const Scr53Tree({super.key});

  @override
  State<Scr53Tree> createState() => _Scr53TreeState();
}

class _Scr53TreeState extends State<Scr53Tree> {
  final List<TreeViewNode<String>> _viewTree = _viewNodes(_folders);
  final List<TreeSliverNode<String>> _sliverTree = _sliverNodes(_folders);
  final TreeViewController _viewController = TreeViewController();
  final TreeSliverController _sliverController = TreeSliverController();
  String _last = 'none';

  void _toggled(String name, bool expanded) {
    setState(() => _last = '${expanded ? 'opened' : 'closed'} $name');
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const Caption('TreeView, from two_dimensional_scrollables'),
        ScrFrame(
          height: 220,
          child: TreeView<String>(
            key: const Key('SCR-53-treeview'),
            tree: _viewTree,
            controller: _viewController,
            onNodeToggle: (node) => _toggled(node.content, node.isExpanded),
            treeRowBuilder: (node) =>
                const TreeRow(extent: FixedTreeRowExtent(36)),
            treeNodeBuilder: (context, node, animationStyle) => _TreeLine(
              id: 'SCR-53-view',
              name: node.content,
              depth: node.depth ?? 0,
              hasChildren: node.children.isNotEmpty,
              expanded: node.isExpanded,
              onTap: () => _viewController.toggleNode(node),
            ),
          ),
        ),
        const Caption('TreeSliver, in a CustomScrollView'),
        ScrFrame(
          height: 220,
          child: CustomScrollView(
            key: const Key('SCR-53-treesliver'),
            slivers: <Widget>[
              TreeSliver<String>(
                tree: _sliverTree,
                controller: _sliverController,
                onNodeToggle: (node) =>
                    _toggled('${node.content}', node.isExpanded),
                treeRowExtentBuilder: (node, dimensions) => 36,
                treeNodeBuilder: (context, node, animationStyle) => _TreeLine(
                  id: 'SCR-53-sliver',
                  name: '${node.content}',
                  depth: node.depth ?? 0,
                  hasChildren: node.children.isNotEmpty,
                  expanded: node.isExpanded,
                  onTap: () => _sliverController.toggleNode(node),
                ),
              ),
            ],
          ),
        ),
        Readout('Last: $_last', key: const Key('SCR-53-readout')),
      ],
    );
  }
}

// ---------------------------------------------------------------------------------------------
// SCR-54: a header that shrinks and fades as the list scrolls, and photos with parallax.

class _ShrinkingHeader extends SliverPersistentHeaderDelegate {
  const _ShrinkingHeader({required this.palette});

  final Palette palette;

  @override
  double get maxExtent => 150;

  @override
  double get minExtent => 56;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final t = (shrinkOffset / (maxExtent - minExtent)).clamp(0.0, 1.0);
    return ColoredBox(
      key: const Key('SCR-54-header'),
      color: Color.lerp(
        palette.accentContainer,
        palette.surfaceContainerHighest,
        t,
      )!,
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(horizontal: 16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Collection',
              style: TextStyle(
                fontSize: 28 - 10 * t,
                fontWeight: FontWeight.w600,
                color: palette.onSurface,
              ),
            ),
            ClipRect(
              child: Align(
                alignment: AlignmentDirectional.topStart,
                heightFactor: 1 - t,
                child: Opacity(
                  opacity: 1 - t,
                  child: Text(
                    'Shrinks and fades as the list scrolls',
                    style: AppType.bodySmall.copyWith(color: palette.onSurface),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(_ShrinkingHeader oldDelegate) =>
      palette != oldDelegate.palette;
}

/// Moves a photo inside its box by where the box is in the scroll view, at paint time, so the
/// photo seems further away than the list. No widget is rebuilt as the list scrolls.
class _ParallaxDelegate extends FlowDelegate {
  _ParallaxDelegate({
    required this.scrollable,
    required this.item,
    required this.photo,
  }) : super(repaint: scrollable.position);

  final ScrollableState scrollable;
  final BuildContext item;
  final GlobalKey photo;

  @override
  BoxConstraints getConstraintsForChild(int i, BoxConstraints constraints) {
    return BoxConstraints.tightFor(width: constraints.maxWidth);
  }

  @override
  void paintChildren(FlowPaintingContext context) {
    final viewport = scrollable.context.findRenderObject();
    final box = item.findRenderObject();
    final photoBox = photo.currentContext?.findRenderObject();
    if (viewport is! RenderBox || box is! RenderBox || photoBox is! RenderBox) {
      context.paintChild(0);
      return;
    }
    final offset = box.localToGlobal(
      box.size.centerLeft(Offset.zero),
      ancestor: viewport,
    );
    final fraction = (offset.dy / scrollable.position.viewportDimension).clamp(
      0.0,
      1.0,
    );
    final rect = Alignment(
      0,
      fraction * 2 - 1,
    ).inscribe(photoBox.size, Offset.zero & context.size);
    context.paintChild(0, transform: Matrix4.translationValues(0, rect.top, 0));
  }

  @override
  bool shouldRepaint(_ParallaxDelegate oldDelegate) {
    return scrollable != oldDelegate.scrollable ||
        item != oldDelegate.item ||
        photo != oldDelegate.photo;
  }
}

class _ParallaxPhoto extends StatefulWidget {
  const _ParallaxPhoto({required this.product});

  final int product;

  @override
  State<_ParallaxPhoto> createState() => _ParallaxPhotoState();
}

class _ParallaxPhotoState extends State<_ParallaxPhoto> {
  /// The photo's box, which the delegate measures. It lives in the state, so it stays the same
  /// key from one build to the next.
  final GlobalKey _photo = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final product = widget.product;
    final url = productImage(product, 'b');
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: SizedBox(
        key: Key('SCR-54-photo-$product'),
        height: 120,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.medium),
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              Flow(
                delegate: _ParallaxDelegate(
                  scrollable: Scrollable.of(context),
                  item: context,
                  photo: _photo,
                ),
                children: <Widget>[
                  SizedBox(
                    key: _photo,
                    height: 200,
                    child: url == null
                        ? ColoredBox(color: scrTone(palette, product))
                        : Image.network(
                            url,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) =>
                                ColoredBox(color: scrTone(palette, product)),
                          ),
                  ),
                ],
              ),
              PositionedDirectional(
                start: 12,
                bottom: 10,
                child: Text(
                  'Photo $product',
                  style: AppType.titleMedium.copyWith(
                    color: const Color(0xFFFFFFFF),
                    shadows: const <Shadow>[
                      Shadow(color: Color(0x99000000), blurRadius: 4),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class Scr54ScrollEffects extends StatelessWidget {
  const Scr54ScrollEffects({super.key, required this.set});

  final CatalogSet set;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const Caption(
          'SliverPersistentHeader that shrinks, and a Flow with parallax',
        ),
        ScrFrame(
          height: 340,
          child: CustomScrollView(
            key: const Key('SCR-54-list'),
            slivers: <Widget>[
              SliverPersistentHeader(
                pinned: true,
                delegate: _ShrinkingHeader(palette: palette),
              ),
              SliverList.builder(
                itemCount: 10,
                itemBuilder: (context, index) =>
                    _ParallaxPhoto(product: index + 1),
              ),
            ],
          ),
        ),
        if (set == CatalogSet.material) ...<Widget>[
          const Caption('SliverAppBar with stretch: pull it down past its top'),
          ScrFrame(
            height: 260,
            child: CustomScrollView(
              key: const Key('SCR-54-stretch'),
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              slivers: <Widget>[
                m.SliverAppBar(
                  primary: false,
                  pinned: true,
                  stretch: true,
                  automaticallyImplyLeading: false,
                  expandedHeight: 160,
                  flexibleSpace: m.FlexibleSpaceBar(
                    stretchModes: const <m.StretchMode>[
                      m.StretchMode.zoomBackground,
                      m.StretchMode.blurBackground,
                      m.StretchMode.fadeTitle,
                    ],
                    title: const Text('Stretch'),
                    background: _StretchPhoto(palette: palette),
                  ),
                ),
                SliverList.builder(
                  itemCount: 20,
                  itemBuilder: (context, index) => ScrLine(
                    key: Key('SCR-54-stretch-${index + 1}'),
                    label: 'Line ${index + 1}',
                    tone: index,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _StretchPhoto extends StatelessWidget {
  const _StretchPhoto({required this.palette});

  final Palette palette;

  @override
  Widget build(BuildContext context) {
    final url = demoImage('catalog-photo-01');
    final fallback = ColoredBox(color: palette.accentContainer);
    if (url == null) {
      return fallback;
    }
    return Image.network(
      url,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) => fallback,
    );
  }
}
