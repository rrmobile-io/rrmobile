import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../../theme/palette.dart';
import '../../catalog_set.dart';
import '../../row.dart';

// Rows TXT-08 and TXT-09 of the Text section: selectable text, and a line that scrolls
// without end.

/// TXT-08: a selectable paragraph and one that is not, and a region that selects across
/// several texts with a part where selection is off. Material uses SelectableText and
/// SelectionArea; Cupertino uses SelectableRegion with the Cupertino handles and toolbar.
class Txt08 extends StatefulWidget {
  const Txt08({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Txt08> createState() => _Txt08State();
}

class _Txt08State extends State<Txt08> {
  /// Reports the selection inside the first two texts of the region.
  final SelectionListenerNotifier _listener = SelectionListenerNotifier();
  String _selected = 'Selected: nothing';
  String _range = 'Range in the first part: none';

  @override
  void initState() {
    super.initState();
    _listener.addListener(_onListener);
  }

  @override
  void dispose() {
    _listener.removeListener(_onListener);
    _listener.dispose();
    super.dispose();
  }

  void _onListener() {
    final range = _listener.registered ? _listener.selection.range : null;
    final text = range == null
        ? 'Range in the first part: none'
        : 'Range in the first part: ${range.startOffset} to ${range.endOffset}';
    // The notifier can fire while the frame is laid out, so the readout changes after it.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && text != _range) {
        setState(() => _range = text);
      }
    });
  }

  void _onSelection(SelectedContent? content) {
    final text = content == null || content.plainText.isEmpty
        ? 'Selected: nothing'
        : 'Selected: "${content.plainText.replaceAll('\n', ' ')}"';
    if (text != _selected) {
      setState(() => _selected = text);
    }
  }

  Widget _regionContent(Palette palette) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SelectionListener(
          selectionNotifier: _listener,
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'The first text of the region.',
                key: Key('TXT-08-region-first'),
              ),
              Text(
                'A second text: a drag selects across both.',
                key: Key('TXT-08-region-second'),
              ),
            ],
          ),
        ),
        SelectionContainer.disabled(
          child: Text(
            'This part is inside SelectionContainer.disabled and is skipped.',
            key: const Key('TXT-08-region-disabled'),
            style: TextStyle(color: palette.onSurfaceVariant),
          ),
        ),
        const Text(
          'The last text of the region, selectable again.',
          key: Key('TXT-08-region-last'),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        ...switch (widget.set) {
          CatalogSet.material => _material(palette),
          CatalogSet.cupertino => _cupertino(palette),
        },
        Readout(_selected, key: const Key('TXT-08-readout')),
        Readout(_range, key: const Key('TXT-08-range')),
      ],
    );
  }

  List<Widget> _material(Palette palette) {
    return <Widget>[
      const Caption('SelectableText'),
      m.SelectableText(
        'This paragraph can be selected on its own: press and hold, or drag with a mouse.',
        key: const Key('TXT-08-selectable'),
        onSelectionChanged: (selection, cause) {},
      ),
      const Caption('Text, which cannot be selected'),
      const Text(
        'This paragraph cannot be selected.',
        key: Key('TXT-08-not-selectable'),
      ),
      const Caption('DefaultSelectionStyle: the accent as the selection color'),
      DefaultSelectionStyle(
        selectionColor: palette.accentContainer,
        cursorColor: palette.accent,
        child: m.SelectableText(
          'Selected text here takes the accent container color.',
          key: const Key('TXT-08-selection-color'),
        ),
      ),
      const Caption('SelectionArea across several texts'),
      m.SelectionArea(
        key: const Key('TXT-08-region'),
        onSelectionChanged: _onSelection,
        child: _regionContent(palette),
      ),
    ];
  }

  List<Widget> _cupertino(Palette palette) {
    return <Widget>[
      const Caption('Text, which cannot be selected'),
      const Text(
        'This paragraph cannot be selected.',
        key: Key('TXT-08-not-selectable'),
      ),
      const Caption('DefaultSelectionStyle: the accent as the selection color'),
      DefaultSelectionStyle(
        selectionColor: palette.accentContainer,
        cursorColor: palette.accent,
        child: SelectableRegion(
          key: const Key('TXT-08-selection-color'),
          selectionControls: c.cupertinoTextSelectionHandleControls,
          contextMenuBuilder: _cupertinoMenu,
          child: const Text(
            'Selected text here takes the accent container color.',
          ),
        ),
      ),
      const Caption('SelectableRegion with the Cupertino controls'),
      SelectableRegion(
        key: const Key('TXT-08-region'),
        selectionControls: c.cupertinoTextSelectionHandleControls,
        contextMenuBuilder: _cupertinoMenu,
        onSelectionChanged: _onSelection,
        child: _regionContent(palette),
      ),
    ];
  }

  static Widget _cupertinoMenu(
    BuildContext context,
    SelectableRegionState state,
  ) {
    return c.CupertinoAdaptiveTextSelectionToolbar.buttonItems(
      buttonItems: state.contextMenuButtonItems,
      anchors: state.contextMenuAnchors,
    );
  }
}

/// TXT-09: one line of text that scrolls without end, behind the row's switch. Flutter has no
/// marquee, so the app moves a horizontal scroll view itself. The text is there twice, so
/// the loop has no seam.
class Txt09 extends StatefulWidget {
  const Txt09({super.key});

  @override
  State<Txt09> createState() => _Txt09State();
}

class _Txt09State extends State<Txt09> with SingleTickerProviderStateMixin {
  static const String _line =
      'Free delivery on every order this week. Returns within 30 days. '
      'New wool overshirts in four colors.';

  final ScrollController _scroll = ScrollController();
  late final AnimationController _motion = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 12),
  )..addListener(_move);
  bool _running = false;

  @override
  void dispose() {
    _motion.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _move() {
    if (!_scroll.hasClients) {
      return;
    }
    final position = _scroll.position;
    // Content is two copies of the line; one loop is one copy wide.
    final loop = (position.maxScrollExtent + position.viewportDimension) / 2;
    _scroll.jumpTo((_motion.value * loop).clamp(0.0, position.maxScrollExtent));
  }

  void _toggle(bool on) {
    setState(() => _running = on);
    if (on) {
      _motion.repeat();
    } else {
      _motion.stop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    Widget copy() => Padding(
      padding: const EdgeInsetsDirectional.only(end: 48),
      child: Text(_line, maxLines: 1, softWrap: false),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        RowSwitch(
          key: const Key('TXT-09-switch'),
          label: 'Scroll the line',
          value: _running,
          onChanged: _toggle,
        ),
        const SizedBox(height: 8),
        DecoratedBox(
          key: const Key('TXT-09-box'),
          decoration: BoxDecoration(
            color: palette.surfaceContainer,
            borderRadius: BorderRadius.circular(AppRadius.small),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: SingleChildScrollView(
              key: const Key('TXT-09-text'),
              controller: _scroll,
              scrollDirection: Axis.horizontal,
              physics: const NeverScrollableScrollPhysics(),
              child: Row(children: <Widget>[copy(), copy()]),
            ),
          ),
        ),
      ],
    );
  }
}
