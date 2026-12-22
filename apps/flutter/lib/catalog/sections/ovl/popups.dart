import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../../theme/palette.dart';
import '../../../theme/type.dart';
import '../../catalog_set.dart';
import '../../row.dart';
import 'common.dart';

// The rows of popups that sit in the navigator's Overlay beside the page: a popup of the
// app's own, menus, menus with state, tips, and snackbars or toasts.

/// OVL-03: a popup anchored to a button, placed two ways. An OverlayPortal places it at
/// layout time from the button's position; a CompositedTransformFollower in an OverlayEntry
/// is placed by a LayerLink when layers are composited, so it follows the button as the
/// page scrolls.
class Ovl03 extends StatefulWidget {
  const Ovl03({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Ovl03> createState() => _Ovl03State();
}

class _Ovl03State extends State<Ovl03> {
  final OverlayPortalController _portal = OverlayPortalController();
  final LayerLink _link = LayerLink();
  OverlayEntry? _entry;
  String _result = 'Closed with: nothing yet';

  @override
  void dispose() {
    _removeEntry();
    super.dispose();
  }

  void _removeEntry() {
    _entry?.remove();
    _entry?.dispose();
    _entry = null;
  }

  void _closePortal(String how) {
    _portal.hide();
    setState(() => _result = 'Closed with: $how');
  }

  void _toggleLinked() {
    if (_entry != null) {
      _removeEntry();
      setState(() => _result = 'Closed with: the button');
      return;
    }
    final entry = OverlayEntry(
      builder: (overlayContext) => CompositedTransformFollower(
        link: _link,
        showWhenUnlinked: false,
        targetAnchor: AlignmentDirectional.bottomStart.resolve(
          Directionality.of(context),
        ),
        followerAnchor: AlignmentDirectional.topStart.resolve(
          Directionality.of(context),
        ),
        offset: const Offset(0, 8),
        child: Align(
          alignment: AlignmentDirectional.topStart,
          child: _Popup(
            key: const Key('OVL-03-popup-link'),
            set: widget.set,
            text: 'Placed by a LayerLink. Scroll the page: it moves with the button.',
            closeKey: const Key('OVL-03-close-link'),
            onClose: () {
              _removeEntry();
              setState(() => _result = 'Closed with: Close (LayerLink)');
            },
          ),
        ),
      ),
    );
    Overlay.of(context).insert(entry);
    setState(() => _entry = entry);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Caption('Placed at layout time, by OverlayPortal'),
        OverlayPortal.overlayChildLayoutBuilder(
          controller: _portal,
          overlayChildBuilder: (portalContext, info) {
            final anchor = MatrixUtils.transformRect(
              info.childPaintTransform,
              Offset.zero & info.childSize,
            );
            final width = (info.overlaySize.width - 32).clamp(0.0, 280.0);
            final left = anchor.left.clamp(
              16.0,
              info.overlaySize.width - width - 16,
            );
            return Positioned(
              left: left,
              top: anchor.bottom + 8,
              width: width,
              child: _Popup(
                key: const Key('OVL-03-popup'),
                set: widget.set,
                text: 'Placed by layout from the button\'s position.',
                closeKey: const Key('OVL-03-close'),
                onClose: () => _closePortal('Close (OverlayPortal)'),
              ),
            );
          },
          child: OpenButton(
            id: 'OVL-03',
            label: 'Show the popup',
            onPressed: () {
              if (_portal.isShowing) {
                _closePortal('the button');
              } else {
                _portal.show();
                setState(() {});
              }
            },
          ),
        ),
        const Caption('Placed when layers are composited, by a LayerLink'),
        CompositedTransformTarget(
          link: _link,
          child: OpenButton(
            id: 'OVL-03',
            name: 'link',
            label: 'Show the linked popup',
            onPressed: _toggleLinked,
          ),
        ),
        Readout(_result, key: const Key('OVL-03-result')),
      ],
    );
  }
}

