import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../../theme/palette.dart';
import '../../../theme/type.dart';
import '../../catalog_set.dart';
import '../../row.dart';

// SRF-03 to SRF-05, SRF-51 and SRF-52: list rows, grouped rows, dividers, a form and rows
// that open and close.

/// SRF-03: list rows of one, two and three lines, with what each can hold.
class Srf03 extends StatefulWidget {
  const Srf03({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Srf03> createState() => _Srf03State();
}

class _Srf03State extends State<Srf03> {
  String _last = 'none';
  bool _selected = true;

  void _press(String name) => setState(() => _last = name);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        ...switch (widget.set) {
          CatalogSet.material => _material(),
          CatalogSet.cupertino => _cupertino(),
        },
        Readout('Last: $_last; selected: ${_selected ? 'yes' : 'no'}'),
      ],
    );
  }

  List<Widget> _material() {
    final palette = Palette.of(context);
    return <Widget>[
      m.ListTile(
        key: const Key('SRF-03-one-line'),
        title: const Text('One line'),
        onTap: () => _press('One line'),
      ),
      m.ListTile(
        key: const Key('SRF-03-two-lines'),
        title: const Text('Two lines'),
        subtitle: const Text('A supporting line'),
        onTap: () => _press('Two lines'),
      ),
      m.ListTile(
        key: const Key('SRF-03-three-lines'),
        isThreeLine: true,
        title: const Text('Three lines'),
        subtitle: const Text(
          'A supporting text that is long enough to need a second line of its own.',
        ),
        onTap: () => _press('Three lines'),
      ),
      m.ListTile(
        key: const Key('SRF-03-leading-trailing'),
        leading: const m.CircleAvatar(child: Text('AB')),
        title: const Text('Leading and trailing'),
        trailing: const Text('9:41'),
        onTap: () => _press('Leading and trailing'),
      ),
      m.ListTile(
        key: const Key('SRF-03-dense'),
        dense: true,
        leading: const Icon(m.Icons.inbox),
        title: const Text('Dense'),
        subtitle: const Text('Less height'),
        onTap: () => _press('Dense'),
      ),
      m.ListTile(
        key: const Key('SRF-03-selected'),
        selected: _selected,
        selectedTileColor: palette.secondaryContainer,
        leading: const Icon(m.Icons.check_circle_outline),
        title: const Text('Selected'),
        onTap: () => setState(() => _selected = !_selected),
      ),
      const m.ListTile(
        key: Key('SRF-03-disabled'),
        enabled: false,
        leading: Icon(m.Icons.block),
        title: Text('Disabled'),
        subtitle: Text('enabled: false'),
      ),
      m.ListTile(
        key: const Key('SRF-03-chevron'),
        title: const Text('With a chevron'),
        trailing: const Icon(m.Icons.chevron_right),
        onTap: () => _press('With a chevron'),
      ),
      const Caption('ListTileTheme: colors and a shape for the rows below it'),
      m.ListTileTheme(
        data: m.ListTileThemeData(
          tileColor: palette.surfaceContainer,
          iconColor: palette.accent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.small),
          ),
        ),
        child: m.ListTile(
          key: const Key('SRF-03-themed'),
          leading: const Icon(m.Icons.palette),
          title: const Text('Themed'),
          onTap: () => _press('Themed'),
        ),
      ),
    ];
  }

  List<Widget> _cupertino() {
    final palette = Palette.of(context);
    return <Widget>[
      c.CupertinoListTile(
        key: const Key('SRF-03-one-line'),
        title: const Text('One line'),
        onTap: () => _press('One line'),
      ),
      c.CupertinoListTile(
        key: const Key('SRF-03-two-lines'),
        title: const Text('Two lines'),
        subtitle: const Text('A supporting line'),
        onTap: () => _press('Two lines'),
      ),
      c.CupertinoListTile(
        key: const Key('SRF-03-leading-trailing'),
        leading: const Icon(c.CupertinoIcons.person_crop_circle),
        title: const Text('Leading and trailing'),
        additionalInfo: const Text('Info'),
        trailing: const c.CupertinoListTileChevron(),
        onTap: () => _press('Leading and trailing'),
      ),
      c.CupertinoListTile.notched(
        key: const Key('SRF-03-notched'),
        leading: DecoratedBox(
          decoration: BoxDecoration(
            color: palette.accent,
            borderRadius: BorderRadius.circular(6),
          ),
          child: const SizedBox.expand(),
        ),
        title: const Text('Notched'),
        subtitle: const Text('CupertinoListTile.notched'),
        trailing: const c.CupertinoListTileChevron(),
        onTap: () => _press('Notched'),
      ),
      c.CupertinoListTile(
        key: const Key('SRF-03-selected'),
        backgroundColor: _selected ? palette.secondaryContainer : null,
        leading: Icon(
          _selected
              ? c.CupertinoIcons.check_mark_circled_solid
              : c.CupertinoIcons.circle,
        ),
        title: const Text('Selected'),
        onTap: () => setState(() => _selected = !_selected),
      ),
      c.CupertinoListTile(
        key: const Key('SRF-03-disabled'),
        leading: Icon(c.CupertinoIcons.nosign, color: palette.outline),
        title: Text('Disabled', style: TextStyle(color: palette.outline)),
        subtitle: const Text('No onTap'),
      ),
      c.CupertinoListTile(
        key: const Key('SRF-03-chevron'),
        title: const Text('With a chevron'),
        trailing: const c.CupertinoListTileChevron(),
        onTap: () => _press('With a chevron'),
      ),
    ];
  }
}

