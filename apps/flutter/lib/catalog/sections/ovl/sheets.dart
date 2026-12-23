import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../../shell/page_frame.dart';
import '../../../theme/palette.dart';
import '../../../theme/type.dart';
import '../../catalog_set.dart';
import '../../demo_link.dart';
import '../../row.dart';
import 'common.dart';

// The sheet rows: modal sheets, and sheets the screen stays usable under.

/// OVL-06: a sheet with a drag handle, one that grows to full height with a list inside, and
/// one with a field and the keyboard.
class Ovl06 extends StatefulWidget {
  const Ovl06({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Ovl06> createState() => _Ovl06State();
}

class _Ovl06State extends State<Ovl06> {
  String _result = 'Closed with: nothing yet';

  void _report(String? result) {
    if (mounted) {
      setState(() => _result = 'Closed with: ${result ?? closedOutside}');
    }
  }

  Widget _closeButton(BuildContext context) {
    void close() => Navigator.of(context).pop('Close');
    return switch (widget.set) {
      CatalogSet.material => m.TextButton(
        key: const Key('OVL-06-close'),
        onPressed: close,
        child: const Text('Close'),
      ),
      CatalogSet.cupertino => c.CupertinoButton(
        key: const Key('OVL-06-close'),
        onPressed: close,
        child: const Text('Close'),
      ),
    };
  }

  /// The rows of the list inside a tall sheet.
  Widget _list(BuildContext context, ScrollController? controller) {
    final palette = Palette.of(context);
    return ListView.builder(
      key: const Key('OVL-06-list'),
      controller: controller,
      itemCount: 41,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(20, 8, 8, 8),
            child: Row(
              children: <Widget>[
                const Expanded(child: PanelText('Delivery slots', title: true)),
                _closeButton(context),
              ],
            ),
          );
        }
        return Container(
          key: Key('OVL-06-slot-$index'),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: palette.outlineVariant)),
          ),
          child: Text(
            'Slot $index: ${8 + index % 12}:00 to ${9 + index % 12}:00',
            style: AppType.bodyMedium.copyWith(color: palette.onSurface),
          ),
        );
      },
    );
  }

  Future<void> _openHandle() async {
    final String? result;
    switch (widget.set) {
      case CatalogSet.material:
        result = await m.showModalBottomSheet<String>(
          context: context,
          showDragHandle: true,
          builder: (sheetContext) => SafeArea(
            key: const Key('OVL-06-sheet'),
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(24, 0, 16, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const PanelText('Pick up in store', title: true),
                  const SizedBox(height: 6),
                  const PanelText(
                    'Ready in two hours at the store you choose. Drag the handle down to close.',
                  ),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: _closeButton(sheetContext),
                  ),
                ],
              ),
            ),
          ),
        );
      case CatalogSet.cupertino:
        result = await c.showCupertinoSheet<String>(
          context: context,
          showDragHandle: true,
          scrollableBuilder: (sheetContext, controller) => ColoredBox(
            key: const Key('OVL-06-sheet'),
            color: Palette.of(sheetContext).background,
            child: _list(sheetContext, controller),
          ),
        );
    }
    _report(result);
  }

  Future<void> _openTall() async {
    final String? result;
    switch (widget.set) {
      case CatalogSet.material:
        result = await m.showModalBottomSheet<String>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          builder: (sheetContext) => DraggableScrollableSheet(
            key: const Key('OVL-06-sheet'),
            expand: false,
            initialChildSize: 0.5,
            minChildSize: 0.3,
            maxChildSize: 1,
            builder: (context, controller) => _list(context, controller),
          ),
        );
      case CatalogSet.cupertino:
        result = await Navigator.of(context, rootNavigator: true).push<String>(
          c.CupertinoSheetRoute<String>(
            topGap: 0.2,
            scrollableBuilder: (sheetContext, controller) => ColoredBox(
              key: const Key('OVL-06-sheet'),
              color: Palette.of(sheetContext).background,
              child: _list(sheetContext, controller),
            ),
          ),
        );
    }
    _report(result);
  }

  Future<void> _openField() async {
    final String? result;
    switch (widget.set) {
      case CatalogSet.material:
        result = await m.showModalBottomSheet<String>(
          context: context,
          isScrollControlled: true,
          showDragHandle: true,
          builder: (_) => const _NoteSheet(set: CatalogSet.material),
        );
      case CatalogSet.cupertino:
        result = await c.showCupertinoModalPopup<String>(
          context: context,
          builder: (_) => const _NoteSheet(set: CatalogSet.cupertino),
        );
    }
    _report(result);
  }

  @override
  Widget build(BuildContext context) {
    final cupertino = widget.set == CatalogSet.cupertino;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SampleRow(
          spacing: 8,
          children: <Widget>[
            OpenButton(
              id: 'OVL-06',
              label: cupertino ? 'showCupertinoSheet' : 'With a drag handle',
              onPressed: _openHandle,
            ),
            OpenButton(
              id: 'OVL-06',
              name: 'tall',
              label: cupertino ? 'CupertinoSheetRoute' : 'Grows to full height',
              onPressed: _openTall,
            ),
            OpenButton(
              id: 'OVL-06',
              name: 'field',
              label: cupertino ? 'Popup with a field' : 'With a field',
              onPressed: _openField,
            ),
          ],
        ),
        Readout(_result, key: const Key('OVL-06-result')),
      ],
    );
  }
}