/// The popup's own box: a Material surface, or a CupertinoPopupSurface.
class _Popup extends StatelessWidget {
  const _Popup({
    super.key,
    required this.set,
    required this.text,
    required this.closeKey,
    required this.onClose,
  });

  final CatalogSet set;
  final String text;
  final Key closeKey;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final content = SizedBox(
      width: 260,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Free returns',
              style: AppType.titleMedium.copyWith(color: palette.onSurface),
            ),
            const SizedBox(height: 4),
            Text(
              text,
              style: AppType.bodySmall.copyWith(
                color: palette.onSurfaceVariant,
              ),
            ),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: switch (set) {
                CatalogSet.material => m.TextButton(
                  key: closeKey,
                  onPressed: onClose,
                  child: const Text('Close'),
                ),
                CatalogSet.cupertino => c.CupertinoButton(
                  key: closeKey,
                  onPressed: onClose,
                  child: const Text('Close'),
                ),
              },
            ),
          ],
        ),
      ),
    );
    return switch (set) {
      CatalogSet.material => m.Material(
        elevation: 6,
        color: palette.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(AppRadius.medium),
        child: content,
      ),
      // An entry of the Overlay has no text style of the page above it, so it gets one here.
      CatalogSet.cupertino => c.CupertinoPopupSurface(
        child: DefaultTextStyle(
          style: c.CupertinoTheme.of(context).textTheme.textStyle,
          child: content,
        ),
      ),
    };
  }
}