/// SRF-04: three groups of rows, each with a header and a footer.
class Srf04 extends StatefulWidget {
  const Srf04({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Srf04> createState() => _Srf04State();
}

class _Srf04State extends State<Srf04> {
  String _last = 'none';

  static const List<(String, List<String>, String)> _groups =
      <(String, List<String>, String)>[
        ('Account', <String>['Profile', 'Addresses'], 'Your made-up account.'),
        (
          'Orders',
          <String>['Open orders', 'Returns', 'Receipts'],
          'Orders of the last year.',
        ),
        ('Help', <String>['Contact us', 'About'], 'We answer within a day.'),
      ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (final (i, group) in _groups.indexed)
          switch (widget.set) {
            CatalogSet.material => _material(i, group),
            CatalogSet.cupertino => _cupertino(i, group),
          },
        Readout('Last: $_last'),
      ],
    );
  }

  Widget _material(int index, (String, List<String>, String) group) {
    final palette = Palette.of(context);
    final (header, rows, footer) = group;
    return Column(
      key: Key('SRF-04-group-$index'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 4),
          child: Text(
            header,
            style: AppType.labelLarge.copyWith(color: palette.onSurfaceVariant),
          ),
        ),
        m.Card.outlined(
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: m.ListTile.divideTiles(
              context: context,
              tiles: <Widget>[
                for (final row in rows)
                  m.ListTile(
                    title: Text(row),
                    trailing: const Icon(m.Icons.chevron_right),
                    onTap: () => setState(() => _last = row),
                  ),
              ],
            ).toList(),
          ),
        ),
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 16, 0),
          child: Text(
            footer,
            style: AppType.bodySmall.copyWith(color: palette.onSurfaceVariant),
          ),
        ),
      ],
    );
  }

  Widget _cupertino(int index, (String, List<String>, String) group) {
    final (header, rows, footer) = group;
    final children = <Widget>[
      for (final row in rows)
        c.CupertinoListTile(
          title: Text(row),
          trailing: const c.CupertinoListTileChevron(),
          onTap: () => setState(() => _last = row),
        ),
    ];
    // The first group is the plain section, the others the inset one.
    return index == 0
        ? c.CupertinoListSection(
            key: Key('SRF-04-group-$index'),
            header: Text(header.toUpperCase()),
            footer: Text(footer),
            children: children,
          )
        : c.CupertinoListSection.insetGrouped(
            key: Key('SRF-04-group-$index'),
            header: Text(header.toUpperCase()),
            footer: Text(footer),
            children: children,
          );
  }
}