/// A sheet with a field that takes the focus, so the keyboard comes up and the sheet moves
/// above it.
class _NoteSheet extends StatefulWidget {
  const _NoteSheet({required this.set});

  final CatalogSet set;

  @override
  State<_NoteSheet> createState() => _NoteSheetState();
}

class _NoteSheetState extends State<_NoteSheet> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() => Navigator.of(context).pop('Save, "${_controller.text}"');

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final field = switch (widget.set) {
      CatalogSet.material => m.TextField(
        key: const Key('OVL-06-field'),
        controller: _controller,
        autofocus: true,
        decoration: const m.InputDecoration(labelText: 'A note for the driver'),
      ),
      CatalogSet.cupertino => c.CupertinoTextField(
        key: const Key('OVL-06-field'),
        controller: _controller,
        autofocus: true,
        placeholder: 'A note for the driver',
      ),
    };
    final save = switch (widget.set) {
      CatalogSet.material => m.FilledButton(
        key: const Key('OVL-06-save'),
        onPressed: _save,
        child: const Text('Save'),
      ),
      CatalogSet.cupertino => c.CupertinoButton.filled(
        key: const Key('OVL-06-save'),
        onPressed: _save,
        child: const Text('Save'),
      ),
    };
    final content = Padding(
      key: const Key('OVL-06-sheet'),
      padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + keyboard),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const PanelText('Delivery note', title: true),
          const SizedBox(height: 12),
          field,
          const SizedBox(height: 12),
          save,
        ],
      ),
    );
    return switch (widget.set) {
      CatalogSet.material => content,
      CatalogSet.cupertino => Container(
        color: palette.background,
        child: SafeArea(top: false, child: content),
      ),
    };
  }
}