/// OVL-04: a menu from a button, with a submenu, icons and a divider, and a menu on a long
/// press or a right click.
class Ovl04 extends StatefulWidget {
  const Ovl04({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Ovl04> createState() => _Ovl04State();
}

class _Ovl04State extends State<Ovl04> {
  final m.MenuController _rawController = m.MenuController();
  String _result = 'Picked: nothing yet';

  void _pick(String item) {
    if (mounted) {
      setState(() => _result = 'Picked: $item');
    }
  }

  Future<void> _showMenuAt(Offset position) async {
    final overlay =
        Overlay.of(context).context.findRenderObject()! as RenderBox;
    final picked = await m.showMenu<String>(
      context: context,
      position: RelativeRect.fromRect(
        position & const Size(1, 1),
        Offset.zero & overlay.size,
      ),
      items: const <m.PopupMenuEntry<String>>[
        m.PopupMenuItem<String>(
          key: Key('OVL-04-context-copy'),
          value: 'Copy (showMenu)',
          child: Text('Copy'),
        ),
        m.PopupMenuItem<String>(
          key: Key('OVL-04-context-paste'),
          value: 'Paste (showMenu)',
          child: Text('Paste'),
        ),
      ],
    );
    _pick(picked ?? closedOutside);
  }

  Widget _material() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Caption('MenuAnchor, with a submenu'),
        m.MenuAnchor(
          builder: (context, controller, _) => OpenButton(
            id: 'OVL-04',
            label: 'Open the menu',
            onPressed: () =>
                controller.isOpen ? controller.close() : controller.open(),
          ),
          menuChildren: <Widget>[
            m.MenuItemButton(
              key: const Key('OVL-04-copy'),
              leadingIcon: const Icon(m.Icons.copy),
              onPressed: () => _pick('Copy'),
              child: const Text('Copy'),
            ),
            m.MenuItemButton(
              key: const Key('OVL-04-share'),
              leadingIcon: const Icon(m.Icons.share),
              onPressed: () => _pick('Share'),
              child: const Text('Share'),
            ),
            const m.Divider(height: 1),
            m.SubmenuButton(
              key: const Key('OVL-04-more'),
              leadingIcon: const Icon(m.Icons.more_horiz),
              menuChildren: <Widget>[
                m.MenuItemButton(
                  key: const Key('OVL-04-move'),
                  onPressed: () => _pick('More, Move'),
                  child: const Text('Move'),
                ),
                m.MenuItemButton(
                  key: const Key('OVL-04-rename'),
                  onPressed: () => _pick('More, Rename'),
                  child: const Text('Rename'),
                ),
              ],
              child: const Text('More'),
            ),
          ],
        ),
        const Caption('PopupMenuButton'),
        m.PopupMenuButton<String>(
          key: const Key('OVL-04-open-popup'),
          tooltip: 'More actions',
          onSelected: _pick,
          onCanceled: () => _pick(closedOutside),
          itemBuilder: (_) => const <m.PopupMenuEntry<String>>[
            m.PopupMenuItem<String>(
              key: Key('OVL-04-popup-edit'),
              value: 'Edit (popup)',
              child: Text('Edit'),
            ),
            m.PopupMenuItem<String>(
              key: Key('OVL-04-popup-duplicate'),
              value: 'Duplicate (popup)',
              child: Text('Duplicate'),
            ),
            m.PopupMenuDivider(),
            m.PopupMenuItem<String>(
              key: Key('OVL-04-popup-delete'),
              value: 'Delete (popup)',
              child: Text('Delete'),
            ),
          ],
        ),
        const Caption('RawMenuAnchor, of base widgets'),
        RawMenuAnchor(
          controller: _rawController,
          overlayBuilder: (context, info) {
            final palette = Palette.of(context);
            return Positioned(
              left: info.anchorRect.left,
              top: info.anchorRect.bottom + 4,
              child: TapRegion(
                groupId: info.tapRegionGroupId,
                child: Container(
                  key: const Key('OVL-04-raw-menu'),
                  decoration: BoxDecoration(
                    color: palette.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(AppRadius.small),
                    border: Border.all(color: palette.outlineVariant),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      for (final item in <String>['Small', 'Medium', 'Large'])
                        GestureDetector(
                          key: Key('OVL-04-raw-${item.toLowerCase()}'),
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            _rawController.close();
                            _pick('$item (RawMenuAnchor)');
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 10,
                            ),
                            child: Text(
                              item,
                              style: AppType.bodyMedium.copyWith(
                                color: palette.onSurface,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            );
          },
          child: OpenButton(
            id: 'OVL-04',
            name: 'raw',
            label: 'Pick a size',
            onPressed: () => _rawController.isOpen
                ? _rawController.close()
                : _rawController.open(),
          ),
        ),
        const Caption('showMenu, on a long press or a right click'),
        _ContextTarget(
          onLongPressAt: _showMenuAt,
          onSecondaryTapAt: _showMenuAt,
          label: 'Long press or right click here',
        ),
      ],
    );
  }

  Widget _cupertino() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Caption('CupertinoMenuAnchor'),
        c.CupertinoMenuAnchor(
          builder: (context, controller, _) => OpenButton(
            id: 'OVL-04',
            label: 'Open the menu',
            onPressed: () =>
                controller.isOpen ? controller.close() : controller.open(),
          ),
          menuChildren: <Widget>[
            c.CupertinoMenuItem(
              key: const Key('OVL-04-copy'),
              trailing: const Icon(c.CupertinoIcons.doc_on_doc),
              onPressed: () => _pick('Copy'),
              child: const Text('Copy'),
            ),
            c.CupertinoMenuItem(
              key: const Key('OVL-04-share'),
              trailing: const Icon(c.CupertinoIcons.share),
              onPressed: () => _pick('Share'),
              child: const Text('Share'),
            ),
            const c.CupertinoMenuDivider(),
            c.CupertinoMenuItem(
              key: const Key('OVL-04-delete'),
              isDestructiveAction: true,
              trailing: const Icon(c.CupertinoIcons.delete),
              onPressed: () => _pick('Delete'),
              child: const Text('Delete'),
            ),
          ],
        ),
        const Caption(
          'CupertinoContextMenu, on a long press, with its preview',
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: SizedBox(
            width: 160,
            height: 100,
            child: c.CupertinoContextMenu(
              actions: <Widget>[
                c.CupertinoContextMenuAction(
                  key: const Key('OVL-04-context-copy'),
                  trailingIcon: c.CupertinoIcons.doc_on_doc,
                  onPressed: () {
                    Navigator.of(context, rootNavigator: true).pop();
                    _pick('Copy (context menu)');
                  },
                  child: const Text('Copy'),
                ),
                c.CupertinoContextMenuAction(
                  key: const Key('OVL-04-context-delete'),
                  isDestructiveAction: true,
                  trailingIcon: c.CupertinoIcons.delete,
                  onPressed: () {
                    Navigator.of(context, rootNavigator: true).pop();
                    _pick('Delete (context menu)');
                  },
                  child: const Text('Delete'),
                ),
              ],
              child: const _ContextBox(
                key: Key('OVL-04-target'),
                label: 'Long press',
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        switch (widget.set) {
          CatalogSet.material => _material(),
          CatalogSet.cupertino => _cupertino(),
        },
        Readout(_result, key: const Key('OVL-04-result')),
      ],
    );
  }
}

/// A box that reports a long press and a right click with their positions.
class _ContextTarget extends StatelessWidget {
  const _ContextTarget({
    required this.onLongPressAt,
    required this.onSecondaryTapAt,
    required this.label,
  });

  final ValueChanged<Offset> onLongPressAt;
  final ValueChanged<Offset> onSecondaryTapAt;
  final String label;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onLongPressStart: (details) => onLongPressAt(details.globalPosition),
      onSecondaryTapDown: (details) => onSecondaryTapAt(details.globalPosition),
      child: _ContextBox(key: const Key('OVL-04-target'), label: label),
    );
  }
}

class _ContextBox extends StatelessWidget {
  const _ContextBox({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Container(
      height: 100,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: palette.secondaryContainer,
        borderRadius: BorderRadius.circular(AppRadius.medium),
      ),
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: AppType.bodyMedium.copyWith(color: palette.onSecondaryContainer),
      ),
    );
  }
}

/// OVL-05: a menu with two check items and a group of three radio items.
class Ovl05 extends StatefulWidget {
  const Ovl05({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Ovl05> createState() => _Ovl05State();
}

class _Ovl05State extends State<Ovl05> {
  bool _inStock = true;
  bool _onSale = false;
  String _sort = 'Price';
  bool _compact = false;

  static const List<String> _sorts = <String>['Price', 'Newest', 'Rating'];

  String get _summary =>
      'In stock: ${_inStock ? 'on' : 'off'}, On sale: ${_onSale ? 'on' : 'off'}, Sort: $_sort, Compact: ${_compact ? 'on' : 'off'}';

  Widget _material() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        m.MenuAnchor(
          builder: (context, controller, _) => OpenButton(
            id: 'OVL-05',
            label: 'Filter and sort',
            onPressed: () =>
                controller.isOpen ? controller.close() : controller.open(),
          ),
          menuChildren: <Widget>[
            m.CheckboxMenuButton(
              key: const Key('OVL-05-in-stock'),
              value: _inStock,
              closeOnActivate: false,
              onChanged: (value) => setState(() => _inStock = value ?? false),
              child: const Text('In stock'),
            ),
            m.CheckboxMenuButton(
              key: const Key('OVL-05-on-sale'),
              value: _onSale,
              closeOnActivate: false,
              onChanged: (value) => setState(() => _onSale = value ?? false),
              child: const Text('On sale'),
            ),
            const m.Divider(height: 1),
            for (final sort in _sorts)
              m.RadioMenuButton<String>(
                key: Key('OVL-05-sort-${sort.toLowerCase()}'),
                value: sort,
                groupValue: _sort,
                closeOnActivate: false,
                onChanged: (value) => setState(() => _sort = value ?? _sort),
                child: Text(sort),
              ),
          ],
        ),
        const SizedBox(height: 8),
        m.PopupMenuButton<String>(
          key: const Key('OVL-05-open-popup'),
          tooltip: 'View',
          onSelected: (_) => setState(() => _compact = !_compact),
          itemBuilder: (_) => <m.PopupMenuEntry<String>>[
            m.CheckedPopupMenuItem<String>(
              key: const Key('OVL-05-compact'),
              value: 'compact',
              checked: _compact,
              child: const Text('Compact view'),
            ),
          ],
          child: const Padding(
            padding: EdgeInsets.all(8),
            child: Text('View (CheckedPopupMenuItem)'),
          ),
        ),
      ],
    );
  }

  Widget _cupertino() {
    Widget? check(bool on) =>
        on ? const Icon(c.CupertinoIcons.check_mark) : null;
    return c.CupertinoMenuAnchor(
      builder: (context, controller, _) => OpenButton(
        id: 'OVL-05',
        label: 'Filter and sort',
        onPressed: () =>
            controller.isOpen ? controller.close() : controller.open(),
      ),
      menuChildren: <Widget>[
        c.CupertinoMenuItem(
          key: const Key('OVL-05-in-stock'),
          leading: check(_inStock),
          requestCloseOnActivate: false,
          onPressed: () => setState(() => _inStock = !_inStock),
          child: const Text('In stock'),
        ),
        c.CupertinoMenuItem(
          key: const Key('OVL-05-on-sale'),
          leading: check(_onSale),
          requestCloseOnActivate: false,
          onPressed: () => setState(() => _onSale = !_onSale),
          child: const Text('On sale'),
        ),
        const c.CupertinoMenuDivider(),
        for (final sort in _sorts)
          c.CupertinoMenuItem(
            key: Key('OVL-05-sort-${sort.toLowerCase()}'),
            leading: check(_sort == sort),
            requestCloseOnActivate: false,
            onPressed: () => setState(() => _sort = sort),
            child: Text(sort),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        switch (widget.set) {
          CatalogSet.material => _material(),
          CatalogSet.cupertino => _cupertino(),
        },
        Readout(_summary, key: const Key('OVL-05-result')),
      ],
    );
  }
}

/// OVL-11: Material tips on a long press, on a tap and on hover, a rich one, one a button
/// shows, one with a theme of its own, and tips turned off.
class Ovl11 extends StatefulWidget {
  const Ovl11({super.key});

  @override
  State<Ovl11> createState() => _Ovl11State();
}

class _Ovl11State extends State<Ovl11> {
  final GlobalKey<m.TooltipState> _richTip = GlobalKey<m.TooltipState>();
  int _shown = 0;
  String _last = 'none';
  bool _visible = true;

  void _triggered(String which) => setState(() {
    _shown += 1;
    _last = which;
  });

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SampleRow(
          children: <Widget>[
            m.Tooltip(
              key: const Key('OVL-11-long-press'),
              message: 'Adds the item to the bag',
              onTriggered: () => _triggered('long press'),
              child: m.IconButton(
                icon: const Icon(m.Icons.shopping_bag_outlined),
                onPressed: () {},
              ),
            ),
            m.Tooltip(
              key: const Key('OVL-11-tap'),
              message: 'Shown on a tap',
              triggerMode: TooltipTriggerMode.tap,
              onTriggered: () => _triggered('tap'),
              child: const m.Chip(label: Text('Tap me')),
            ),
            m.Tooltip(
              key: const Key('OVL-11-hover'),
              message: 'Shown when the mouse is over it',
              waitDuration: const Duration(milliseconds: 300),
              onTriggered: () => _triggered('hover'),
              child: const m.Chip(label: Text('Hover')),
            ),
            m.TooltipTheme(
              data: m.TooltipThemeData(
                decoration: BoxDecoration(
                  color: palette.accent,
                  borderRadius: BorderRadius.circular(AppRadius.small),
                ),
                textStyle: AppType.bodySmall.copyWith(color: palette.onAccent),
                preferBelow: false,
              ),
              child: m.Tooltip(
                key: const Key('OVL-11-themed'),
                message: 'A tip with a TooltipTheme',
                onTriggered: () => _triggered('themed'),
                child: const m.Chip(label: Text('Themed')),
              ),
            ),
          ],
        ),
        const Caption('A rich tip, shown by a button'),
        SampleRow(
          children: <Widget>[
            m.Tooltip(
              key: _richTip,
              triggerMode: TooltipTriggerMode.manual,
              onTriggered: () => _triggered('rich'),
              richMessage: const TextSpan(
                children: <InlineSpan>[
                  WidgetSpan(
                    alignment: PlaceholderAlignment.middle,
                    child: Padding(
                      padding: EdgeInsetsDirectional.only(end: 6),
                      child: Icon(
                        m.Icons.local_shipping,
                        key: Key('OVL-11-rich-icon'),
                        size: 16,
                      ),
                    ),
                  ),
                  TextSpan(
                    text: 'Free delivery ',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  TextSpan(text: 'on orders over 50'),
                ],
              ),
              child: const m.Chip(label: Text('Delivery')),
            ),
            OpenButton(
              id: 'OVL-11',
              label: 'Show the tip',
              onPressed: () {
                if (_richTip.currentState?.ensureTooltipVisible() ?? false) {
                  _triggered('rich, by the button');
                }
              },
            ),
          ],
        ),
        const Caption('TooltipVisibility'),
        RowSwitch(
          label: 'Tips in this box are on',
          value: _visible,
          onChanged: (value) => setState(() => _visible = value),
        ),
        m.TooltipVisibility(
          visible: _visible,
          child: m.Tooltip(
            key: const Key('OVL-11-visibility'),
            message: 'Only shown while the switch is on',
            onTriggered: () => _triggered('visibility'),
            child: const m.Chip(label: Text('Long press')),
          ),
        ),
        Readout(
          'Shown: $_shown, last: $_last',
          key: const Key('OVL-11-result'),
        ),
      ],
    );
  }
}

