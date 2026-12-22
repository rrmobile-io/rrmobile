import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart' as m;
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../shell/controls.dart';
import '../../catalog_set.dart';
import '../../row.dart';
import 'common.dart';

// Overlays that are not Flutter's: screens the system draws over the app, and the menus over
// a text selection.

/// The page OVL-14 shares and opens.
final Uri _site = Uri.parse('https://www.rrmobile.io');

/// OVL-14: screens the system shows over the app: the share sheet, the photo picker, the
/// camera and its permission question, the file dialog and the in-app browser. Each call is
/// in a try, because not every platform has every plugin, and a test runs with none.
class Ovl14 extends StatefulWidget {
  const Ovl14({super.key});

  @override
  State<Ovl14> createState() => _Ovl14State();
}

class _Ovl14State extends State<Ovl14> {
  String _result = 'Result: nothing yet';

  Future<void> _run(String what, Future<String> Function() call) async {
    setState(() => _result = '$what: opening');
    String text;
    try {
      text = '$what: ${await call()}';
    } catch (error) {
      final message = error.toString().split('\n').first;
      text =
          '$what failed: ${message.length > 120 ? '${message.substring(0, 120)}…' : message}';
    }
    if (mounted) {
      setState(() => _result = text);
    }
  }

  /// Where the share sheet points from on an iPad and a Mac: the button that opened it.
  Rect? _origin(BuildContext buttonContext) {
    final box = buttonContext.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) {
      return null;
    }
    return box.localToGlobal(Offset.zero) & box.size;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const PlatformNote(
          'The system draws these, not Flutter. The share sheet is on Android, iOS, macOS and the '
          'web where the browser has one; Windows and Linux open an e-mail. The photo picker is on '
          'Android, iOS and the web, and on desktop opens the file dialog. The camera is on '
          'Android and iOS, which ask for permission the first time on iOS. The file dialog is on '
          'every platform. The in-app browser is on Android and iOS; elsewhere the browser opens.',
        ),
        const SizedBox(height: 10),
        SampleRow(
          spacing: 8,
          children: <Widget>[
            Builder(
              builder: (buttonContext) => OpenButton(
                id: 'OVL-14',
                label: 'Share',
                onPressed: () => _run('Share', () async {
                  final result = await SharePlus.instance.share(
                    ShareParams(
                      uri: _site,
                      sharePositionOrigin: _origin(buttonContext),
                    ),
                  );
                  return result.status.name;
                }),
              ),
            ),
            OpenButton(
              id: 'OVL-14',
              name: 'photos',
              label: 'Pick a photo',
              onPressed: () => _run('Photo', () async {
                final file = await ImagePicker().pickImage(
                  source: ImageSource.gallery,
                );
                return file == null ? 'cancelled' : 'picked ${file.name}';
              }),
            ),
            OpenButton(
              id: 'OVL-14',
              name: 'camera',
              label: 'Camera',
              onPressed: () => _run('Camera', () async {
                final file = await ImagePicker().pickImage(
                  source: ImageSource.camera,
                );
                return file == null ? 'cancelled' : 'took ${file.name}';
              }),
            ),
            OpenButton(
              id: 'OVL-14',
              name: 'files',
              label: 'Pick a file',
              onPressed: () => _run('File', () async {
                final file = await openFile();
                return file == null ? 'cancelled' : 'picked ${file.name}';
              }),
            ),
            OpenButton(
              id: 'OVL-14',
              name: 'browser',
              label: 'Open in the browser',
              onPressed: () => _run('Browser', () async {
                final opened = await launchUrl(
                  _site,
                  mode: LaunchMode.inAppBrowserView,
                );
                return opened ? 'opened' : 'not opened';
              }),
            ),
          ],
        ),
        Readout(_result, key: const Key('OVL-14-result')),
      ],
    );
  }
}

/// OVL-F01: the toolbar over a selection, in a field and in a text: the default one, one with
/// a button of the app's own, the mobile and the desktop toolbars by name, the spell check
/// suggestions, the system's own menu on iOS, and on the web the browser's menu.
class OvlF01 extends StatefulWidget {
  const OvlF01({super.key, required this.set});

  final CatalogSet set;

  @override
  State<OvlF01> createState() => _OvlF01State();
}