/// SRF-05: dividers, across and upright.
class Srf05 extends StatelessWidget {
  const Srf05({super.key, required this.set});

  final CatalogSet set;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return switch (set) {
      CatalogSet.material => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const Caption('Divider'),
          const m.Divider(key: Key('SRF-05-default')),
          const Caption('Thickness 4, a color of the app\'s own'),
          m.Divider(
            key: const Key('SRF-05-thick'),
            thickness: 4,
            color: palette.accent,
          ),
          const Caption('Indent 24, end indent 64'),
          const m.Divider(key: Key('SRF-05-indent'), indent: 24, endIndent: 64),
          const Caption('VerticalDivider between two texts'),
          SizedBox(
            height: 32,
            child: Row(
              children: <Widget>[
                const Text('Shipping'),
                m.VerticalDivider(
                  key: const Key('SRF-05-vertical'),
                  width: 24,
                  thickness: 1,
                  color: palette.outline,
                ),
                const Text('Returns'),
              ],
            ),
          ),
        ],
      ),
      CatalogSet.cupertino => _cupertino(context, palette),
    };
  }

  Widget _cupertino(BuildContext context, Palette palette) {
    final hairline = 1 / MediaQuery.devicePixelRatioOf(context);
    final color = c.CupertinoDynamicColor.resolve(
      c.CupertinoColors.separator,
      context,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const Caption('A hairline ColoredBox'),
        SizedBox(
          key: const Key('SRF-05-default'),
          height: hairline,
          child: ColoredBox(color: color),
        ),
        const Caption('Thickness 4, a color of the app\'s own'),
        SizedBox(
          key: const Key('SRF-05-thick'),
          height: 4,
          child: ColoredBox(color: palette.accent),
        ),
        const Caption('Indent 24, end indent 64'),
        Padding(
          padding: const EdgeInsetsDirectional.only(start: 24, end: 64),
          child: SizedBox(
            key: const Key('SRF-05-indent'),
            height: hairline,
            child: ColoredBox(color: color),
          ),
        ),
        const Caption('An upright hairline between two texts'),
        Row(
          children: <Widget>[
            const Text('Shipping'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: SizedBox(
                key: const Key('SRF-05-vertical'),
                width: hairline,
                height: 20,
                child: ColoredBox(color: color),
              ),
            ),
            const Text('Returns'),
          ],
        ),
        const Caption('The separators of a list section'),
        c.CupertinoListSection(
          key: const Key('SRF-05-section'),
          margin: EdgeInsets.zero,
          topMargin: 0,
          children: const <Widget>[
            c.CupertinoListTile(title: Text('First')),
            c.CupertinoListTile(title: Text('Second')),
            c.CupertinoListTile(title: Text('Third')),
          ],
        ),
      ],
    );
  }
}

/// SRF-51: a Cupertino form with a header, rows with a prefix, a helper and an error.
class Srf51 extends StatefulWidget {
  const Srf51({super.key});

  @override
  State<Srf51> createState() => _Srf51State();
}

class _Srf51State extends State<Srf51> {
  final TextEditingController _name = TextEditingController();
  final TextEditingController _postcode = TextEditingController(text: '12');
  bool _giftWrap = false;