/// OVL-12: a tip of the app's own, with a shape and an arrow the app draws, on RawTooltip.
class Ovl12 extends StatefulWidget {
  const Ovl12({super.key});

  @override
  State<Ovl12> createState() => _Ovl12State();
}

class _Ovl12State extends State<Ovl12> {
  final GlobalKey<RawTooltipState> _tip = GlobalKey<RawTooltipState>();
  int _shown = 0;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SampleRow(
          children: <Widget>[
            RawTooltip(
              key: _tip,
              semanticsTooltip: 'Sizes run small',
              triggerMode: TooltipTriggerMode.tap,
              onTriggered: () => setState(() => _shown += 1),
              tooltipBuilder: (tipContext, animation) {
                final palette = Palette.of(tipContext);
                return FadeTransition(
                  opacity: animation,
                  child: Container(
                    key: const Key('OVL-12-tip'),
                    padding: const EdgeInsets.fromLTRB(14, 18, 14, 10),
                    decoration: ShapeDecoration(
                      color: palette.inverseSurface,
                      shape: const _ArrowBubbleBorder(),
                    ),
                    child: Text(
                      'Sizes run small: pick one up.',
                      style: AppType.bodySmall.copyWith(
                        color: palette.inverseOnSurface,
                      ),
                    ),
                  ),
                );
              },
              child: const _TipAnchor(),
            ),
            OpenButton(
              id: 'OVL-12',
              label: 'Show the tip',
              onPressed: () {
                if (_tip.currentState?.ensureTooltipVisible() ?? false) {
                  setState(() => _shown += 1);
                }
              },
            ),
          ],
        ),
        Readout('Shown: $_shown', key: const Key('OVL-12-result')),
      ],
    );
  }
}