enum _Toolbar { adaptive, mobile, desktop }

class _OvlF01State extends State<OvlF01> {
  final TextEditingController _plain = TextEditingController(
    text: 'Select a word in this field',
  );
  final TextEditingController _own = TextEditingController(
    text: 'Long press or right click here',
  );
  final TextEditingController _spell = TextEditingController(
    text: 'A mispeled word',
  );
  final TextEditingController _system = TextEditingController(
    text: 'The menu iOS draws itself',
  );
  _Toolbar _toolbar = _Toolbar.adaptive;
  bool _browserMenu = true;
  String _result = 'Own button: not used yet';

  @override
  void dispose() {
    _plain.dispose();
    _own.dispose();
    _spell.dispose();
    _system.dispose();
    if (kIsWeb && !_browserMenu) {
      // Gives the rest of the app its browser menu back.
      BrowserContextMenu.enableContextMenu();
    }
    super.dispose();
  }

  void _countWords(EditableTextState state) {
    final words = state.textEditingValue.text
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .length;
    state.hideToolbar();
    setState(() => _result = 'Own button: $words words');
  }

  /// The toolbar of the second field, with a Count words button of the app's own, built as
  /// the choice above it says.
  Widget _ownToolbar(BuildContext context, EditableTextState state) {
    final anchors = state.contextMenuAnchors;
    // The app's own button comes first, so a toolbar that moves extra buttons into an
    // overflow menu still shows it.
    final items = <ContextMenuButtonItem>[
      ContextMenuButtonItem(
        label: 'Count words',
        onPressed: () => _countWords(state),
      ),
      ...state.contextMenuButtonItems,
    ];
    final Widget toolbar = switch ((widget.set, _toolbar)) {
      (CatalogSet.material, _Toolbar.adaptive) =>
        m.AdaptiveTextSelectionToolbar.buttonItems(
          anchors: anchors,
          buttonItems: items,
        ),
      (CatalogSet.material, _Toolbar.mobile) => m.TextSelectionToolbar(
        anchorAbove: anchors.primaryAnchor,
        anchorBelow: anchors.secondaryAnchor ?? anchors.primaryAnchor,
        children: <Widget>[
          for (var i = 0; i < items.length; i++)
            m.TextSelectionToolbarTextButton(
              padding: m.TextSelectionToolbarTextButton.getPadding(
                i,
                items.length,
              ),
              onPressed: items[i].onPressed,
              child: Text(
                m.AdaptiveTextSelectionToolbar.getButtonLabel(
                  context,
                  items[i],
                ),
              ),
            ),
        ],
      ),
      (CatalogSet.material, _Toolbar.desktop) => m.DesktopTextSelectionToolbar(
        anchor: anchors.primaryAnchor,
        children: <Widget>[
          for (final item in items)
            m.DesktopTextSelectionToolbarButton.text(
              context: context,
              onPressed: item.onPressed,
              text: m.AdaptiveTextSelectionToolbar.getButtonLabel(
                context,
                item,
              ),
            ),
        ],
      ),
      (CatalogSet.cupertino, _Toolbar.adaptive) =>
        c.CupertinoAdaptiveTextSelectionToolbar.buttonItems(
          anchors: anchors,
          buttonItems: items,
        ),
      (CatalogSet.cupertino, _Toolbar.mobile) =>
        c.CupertinoTextSelectionToolbar(
          anchorAbove: anchors.primaryAnchor,
          anchorBelow: anchors.secondaryAnchor ?? anchors.primaryAnchor,
          children: <Widget>[
            for (final item in items)
              c.CupertinoTextSelectionToolbarButton.buttonItem(
                buttonItem: item,
              ),
          ],
        ),
      (CatalogSet.cupertino, _Toolbar.desktop) =>
        c.CupertinoDesktopTextSelectionToolbar(
          anchor: anchors.primaryAnchor,
          children: <Widget>[
            for (final item in items)
              c.CupertinoDesktopTextSelectionToolbarButton.buttonItem(
                buttonItem: item,
              ),
          ],
        ),
    };
    return KeyedSubtree(key: const Key('OVL-F01-toolbar'), child: toolbar);
  }