  @override
  void dispose() {
    _name.dispose();
    _postcode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final postcodeOk = RegExp(r'^\d{5}$').hasMatch(_postcode.text);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        c.CupertinoFormSection.insetGrouped(
          key: const Key('SRF-51-grouped'),
          margin: EdgeInsets.zero,
          header: const Text('DELIVERY'),
          footer: const Text('Made-up details only.'),
          children: <Widget>[
            c.CupertinoFormRow(
              key: const Key('SRF-51-name'),
              prefix: const Text('Name'),
              helper: Text(
                'As on the door',
                style: TextStyle(color: palette.onSurfaceVariant, fontSize: 13),
              ),
              child: c.CupertinoTextField.borderless(
                controller: _name,
                placeholder: 'Demo Shopper',
                textAlign: TextAlign.end,
                onChanged: (_) => setState(() {}),
              ),
            ),
            c.CupertinoFormRow(
              key: const Key('SRF-51-postcode'),
              prefix: const Text('Postcode'),
              error: postcodeOk ? null : const Text('Enter five digits'),
              child: c.CupertinoTextField.borderless(
                controller: _postcode,
                textAlign: TextAlign.end,
                keyboardType: TextInputType.number,
                onChanged: (_) => setState(() {}),
              ),
            ),
            const c.CupertinoFormRow(
              key: Key('SRF-51-country'),
              prefix: Text('Country'),
              child: Text('Made-up land'),
            ),
            c.CupertinoFormRow(
              key: const Key('SRF-51-gift'),
              prefix: const Text('Gift wrap'),
              child: c.CupertinoSwitch(
                value: _giftWrap,
                onChanged: (value) => setState(() => _giftWrap = value),
              ),
            ),
          ],
        ),
        Readout(
          'Name: ${_name.text.isEmpty ? 'empty' : _name.text}; postcode: ${postcodeOk ? 'valid' : 'invalid'}; '
          'gift wrap: ${_giftWrap ? 'on' : 'off'}',
        ),
      ],
    );
  }
}