class _TipAnchor extends StatelessWidget {
  const _TipAnchor();

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Container(
      key: const Key('OVL-12-anchor'),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        border: Border.all(color: palette.outline),
        borderRadius: BorderRadius.circular(AppRadius.small),
      ),
      child: Text(
        'Size guide (tap)',
        style: AppType.bodyMedium.copyWith(color: palette.onSurface),
      ),
    );
  }
}

/// A rounded box with an arrow on top, in the middle: the shape of OVL-12's tip.
class _ArrowBubbleBorder extends ShapeBorder {
  const _ArrowBubbleBorder();

  static const double _arrow = 8;
  static const double _radius = 10;

  @override
  EdgeInsetsGeometry get dimensions => const EdgeInsets.only(top: _arrow);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect);

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    final body = Rect.fromLTRB(
      rect.left,
      rect.top + _arrow,
      rect.right,
      rect.bottom,
    );
    final middle = rect.center.dx;
    return Path()
      ..addRRect(RRect.fromRectAndRadius(body, const Radius.circular(_radius)))
      ..moveTo(middle - _arrow, body.top)
      ..lineTo(middle, rect.top)
      ..lineTo(middle + _arrow, body.top)
      ..close();
  }

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {}

  @override
  ShapeBorder scale(double t) => this;
}

