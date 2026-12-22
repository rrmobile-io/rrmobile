import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../catalog/catalog_set.dart';
import '../../settings/app_settings.dart';
import '../../theme/palette.dart';
import '../components/components.dart';
import '../data/search_filters.dart';
import '../data/shop_data.dart';
import '../data/shop_state.dart';
import '../shop_routes.dart';
import 'filter_sheet.dart';
import 'search_results.dart';
import 'search_suggestions.dart';

/// SHP-06: the search, the first screen of the search tab.
///
/// For a recorder: a search field with suggestions that change as the user types, chips
/// that come and go, a sheet with two heights, a slider with two thumbs, and typed text that
/// is not private.
///
/// Under Material the field is a [m.SearchBar] in the app bar that opens the full-screen
/// view of a [m.SearchAnchor], with the camera button in the bar's end, as the Android app
/// has. Under Cupertino it is a [c.CupertinoSearchTextField] under the bar, with a Cancel
/// beside it while it is open and the suggestions over the results, as the iOS app has.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  /// The Material field and its view. Its text is what is in the field.
  final m.SearchController _searchController = m.SearchController();

  /// The Cupertino field.
  final TextEditingController _textController = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  /// What was searched for last; the results show it.
  String _query = '';
  SearchFilters _filters = noFilters;

  /// True while the Cupertino field has the focus, so the suggestions show.
  bool _searching = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocus);
    _searchController.addListener(_onSearchText);
    _textController.addListener(_onSearchText);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _takeRequests(ShopScope.of(context));
  }

  @override
  void dispose() {
    _focusNode
      ..removeListener(_onFocus)
      ..dispose();
    _searchController.dispose();
    _textController.dispose();
    super.dispose();
  }

  void _onFocus() {
    if (_searching != _focusNode.hasFocus) {
      setState(() => _searching = _focusNode.hasFocus);
    }
  }

  /// Rebuilds for the clear button of the Material bar and the Cupertino suggestions.
  void _onSearchText() => setState(() {});

  CatalogSet get _set => SettingsScope.of(context).set;

  void _setFieldText(String text) {
    _searchController.text = text;
    _textController.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  /// Takes what other screens left for this one: what a photo search found, or a request
  /// from the home screen to open the field. It is done after this frame, since it changes
  /// the shop's state, which rebuilds the screens that read it.
  void _takeRequests(ShopState shop) {
    final found = shop.photoSearchQuery;
    final expand = shop.searchExpand;
    if (found == null && !expand) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      if (found != null) {
        setState(() => _query = found);
        _setFieldText(found);
        shop.setPhotoSearchQuery(null);
      }
      if (expand) {
        shop.setSearchExpand(false);
        _openField();
      }
    });
  }

  void _openField() {
    switch (_set) {
      case CatalogSet.material:
        if (!_searchController.isOpen) {
          _searchController.openView();
        }
      case CatalogSet.cupertino:
        _focusNode.requestFocus();
    }
  }

  /// Runs a search for [words]: it becomes the query, goes on top of the recent searches,
  /// and the field closes.
  void _submit(String words) {
    final clean = words.trim();
    ShopScope.read(context).recordSearch(clean);
    setState(() => _query = clean);
    switch (_set) {
      case CatalogSet.material:
        if (_searchController.isOpen) {
          _searchController.closeView(clean);
        } else {
          _searchController.text = clean;
        }
      case CatalogSet.cupertino:
        _setFieldText(clean);
        _focusNode.unfocus();
    }
  }

  /// Puts a suggestion in the field, with a space after it, to go on typing.
  void _fill(String words) => _setFieldText('$words ');

  void _clearQuery() {
    setState(() => _query = '');
    _setFieldText('');
  }

  void _clearAll() {
    setState(() => _filters = noFilters);
    _clearQuery();
  }

  Future<void> _openFilters() async {
    final applied = await showFilterSheet(
      context,
      filters: _filters,
      query: _query,
    );
    if (applied != null && mounted) {
      setState(() => _filters = applied);
    }
  }

  @override
  Widget build(BuildContext context) {
    final set = SettingsScope.setOf(context);
    final count = activeCount(_filters);
    final results = products
        .where(
          (item) =>
              matchesQuery(item, _query) && matchesFilters(_filters, item),
        )
        .toList();
    final filtersButton = ShopBarButton(
      key: const Key('SHP-06-filters'),
      icon: ShopIcons.filter.of(set),
      label: count > 0 ? 'Filters, $count on' : 'Filters',
      badge: count,
      onPressed: _openFilters,
    );
    final resultsView = SearchResults(
      query: _query,
      filters: _filters,
      results: results,
      onFilters: (filters) => setState(() => _filters = filters),
      onClearQuery: _clearQuery,
      onClearAll: _clearAll,
    );
    switch (set) {
      case CatalogSet.material:
        return ShopPage(
          key: const Key('SHP-06'),
          keyPrefix: 'SHP-06',
          titleWidget: _materialField(context),
          actions: <Widget>[filtersButton, const ShopSettingsButton()],
          body: resultsView,
        );
      case CatalogSet.cupertino:
        return ShopPage(
          key: const Key('SHP-06'),
          keyPrefix: 'SHP-06',
          title: 'Search',
          actions: <Widget>[
            ShopBarButton(
              key: const Key('SHP-06-photo'),
              icon: ShopIcons.camera.cupertino,
              label: 'Search by photo',
              onPressed: () => openPhotoSearch(context),
            ),
            filtersButton,
            const ShopSettingsButton(),
          ],
          body: Column(
            children: <Widget>[
              _cupertinoField(context),
              Expanded(
                child: Stack(
                  children: <Widget>[
                    Positioned.fill(child: resultsView),
                    if (_searching)
                      Positioned.fill(
                        child: ColoredBox(
                          color: Palette.of(context).background,
                          child: SingleChildScrollView(
                            keyboardDismissBehavior:
                                ScrollViewKeyboardDismissBehavior.onDrag,
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: SearchSuggestions(
                              typed: _textController.text,
                              onSearch: _submit,
                              onFill: _fill,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
    }
  }

  /// The Material search bar, and the full-screen view it opens with the suggestions.
  Widget _materialField(BuildContext context) {
    final palette = Palette.of(context);
    return m.SearchAnchor(
      searchController: _searchController,
      enableTapHandling: false,
      viewHintText: 'Search the shop',
      textInputAction: TextInputAction.search,
      textCapitalization: TextCapitalization.none,
      viewOnSubmitted: _submit,
      builder: (context, controller) => m.SearchBar(
        key: const Key('SHP-06-search-field'),
        controller: controller,
        hintText: 'Search the shop',
        constraints: const BoxConstraints(minHeight: 48, maxHeight: 48),
        elevation: const WidgetStatePropertyAll<double>(0),
        backgroundColor: WidgetStatePropertyAll<Color>(
          palette.surfaceContainerHigh,
        ),
        padding: const WidgetStatePropertyAll<EdgeInsetsGeometry>(
          EdgeInsetsDirectional.only(start: 12),
        ),
        leading: ShopIcon(ShopIcons.search, color: palette.onSurfaceVariant),
        trailing: <Widget>[
          if (controller.text.isNotEmpty)
            m.IconButton(
              key: const Key('SHP-06-clear'),
              tooltip: 'Clear',
              onPressed: _clearQuery,
              icon: const ShopIcon(ShopIcons.close),
            ),
          m.IconButton(
            key: const Key('SHP-06-photo'),
            tooltip: 'Search by photo',
            onPressed: () => openPhotoSearch(context),
            icon: const ShopIcon(ShopIcons.camera),
          ),
        ],
        onTap: controller.openView,
        onChanged: (_) => controller.openView(),
      ),
      suggestionsBuilder: (context, controller) => <Widget>[
        SearchSuggestions(
          typed: controller.text,
          onSearch: _submit,
          onFill: _fill,
        ),
      ],
    );
  }

  /// The Cupertino field, with a Cancel beside it while it has the focus.
  Widget _cupertinoField(BuildContext context) {
    final palette = Palette.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
      child: Row(
        children: <Widget>[
          Expanded(
            child: c.CupertinoSearchTextField(
              key: const Key('SHP-06-search-field'),
              controller: _textController,
              focusNode: _focusNode,
              placeholder: 'Search the shop',
              autocorrect: false,
              style: TextStyle(color: palette.onSurface),
              onSubmitted: _submit,
              onSuffixTap: () {
                _textController.clear();
                // Clearing a closed field clears the search too.
                if (!_focusNode.hasFocus) {
                  _clearQuery();
                }
              },
            ),
          ),
          if (_searching)
            c.CupertinoButton(
              key: const Key('SHP-06-cancel'),
              padding: const EdgeInsetsDirectional.only(start: 8, end: 4),
              onPressed: () {
                _setFieldText(_query);
                _focusNode.unfocus();
              },
              child: const Text('Cancel'),
            )
          else
            const SizedBox(width: 8),
        ],
      ),
    );
  }
}
