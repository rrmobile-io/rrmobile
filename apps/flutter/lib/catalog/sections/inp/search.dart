import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../../theme/palette.dart';
import '../../../theme/type.dart';
import '../../catalog_set.dart';
import '../../demo_link.dart';
import '../../row.dart';
import 'common.dart';

// INP-12 to INP-14: search fields, search with suggestions, and drop-down menus.

/// The fake items the search rows filter: the shop's kinds of goods.
const List<String> searchItems = <String>[
  'Linen shirt',
  'Wool scarf',
  'Canvas tote',
  'Leather belt',
  'Cotton socks',
  'Rain jacket',
  'Denim jeans',
  'Silk tie',
  'Knit beanie',
  'Suede boots',
];

/// The items whose names contain [query], in any case.
List<String> filterItems(String query) {
  final wanted = query.trim().toLowerCase();
  return <String>[
    for (final item in searchItems)
      if (item.toLowerCase().contains(wanted)) item,
  ];
}

/// INP-12: a search field in the row, and a button to a screen with one in its bar.
class Inp12 extends StatefulWidget {
  const Inp12({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Inp12> createState() => _Inp12State();
}

class _Inp12State extends State<Inp12> with OwnedNotifiers {
  late final TextEditingController _query = textController();
  late final m.SearchController _materialQuery = own(m.SearchController());

  @override
  Widget build(BuildContext context) {
    final query = widget.set == CatalogSet.material
        ? _materialQuery.text
        : _query.text;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        switch (widget.set) {
          CatalogSet.material => m.SearchBar(
            key: const Key('INP-12-field'),
            controller: _materialQuery,
            hintText: 'Search the shop',
            leading: const m.Icon(m.Icons.search),
            onChanged: (_) => setState(() {}),
          ),
          CatalogSet.cupertino => c.CupertinoSearchTextField(
            key: const Key('INP-12-field'),
            controller: _query,
            placeholder: 'Search the shop',
            onChanged: (_) => setState(() {}),
          ),
        },
        Readout(key: const Key('INP-12-readout'), 'Query: "$query"'),
        gap,
        DemoButton(id: 'INP-12-bar', label: 'Open a screen with a search bar'),
      ],
    );
  }
}