/// OVL-13: Material snackbars, fixed and floating, with an action and a close icon, three in a
/// queue, and a banner at the top.
class Ovl13Material extends StatefulWidget {
  const Ovl13Material({super.key});

  @override
  State<Ovl13Material> createState() => _Ovl13MaterialState();
}

class _Ovl13MaterialState extends State<Ovl13Material> {
  String _result = 'Closed with: nothing yet';

  void _report(String how) {
    if (mounted) {
      setState(() => _result = 'Closed with: $how');
    }
  }

  void _show(m.SnackBar bar) {
    final messenger = m.ScaffoldMessenger.of(context);
    messenger.showSnackBar(bar).closed.then((reason) => _report(reason.name));
  }

  m.SnackBar _bar(
    String text, {
    m.SnackBarBehavior behavior = m.SnackBarBehavior.fixed,
    bool action = false,
    bool closeIcon = false,
  }) {
    return m.SnackBar(
      content: Text(text, key: const Key('OVL-13-snack')),
      behavior: behavior,
      showCloseIcon: closeIcon,
      duration: const Duration(seconds: 4),
      action: action
          ? m.SnackBarAction(
              key: const Key('OVL-13-action'),
              label: 'Undo',
              onPressed: () {},
            )
          : null,
    );
  }

  void _showBanner() {
    final messenger = m.ScaffoldMessenger.of(context);
    messenger
        .showMaterialBanner(
          m.MaterialBanner(
            content: const Text(
              'You are offline. The bag is saved on this device.',
              key: Key('OVL-13-banner'),
            ),
            leading: const Icon(m.Icons.wifi_off),
            actions: <Widget>[
              m.TextButton(
                key: const Key('OVL-13-banner-close'),
                onPressed: messenger.hideCurrentMaterialBanner,
                child: const Text('Dismiss'),
              ),
            ],
          ),
        )
        .closed
        .then((reason) => _report('banner, ${reason.name}'));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SampleRow(
          spacing: 8,
          children: <Widget>[
            OpenButton(
              id: 'OVL-13',
              label: 'Fixed',
              onPressed: () => _show(_bar('Added to the bag')),
            ),
            OpenButton(
              id: 'OVL-13',
              name: 'floating',
              label: 'Floating, with an action',
              onPressed: () => _show(
                _bar(
                  'Removed from the bag',
                  behavior: m.SnackBarBehavior.floating,
                  action: true,
                ),
              ),
            ),
            OpenButton(
              id: 'OVL-13',
              name: 'close',
              label: 'With a close icon',
              onPressed: () =>
                  _show(_bar('Saved to your list', closeIcon: true)),
            ),
            OpenButton(
              id: 'OVL-13',
              name: 'queue',
              label: 'Three in a queue',
              onPressed: () {
                for (final text in <String>[
                  'First of three',
                  'Second of three',
                  'Third of three',
                ]) {
                  _show(_bar(text, behavior: m.SnackBarBehavior.floating));
                }
              },
            ),
            OpenButton(
              id: 'OVL-13',
              name: 'banner',
              label: 'Banner at the top',
              onPressed: _showBanner,
            ),
          ],
        ),
        Readout(_result, key: const Key('OVL-13-result')),
      ],
    );
  }
}