/// SRF-52: rows that open and close: closed, open, one inside another, and a list of panels.
class Srf52 extends StatefulWidget {
  const Srf52({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Srf52> createState() => _Srf52State();
}

class _Srf52State extends State<Srf52> {
  final ExpansibleController _open = ExpansibleController()..expand();
  final ExpansibleController _raw = ExpansibleController();
  final List<bool> _panels = <bool>[false, true];
  bool _expandIcon = false;
  String _last = 'none';

  @override
  void dispose() {
    _open.dispose();
    _raw.dispose();
    super.dispose();
  }

  void _changed(String name, bool open) =>
      setState(() => _last = '$name ${open ? 'opened' : 'closed'}');

  Widget _body(String text) {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 12),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Text(text),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        ...switch (widget.set) {
          CatalogSet.material => _material(),
          CatalogSet.cupertino => _cupertino(),
        },
        Readout('Last: $_last'),
      ],
    );
  }

  List<Widget> _material() {
    return <Widget>[
      const Caption('ExpansionTile: closed, open, one inside another'),
      m.ExpansionTile(
        key: const Key('SRF-52-closed'),
        title: const Text('Shipping'),
        onExpansionChanged: (open) => _changed('Shipping', open),
        children: <Widget>[_body('Ships in two days.')],
      ),
      m.ExpansionTile(
        key: const Key('SRF-52-open'),
        initiallyExpanded: true,
        title: const Text('Returns'),
        onExpansionChanged: (open) => _changed('Returns', open),
        children: <Widget>[_body('Free returns for 30 days.')],
      ),
      m.ExpansionTile(
        key: const Key('SRF-52-nested'),
        title: const Text('Care'),
        onExpansionChanged: (open) => _changed('Care', open),
        children: <Widget>[
          m.ExpansionTile(
            key: const Key('SRF-52-nested-inner'),
            title: const Text('Washing'),
            onExpansionChanged: (open) => _changed('Washing', open),
            children: <Widget>[_body('Wash cold, dry flat.')],
          ),
        ],
      ),
      const Caption('ExpansionPanelList'),
      m.ExpansionPanelList(
        key: const Key('SRF-52-panels'),
        expansionCallback: (index, open) => setState(() {
          _panels[index] = open;
          _last = 'Panel ${index + 1} ${open ? 'opened' : 'closed'}';
        }),
        children: <m.ExpansionPanel>[
          for (var i = 0; i < _panels.length; i++)
            m.ExpansionPanel(
              isExpanded: _panels[i],
              canTapOnHeader: true,
              headerBuilder: (context, open) =>
                  m.ListTile(title: Text('Panel ${i + 1}')),
              body: _body('The body of panel ${i + 1}.'),
            ),
        ],
      ),
      const Caption('ExpansionPanelList.radio: one open at a time'),
      m.ExpansionPanelList.radio(
        key: const Key('SRF-52-radio'),
        initialOpenPanelValue: 1,
        expansionCallback: (index, open) =>
            _changed('Radio panel ${index + 1}', open),
        children: <m.ExpansionPanelRadio>[
          for (var i = 0; i < 3; i++)
            m.ExpansionPanelRadio(
              value: i,
              canTapOnHeader: true,
              headerBuilder: (context, open) =>
                  m.ListTile(title: Text('Size ${<String>['S', 'M', 'L'][i]}')),
              body: _body('Fits a made-up body ${i + 1}.'),
            ),
        ],
      ),
      const Caption('ExpandIcon'),
      Row(
        children: <Widget>[
          m.ExpandIcon(
            key: const Key('SRF-52-expand-icon'),
            isExpanded: _expandIcon,
            onPressed: (open) => setState(() {
              _expandIcon = !open;
              _last = 'ExpandIcon ${_expandIcon ? 'opened' : 'closed'}';
            }),
          ),
          Text(_expandIcon ? 'Open' : 'Closed'),
        ],
      ),
      const Caption('MergeableMaterial: two slices with a gap'),
      m.MergeableMaterial(
        key: const Key('SRF-52-mergeable'),
        hasDividers: true,
        children: <m.MergeableMaterialItem>[
          m.MaterialSlice(
            key: const ValueKey<String>('a'),
            child: m.ListTile(title: const Text('Slice one')),
          ),
          m.MaterialSlice(
            key: const ValueKey<String>('b'),
            child: m.ListTile(title: const Text('Slice two')),
          ),
          const m.MaterialGap(key: ValueKey<String>('gap')),
          m.MaterialSlice(
            key: const ValueKey<String>('c'),
            child: m.ListTile(title: const Text('Slice three')),
          ),
        ],
      ),
    ];
  }

  List<Widget> _cupertino() {
    final palette = Palette.of(context);
    return <Widget>[
      const Caption('CupertinoExpansionTile: closed, open, one inside another'),
      c.CupertinoExpansionTile(
        key: const Key('SRF-52-closed'),
        title: const Text('Shipping'),
        child: _body('Ships in two days.'),
      ),
      c.CupertinoExpansionTile(
        key: const Key('SRF-52-open'),
        controller: _open,
        title: const Text('Returns'),
        child: _body('Free returns for 30 days.'),
      ),
      c.CupertinoExpansionTile(
        key: const Key('SRF-52-nested'),
        title: const Text('Care'),
        child: c.CupertinoExpansionTile(
          key: const Key('SRF-52-nested-inner'),
          title: const Text('Washing'),
          child: _body('Wash cold, dry flat.'),
        ),
      ),
      const Caption('Expansible, the base widget under both'),
      Expansible(
        key: const Key('SRF-52-expansible'),
        controller: _raw,
        headerBuilder: (context, animation) => GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            _raw.isExpanded ? _raw.collapse() : _raw.expand();
            _changed('Expansible', _raw.isExpanded);
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              children: <Widget>[
                const Expanded(child: Text('Tap to open')),
                RotationTransition(
                  turns: Tween<double>(begin: 0, end: 0.5).animate(animation),
                  child: const Icon(c.CupertinoIcons.chevron_down, size: 18),
                ),
              ],
            ),
          ),
        ),
        bodyBuilder: (context, animation) => DecoratedBox(
          decoration: BoxDecoration(
            color: palette.surfaceContainer,
            borderRadius: BorderRadius.circular(AppRadius.small),
          ),
          child: const Padding(
            padding: EdgeInsets.all(12),
            child: Text('The body, shown by Expansible.'),
          ),
        ),
      ),
    ];
  }
}