/// INP-12's screen: a search field in the screen's own bar, over the list it filters.
class Inp12Screen extends StatefulWidget {
  const Inp12Screen({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Inp12Screen> createState() => _Inp12ScreenState();
}

class _Inp12ScreenState extends State<Inp12Screen> with OwnedNotifiers {
  late final TextEditingController _query = textController();
  late final m.SearchController _materialQuery = own(m.SearchController());

  @override
  void initState() {
    super.initState();
    _query.addListener(() => setState(() {}));
    _materialQuery.addListener(() => setState(() {}));
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    Widget item(String name) => Padding(
      key: Key('INP-12-bar-item-$name'),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: Text(
        name,
        style: AppType.bodyLarge.copyWith(color: palette.onSurface),
      ),
    );
    switch (widget.set) {
      case CatalogSet.material:
        final items = filterItems(_materialQuery.text);
        return m.Scaffold(
          appBar: m.AppBar(
            leading: m.BackButton(
              onPressed: () => Navigator.of(context).maybePop(),
            ),
            title: const Text('Search'),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(72),
              child: Padding(
                key: const Key('INP-12-bar-field'),
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                // SearchAnchor.bar takes no key, so the padding around it holds the key.
                child: m.SearchAnchor.bar(
                  searchController: _materialQuery,
                  barHintText: 'Search the shop',
                  suggestionsBuilder: (context, controller) => <Widget>[
                    for (final name in filterItems(controller.text))
                      m.ListTile(
                        title: Text(name),
                        onTap: () => controller.closeView(name),
                      ),
                  ],
                ),
              ),
            ),
          ),
          body: m.ListView(children: <Widget>[for (final n in items) item(n)]),
        );
      case CatalogSet.cupertino:
        final items = filterItems(_query.text);
        return c.CupertinoPageScaffold(
          child: CustomScrollView(
            slivers: <Widget>[
              c.CupertinoSliverNavigationBar.search(
                largeTitle: const Text('Search'),
                leading: c.CupertinoButton(
                  key: const Key('INP-12-bar-back'),
                  padding: EdgeInsets.zero,
                  onPressed: () => Navigator.of(context).maybePop(),
                  child: const Text('Back'),
                ),
                searchField: c.CupertinoSearchTextField(
                  key: const Key('INP-12-bar-field'),
                  controller: _query,
                  placeholder: 'Search the shop',
                ),
              ),
              SliverList.list(
                children: <Widget>[for (final n in items) item(n)],
              ),
            ],
          ),
        );
    }
  }
}

/// INP-13: suggestions that change as the user types. Under Material they open as a view over
/// the page, as a full screen, and as `showSearch`; under Cupertino a search field filters a
/// list of the app's own.
class Inp13 extends StatefulWidget {
  const Inp13({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Inp13> createState() => _Inp13State();
}

class _Inp13State extends State<Inp13> with OwnedNotifiers {
  late final TextEditingController _query = textController();
  String _chosen = 'nothing yet';

  void _choose(String? item) {
    if (item != null) {
      setState(() => _chosen = item);
    }
  }

  Widget _anchor({required bool fullScreen}) {
    final part = fullScreen ? 'full-screen' : 'view';
    return m.SearchAnchor(
      key: Key('INP-13-$part'),
      isFullScreen: fullScreen,
      builder: (context, controller) => m.SearchBar(
        key: Key('INP-13-$part-bar'),
        controller: controller,
        hintText: fullScreen ? 'Search, full screen' : 'Search, as a view',
        leading: const m.Icon(m.Icons.search),
        onTap: controller.openView,
        onChanged: (_) => controller.openView(),
      ),
      suggestionsBuilder: (context, controller) => <Widget>[
        for (final name in filterItems(controller.text))
          m.ListTile(
            title: Text(name),
            onTap: () {
              controller.closeView(name);
              _choose(name);
            },
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final readout = Readout(
      key: const Key('INP-13-readout'),
      'Chosen: $_chosen',
    );
    switch (widget.set) {
      case CatalogSet.material:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Caption('SearchAnchor, as a view over the page'),
            smallGap,
            _anchor(fullScreen: false),
            gap,
            const Caption('SearchAnchor, as a full screen'),
            smallGap,
            _anchor(fullScreen: true),
            gap,
            const Caption('showSearch with a SearchDelegate'),
            smallGap,
            m.OutlinedButton.icon(
              key: const Key('INP-13-show-search'),
              icon: const m.Icon(m.Icons.search),
              label: const Text('Open showSearch'),
              onPressed: () async {
                final result = await m.showSearch<String>(
                  context: context,
                  delegate: _ShopSearch(),
                );
                _choose(result);
              },
            ),
            readout,
          ],
        );
      case CatalogSet.cupertino:
        final palette = Palette.of(context);
        final items = filterItems(_query.text);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            c.CupertinoSearchTextField(
              key: const Key('INP-13-field'),
              controller: _query,
              onChanged: (_) => setState(() {}),
            ),
            smallGap,
            DecoratedBox(
              decoration: BoxDecoration(
                color: palette.surfaceContainerLow,
                borderRadius: BorderRadius.circular(AppRadius.small),
              ),
              child: Column(
                key: const Key('INP-13-suggestions'),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  if (items.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(12),
                      child: Text('No match'),
                    ),
                  for (final name in items.take(5))
                    GestureDetector(
                      key: Key('INP-13-suggestion-$name'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _choose(name),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        child: Text(name),
                      ),
                    ),
                ],
              ),
            ),
            readout,
          ],
        );
    }
  }
}

/// The delegate of `showSearch`, which opens a search screen of Material's own.
class _ShopSearch extends m.SearchDelegate<String> {
  _ShopSearch() : super(searchFieldLabel: 'Search the shop');

  @override
  List<Widget> buildActions(BuildContext context) => <Widget>[
    m.IconButton(
      tooltip: 'Clear',
      icon: const m.Icon(m.Icons.clear),
      onPressed: () => query = '',
    ),
  ];

  @override
  Widget buildLeading(BuildContext context) =>
      m.BackButton(onPressed: () => close(context, ''));

  @override
  Widget buildResults(BuildContext context) => buildSuggestions(context);