/// OVL-13 under Cupertino: Cupertino has no snackbar, so the app makes a toast of its own in
/// the navigator's Overlay, as Cupertino apps do. It hides itself after three seconds, and
/// toasts asked for together show one after the other.
class Ovl13Cupertino extends StatefulWidget {
  const Ovl13Cupertino({super.key});

  @override
  State<Ovl13Cupertino> createState() => _Ovl13CupertinoState();
}

class _Ovl13CupertinoState extends State<Ovl13Cupertino> {
  final List<(String, bool)> _queue = <(String, bool)>[];
  OverlayEntry? _entry;
  Timer? _timer;
  String _result = 'Closed with: nothing yet';

  @override
  void dispose() {
    _timer?.cancel();
    _entry?.remove();
    _entry?.dispose();
    super.dispose();
  }

  void _enqueue(String text, {bool action = false}) {
    _queue.add((text, action));
    if (_entry == null) {
      _showNext();
    }
  }

  void _showNext() {
    if (_queue.isEmpty) {
      return;
    }
    final (text, action) = _queue.removeAt(0);
    final entry = OverlayEntry(
      builder: (overlayContext) => _Toast(
        text: text,
        action: action ? 'Undo' : null,
        onAction: () => _hide('Undo'),
      ),
    );
    Overlay.of(context).insert(entry);
    _entry = entry;
    _timer = Timer(const Duration(seconds: 3), () => _hide('timeout'));
  }