/// OVL-07: a sheet with three resting heights over a list that still scrolls and takes taps.
/// The sheet is a DraggableScrollableSheet in a Stack. Under Material, a screen of its own
/// shows the scaffold's own sheets too: Scaffold.bottomSheet and showBottomSheet.
class Ovl07 extends StatefulWidget {
  const Ovl07({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Ovl07> createState() => _Ovl07State();
}

class _Ovl07State extends State<Ovl07> {
  bool _open = false;
  int _taps = 0;
  double _size = 0.3;
  String _closed = 'nothing yet';

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        OpenButton(
          id: 'OVL-07',
          label: _open ? 'Hide the sheet' : 'Show the sheet',
          onPressed: () => setState(() {
            if (_open) {
              _closed = 'the button';
            }
            _open = !_open;
          }),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 340,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.medium),
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: Border.all(color: palette.outlineVariant),
              ),
              child: Stack(
                children: <Widget>[
                  ListView.builder(
                    key: const Key('OVL-07-list'),
                    itemCount: 30,
                    itemBuilder: (context, index) => GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => setState(() => _taps += 1),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        child: Text(
                          'Order ${1001 + index}',
                          style: AppType.bodyMedium.copyWith(
                            color: palette.onSurface,
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (_open)
                    NotificationListener<DraggableScrollableNotification>(
                      onNotification: (notification) {
                        setState(() => _size = notification.extent);
                        return false;
                      },
                      child: DraggableScrollableSheet(
                        key: const Key('OVL-07-sheet'),
                        initialChildSize: 0.3,
                        minChildSize: 0.15,
                        maxChildSize: 0.9,
                        snap: true,
                        snapSizes: const <double>[0.5],
                        builder: (context, controller) => _SheetBody(
                          set: widget.set,
                          controller: controller,
                          onClose: () => setState(() {
                            _open = false;
                            _closed = 'Close';
                          }),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        Readout(
          'Rows tapped: $_taps, sheet: ${_open ? '${(_size * 100).round()}%' : 'hidden'}, closed with: $_closed',
          key: const Key('OVL-07-result'),
        ),
        if (widget.set == CatalogSet.material) ...<Widget>[
          const Caption(
            'Scaffold.bottomSheet and showBottomSheet, on a screen of their own',
          ),
          DemoButton(id: 'OVL-07-scaffold', label: 'Open the screen'),
        ],
      ],
    );
  }
}

/// The body of OVL-07's sheet: a handle, a title, a Close button and a list of its own.
class _SheetBody extends StatelessWidget {
  const _SheetBody({
    required this.set,
    required this.controller,
    required this.onClose,
  });

  final CatalogSet set;
  final ScrollController controller;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.surfaceContainerHigh,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadius.large),
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(color: palette.scrim.withValues(alpha: 0.2), blurRadius: 8),
        ],
      ),
      child: ListView(
        controller: controller,
        padding: EdgeInsets.zero,
        children: <Widget>[
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 8),
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: palette.outline,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 4, 0),
            child: Row(
              children: <Widget>[
                const Expanded(
                  child: PanelText('Drag me: 15%, 50% or 90%', title: true),
                ),
                switch (set) {
                  CatalogSet.material => m.TextButton(
                    key: const Key('OVL-07-close'),
                    onPressed: onClose,
                    child: const Text('Close'),
                  ),
                  CatalogSet.cupertino => c.CupertinoButton(
                    key: const Key('OVL-07-close'),
                    onPressed: onClose,
                    child: const Text('Close'),
                  ),
                },
              ],
            ),
          ),
          for (var index = 1; index <= 12; index++)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Text(
                'Stop $index on the route',
                style: AppType.bodyMedium.copyWith(
                  color: palette.onSurfaceVariant,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// OVL-07's screen: a Material Scaffold with a persistent bottom sheet, and a button that
/// opens another with showBottomSheet. Both leave the list above them usable. It is listed in
/// both catalogs' screens, but only the Material row opens it; under Cupertino it says so.
class Ovl07ScaffoldScreen extends StatefulWidget {
  const Ovl07ScaffoldScreen({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Ovl07ScaffoldScreen> createState() => _Ovl07ScaffoldScreenState();
}

class _Ovl07ScaffoldScreenState extends State<Ovl07ScaffoldScreen> {
  bool _persistent = true;
  int _taps = 0;
  String _result = 'Sheet: none opened yet';

  @override
  Widget build(BuildContext context) {
    if (widget.set == CatalogSet.cupertino) {
      return const PageFrame(
        title: 'Scaffold sheets',
        child: Padding(
          padding: EdgeInsets.all(20),
          child: PlatformNote(
            'Scaffold.bottomSheet and showBottomSheet are Material only. The Cupertino row shows the sheet in a Stack.',
          ),
        ),
      );
    }
    final palette = Palette.of(context);
    return m.Scaffold(
      key: const Key('OVL-07-scaffold'),
      appBar: m.AppBar(
        leading: m.BackButton(
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Text('Scaffold sheets'),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                m.OutlinedButton(
                  key: const Key('OVL-07-scaffold-toggle'),
                  onPressed: () => setState(() => _persistent = !_persistent),
                  child: Text(
                    _persistent
                        ? 'Hide Scaffold.bottomSheet'
                        : 'Show Scaffold.bottomSheet',
                  ),
                ),
                Builder(
                  builder: (scaffoldContext) => m.OutlinedButton(
                    key: const Key('OVL-07-sheet-show'),
                    onPressed: () {
                      final controller = m.showBottomSheet(
                        context: scaffoldContext,
                        showDragHandle: true,
                        builder: (sheetContext) => SizedBox(
                          key: const Key('OVL-07-sheet-shown'),
                          height: 180,
                          width: double.infinity,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                const PanelText('showBottomSheet', title: true),
                                const PanelText(
                                  'The list above still scrolls and takes taps.',
                                ),
                                Align(
                                  alignment: AlignmentDirectional.centerEnd,
                                  child: m.TextButton(
                                    key: const Key('OVL-07-sheet-close'),
                                    onPressed: () =>
                                        Navigator.of(sheetContext).pop(),
                                    child: const Text('Close'),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                      setState(() => _result = 'Sheet: showBottomSheet open');
                      controller.closed.then((_) {
                        if (mounted) {
                          setState(
                            () => _result = 'Sheet: showBottomSheet closed',
                          );
                        }
                      });
                    },
                    child: const Text('showBottomSheet'),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Readout(
              '$_result, rows tapped: $_taps',
              key: const Key('OVL-07-scaffold-state'),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: 40,
              itemBuilder: (context, index) => m.ListTile(
                title: Text('Order ${2001 + index}'),
                onTap: () => setState(() => _taps += 1),
              ),
            ),
          ),
        ],
      ),
      bottomSheet: _persistent
          ? m.BottomSheet(
              key: const Key('OVL-07-persistent'),
              onClosing: () {},
              enableDrag: false,
              builder: (sheetContext) => Container(
                height: 72,
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                alignment: AlignmentDirectional.centerStart,
                color: palette.surfaceContainerHigh,
                child: const PanelText(
                  'Scaffold.bottomSheet: two items, 64.00 in the bag',
                  title: true,
                ),
              ),
            )
          : null,
    );
  }
}