  @override
  Widget buildSuggestions(BuildContext context) {
    return m.ListView(
      children: <Widget>[
        for (final name in filterItems(query))
          m.ListTile(title: Text(name), onTap: () => close(context, name)),
      ],
    );
  }
}

/// INP-14: drop-down menus and autocomplete. The options open in the overlay.
class Inp14 extends StatefulWidget {
  const Inp14({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Inp14> createState() => _Inp14State();
}

class _Inp14State extends State<Inp14> {
  static const List<String> _sizes = <String>[
    'Small',
    'Medium',
    'Large',
    'Extra large',
  ];
  String? _menu;
  String _button = 'Medium';
  String _hidden = 'Small';
  String? _formButton = 'Large';
  String? _formMenu;
  String? _autocomplete;

  @override
  Widget build(BuildContext context) {
    return switch (widget.set) {
      CatalogSet.material => _material(),
      CatalogSet.cupertino => _cupertino(context),
    };
  }

  Widget _material() {
    final entries = <m.DropdownMenuEntry<String>>[
      for (final size in _sizes)
        m.DropdownMenuEntry<String>(value: size, label: size),
    ];
    final items = <m.DropdownMenuItem<String>>[
      for (final size in _sizes)
        m.DropdownMenuItem<String>(value: size, child: Text(size)),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Caption('DropdownMenu, with filtering'),
        smallGap,
        m.DropdownMenu<String>(
          key: const Key('INP-14-menu'),
          width: 280,
          label: const Text('Size'),
          enableFilter: true,
          requestFocusOnTap: true,
          dropdownMenuEntries: entries,
          onSelected: (value) => setState(() => _menu = value),
        ),
        gap,
        const Caption('DropdownButton'),
        m.DropdownButton<String>(
          key: const Key('INP-14-button'),
          value: _button,
          items: items,
          onChanged: (value) => setState(() => _button = value ?? _button),
        ),
        gap,
        const Caption('DropdownButtonHideUnderline'),
        m.DropdownButtonHideUnderline(
          child: m.DropdownButton<String>(
            key: const Key('INP-14-hidden-underline'),
            value: _hidden,
            items: items,
            onChanged: (value) => setState(() => _hidden = value ?? _hidden),
          ),
        ),
        gap,
        const Caption('DropdownButtonFormField'),
        smallGap,
        SizedBox(
          width: 280,
          child: m.DropdownButtonFormField<String>(
            key: const Key('INP-14-button-form-field'),
            initialValue: _formButton,
            items: items,
            decoration: const m.InputDecoration(
              labelText: 'Size',
              border: m.OutlineInputBorder(),
            ),
            onChanged: (value) => setState(() => _formButton = value),
          ),
        ),
        gap,
        const Caption('DropdownMenuFormField'),
        smallGap,
        m.DropdownMenuFormField<String>(
          key: const Key('INP-14-menu-form-field'),
          width: 280,
          label: const Text('Size'),
          dropdownMenuEntries: entries,
          onSelected: (value) => setState(() => _formMenu = value),
        ),
        gap,
        const Caption('Autocomplete'),
        smallGap,
        m.Autocomplete<String>(
          key: const Key('INP-14-autocomplete'),
          optionsBuilder: (value) => value.text.isEmpty
              ? const Iterable<String>.empty()
              : filterItems(value.text),
          onSelected: (value) => setState(() => _autocomplete = value),
        ),
        Readout(
          key: const Key('INP-14-readout'),
          'Menu: ${_menu ?? '-'} · button: $_button · hidden: $_hidden\n'
          'Form button: ${_formButton ?? '-'} · form menu: ${_formMenu ?? '-'}\n'
          'Autocomplete: ${_autocomplete ?? '-'}',
        ),
      ],
    );
  }

  Widget _cupertino(BuildContext context) {
    final palette = Palette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Caption('RawAutocomplete with a Cupertino field'),
        smallGap,
        RawAutocomplete<String>(
          key: const Key('INP-14-autocomplete'),
          optionsBuilder: (value) => value.text.isEmpty
              ? const Iterable<String>.empty()
              : filterItems(value.text),
          onSelected: (value) => setState(() => _autocomplete = value),
          fieldViewBuilder: (context, controller, focusNode, onSubmitted) =>
              c.CupertinoTextField(
                key: const Key('INP-14-autocomplete-field'),
                controller: controller,
                focusNode: focusNode,
                placeholder: 'Type a kind of goods',
                onSubmitted: (_) => onSubmitted(),
              ),
          optionsViewBuilder: (context, onSelected, options) {
            // The highlighted option moves with the arrow keys.
            final highlighted = AutocompleteHighlightedOption.of(context);
            return Align(
              alignment: AlignmentDirectional.topStart,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 220),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: palette.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(AppRadius.small),
                    border: Border.all(color: palette.outlineVariant),
                  ),
                  child: ListView(
                    key: const Key('INP-14-options'),
                    padding: EdgeInsets.zero,
                    shrinkWrap: true,
                    children: <Widget>[
                      for (final (i, option) in options.indexed)
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => onSelected(option),
                          child: ColoredBox(
                            color: i == highlighted
                                ? palette.surfaceContainerHigh
                                : const Color(0x00000000),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              child: Text(
                                option,
                                style: AppType.bodyLarge.copyWith(
                                  color: palette.onSurface,
                                ),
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
        ),
        Readout(
          key: const Key('INP-14-readout'),
          'Autocomplete: ${_autocomplete ?? '-'}',
        ),
      ],
    );
  }
}