  Widget _field(
    Key key,
    TextEditingController controller, {
    EditableTextContextMenuBuilder? menu,
    SpellCheckConfiguration? spellCheck,
  }) {
    return switch (widget.set) {
      CatalogSet.material => m.TextField(
        key: key,
        controller: controller,
        contextMenuBuilder: menu ?? _defaultMaterialMenu,
        spellCheckConfiguration: spellCheck,
      ),
      CatalogSet.cupertino => c.CupertinoTextField(
        key: key,
        controller: controller,
        contextMenuBuilder: menu ?? _defaultCupertinoMenu,
        spellCheckConfiguration: spellCheck,
      ),
    };
  }

  static Widget _defaultMaterialMenu(
    BuildContext context,
    EditableTextState state,
  ) => m.AdaptiveTextSelectionToolbar.editableText(editableTextState: state);

  static Widget _defaultCupertinoMenu(
    BuildContext context,
    EditableTextState state,
  ) => c.CupertinoAdaptiveTextSelectionToolbar.editableText(
    editableTextState: state,
  );

  Widget _selectableText() {
    const text = Text(
      'This paragraph is a text, not a field. Select a word in it to see the toolbar.',
    );
    return switch (widget.set) {
      CatalogSet.material => const m.SelectionArea(
        key: Key('OVL-F01-text'),
        child: text,
      ),
      CatalogSet.cupertino => SelectableRegion(
        key: const Key('OVL-F01-text'),
        selectionControls: c.cupertinoTextSelectionHandleControls,
        contextMenuBuilder: (context, state) =>
            c.CupertinoAdaptiveTextSelectionToolbar.buttonItems(
              anchors: state.contextMenuAnchors,
              buttonItems: state.contextMenuButtonItems,
            ),
        child: text,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final spellCheckReady =
        !kIsWeb &&
        WidgetsBinding
            .instance
            .platformDispatcher
            .nativeSpellCheckServiceDefined;
    final systemMenuReady = SystemContextMenu.isSupported(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Caption('The default toolbar, in a field'),
        _field(const Key('OVL-F01-field'), _plain),
        const Caption('In a text'),
        _selectableText(),
        const Caption('A field whose toolbar has a button of the app\'s own'),
        _ToolbarChoice(
          value: _toolbar,
          onChanged: (value) => setState(() => _toolbar = value),
        ),
        const SizedBox(height: 8),
        _field(const Key('OVL-F01-own'), _own, menu: _ownToolbar),
        Readout(_result, key: const Key('OVL-F01-result')),
        const Caption('Spell check suggestions'),
        if (spellCheckReady)
          _field(
            const Key('OVL-F01-spell'),
            _spell,
            spellCheck: const SpellCheckConfiguration(),
          )
        else
          PlatformNote(
            '$platformLabel has no spell check service Flutter can use. Android and iOS have one.',
          ),
        const Caption('SystemContextMenu: the edit menu iOS draws'),
        if (systemMenuReady)
          _field(
            const Key('OVL-F01-system'),
            _system,
            menu: (context, state) =>
                SystemContextMenu.editableText(editableTextState: state),
          )
        else
          PlatformNote(
            'The system\'s own edit menu needs iOS 16 or later; $platformLabel shows Flutter\'s.',
          ),
        const Caption('The browser\'s own menu'),
        if (kIsWeb)
          RowSwitch(
            label: 'The browser shows its own menu on a right click',
            value: _browserMenu,
            onChanged: (value) {
              setState(() => _browserMenu = value);
              if (value) {
                BrowserContextMenu.enableContextMenu();
              } else {
                BrowserContextMenu.disableContextMenu();
              }
            },
          )
        else
          PlatformNote(
            'Only the web has a browser menu; $platformLabel has none.',
          ),
      ],
    );
  }
}

/// The choice of toolbar for OVL-F01's second field.
class _ToolbarChoice extends StatelessWidget {
  const _ToolbarChoice({required this.value, required this.onChanged});

  final _Toolbar value;
  final ValueChanged<_Toolbar> onChanged;

  @override
  Widget build(BuildContext context) {
    return SetChoice<_Toolbar>(
      value: value,
      options: const <_Toolbar, String>{
        _Toolbar.adaptive: 'Adaptive',
        _Toolbar.mobile: 'Mobile',
        _Toolbar.desktop: 'Desktop',
      },
      onChanged: onChanged,
    );
  }
}