  void _hide(String how) {
    _timer?.cancel();
    _timer = null;
    _entry?.remove();
    _entry?.dispose();
    _entry = null;
    if (mounted) {
      setState(() => _result = 'Closed with: $how');
      _showNext();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SampleRow(
          spacing: 8,
          children: <Widget>[
            OpenButton(
              id: 'OVL-13',
              label: 'Toast',
              onPressed: () => _enqueue('Added to the bag'),
            ),
            OpenButton(
              id: 'OVL-13',
              name: 'action',
              label: 'With an action',
              onPressed: () => _enqueue('Removed from the bag', action: true),
            ),
            OpenButton(
              id: 'OVL-13',
              name: 'queue',
              label: 'Three in a queue',
              onPressed: () {
                for (final text in <String>[
                  'First of three',
                  'Second of three',
                  'Third of three',
                ]) {
                  _enqueue(text);
                }
              },
            ),
          ],
        ),
        Readout(_result, key: const Key('OVL-13-result')),
      ],
    );
  }
}

/// The toast of the app's own: a dark capsule above the bottom of the screen.
class _Toast extends StatelessWidget {
  const _Toast({
    required this.text,
    required this.action,
    required this.onAction,
  });

  final String text;
  final String? action;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Positioned.fill(
      child: DefaultTextStyle(
        style: AppType.bodyMedium.copyWith(color: palette.inverseOnSurface),
        child: SafeArea(
          child: Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 24, left: 24, right: 24),
              child: Container(
                key: const Key('OVL-13-toast'),
                padding: const EdgeInsetsDirectional.fromSTEB(18, 6, 6, 6),
                constraints: const BoxConstraints(minHeight: 44),
                decoration: BoxDecoration(
                  color: palette.inverseSurface,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Flexible(
                      child: Text(
                        text,
                        style: AppType.bodyMedium.copyWith(
                          color: palette.inverseOnSurface,
                        ),
                      ),
                    ),
                    if (action != null)
                      c.CupertinoButton(
                        key: const Key('OVL-13-toast-action'),
                        onPressed: onAction,
                        child: Text(
                          action!,
                          style: AppType.labelLarge.copyWith(
                            color: palette.accentOnInverse,
                          ),
                        ),
                      )
                    else
                      const SizedBox(width: 12, height: 32),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
