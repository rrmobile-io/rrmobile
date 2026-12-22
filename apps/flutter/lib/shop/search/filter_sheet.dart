import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../catalog/catalog_set.dart';
import '../../settings/app_settings.dart';
import '../../theme/palette.dart';
import '../../theme/type.dart';
import '../components/components.dart';
import '../data/search_filters.dart';
import '../data/shop_data.dart';

/// Opens the search's filters over the screen and gives back what was applied, or null when
/// the sheet was closed without Show. The sheet works on a copy: nothing changes until Show
/// is tapped, and every opening starts from [filters].
///
/// Under Material it is a modal bottom sheet that rests at half height and can be pulled to
/// almost the full height, with a [DraggableScrollableSheet] inside, as the Android app has.
/// Under Cupertino it is a [c.CupertinoSheetRoute] with a bar of its own, as the iOS app has.
/// Keyed `SHP-06-filter-sheet`.
Future<SearchFilters?> showFilterSheet(
  BuildContext context, {
  required SearchFilters filters,
  required String query,
}) {
  switch (SettingsScope.setOf(context)) {
    case CatalogSet.material:
      return m.showModalBottomSheet<SearchFilters>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        useSafeArea: true,
        builder: (context) => DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.5,
          minChildSize: 0.3,
          maxChildSize: 0.95,
          snap: true,
          snapSizes: const <double>[0.5],
          builder: (context, scrollController) => _FilterSheet(
            initial: filters,
            query: query,
            scrollController: scrollController,
          ),
        ),
      );
    case CatalogSet.cupertino:
      return c.showCupertinoSheet<SearchFilters>(
        context: context,
        scrollableBuilder: (context, scrollController) => _FilterSheet(
          initial: filters,
          query: query,
          scrollController: scrollController,
        ),
      );
  }
}

class _FilterSheet extends StatefulWidget {
  const _FilterSheet({
    required this.initial,
    required this.query,
    required this.scrollController,
  });

  final SearchFilters initial;
  final String query;
  final ScrollController scrollController;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late SearchFilters _draft = widget.initial;

  int get _matchCount => products
      .where(
        (item) =>
            matchesQuery(item, widget.query) && matchesFilters(_draft, item),
      )
      .length;

  void _change(SearchFilters draft) => setState(() => _draft = draft);

  void _reset() => _change(noFilters);

  void _apply() => Navigator.of(context).pop(_draft);

  List<T> _toggled<T>(List<T> list, T value) => list.contains(value)
      ? list.where((item) => item != value).toList()
      : <T>[...list, value];

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final set = SettingsScope.setOf(context);
    final title = AppType.titleMedium.copyWith(color: palette.onSurface);
    final sections = <Widget>[
      _section(
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: <Widget>[
              Expanded(child: Text('Price', style: title)),
              Text(
                priceLabel(_draft),
                key: const Key('SHP-06-price-label'),
                style: AppType.bodyMedium.copyWith(
                  color: palette.onSurfaceVariant,
                  fontFeatures: const <FontFeature>[
                    FontFeature.tabularFigures(),
                  ],
                ),
              ),
            ],
          ),
          ShopRangeSlider(
            keyPrefix: 'SHP-06-price',
            low: _draft.minPrice.toDouble(),
            high: _draft.maxPrice.toDouble(),
            min: priceFloor.toDouble(),
            max: priceCeiling.toDouble(),
            divisions: (priceCeiling - priceFloor) ~/ 5,
            label: (value) => '\$${value.round()}',
            onChanged: (low, high) => _change(
              _draft.copyWith(minPrice: low.round(), maxPrice: high.round()),
            ),
          ),
        ],
      ),
      _section(
        children: <Widget>[
          Text('Size', style: title),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (final size in allSizes)
                ShopChip(
                  key: Key('SHP-06-size-$size'),
                  label: size,
                  showsCheck: true,
                  selected: _draft.sizes.contains(size),
                  onTap: () => _change(
                    _draft.copyWith(sizes: _toggled(_draft.sizes, size)),
                  ),
                ),
            ],
          ),
        ],
      ),
      _section(
        children: <Widget>[
          Text('Colour', style: title),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: <Widget>[
              for (final group in colorGroups)
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    ShopColorSwatch(
                      key: Key('SHP-06-color-${group.name}'),
                      color: group.swatch.color,
                      label: group.label,
                      selected: _draft.colors.contains(group),
                      showsCheck: true,
                      darkCheck: group.needsDarkCheck,
                      onTap: () => _change(
                        _draft.copyWith(colors: _toggled(_draft.colors, group)),
                      ),
                    ),
                    const SizedBox(height: 2),
                    ExcludeSemantics(
                      child: Text(
                        group.label,
                        style: AppType.labelSmall.copyWith(
                          color: palette.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
      Column(
        children: <Widget>[
          _SwitchRow(
            switchKey: const Key('SHP-06-sale'),
            title: 'On sale only',
            value: _draft.onSaleOnly,
            onChanged: (on) => _change(_draft.copyWith(onSaleOnly: on)),
          ),
          const ShopDivider(),
          _SwitchRow(
            switchKey: const Key('SHP-06-new'),
            title: 'New in only',
            value: _draft.newOnly,
            onChanged: (on) => _change(_draft.copyWith(newOnly: on)),
          ),
          const ShopDivider(),
          // A filter the shop does not offer yet, as a switch that is off and cannot be used.
          const _SwitchRow(
            switchKey: Key('SHP-06-nearby'),
            title: 'In stock near me',
            detail: 'Not available yet',
            value: false,
            onChanged: null,
          ),
        ],
      ),
    ];
    final list = ListView(
      controller: widget.scrollController,
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
      children: <Widget>[
        for (final section in sections) ...<Widget>[
          section,
          const SizedBox(height: 20),
        ],
      ],
    );
    final showLabel = 'Show $_matchCount';
    switch (set) {
      case CatalogSet.material:
        return Column(
          key: const Key('SHP-06-filter-sheet'),
          children: <Widget>[
            // The header holds Show, so it can be reached at half height too.
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 16, 8),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        'Filters',
                        style: AppType.titleLarge.copyWith(
                          color: palette.onSurface,
                        ),
                      ),
                    ),
                  ),
                  m.TextButton(
                    key: const Key('SHP-06-filter-reset'),
                    onPressed: _reset,
                    child: const Text('Reset'),
                  ),
                  const SizedBox(width: 4),
                  m.FilledButton(
                    key: const Key('SHP-06-filter-apply'),
                    onPressed: _apply,
                    child: Text(showLabel),
                  ),
                ],
              ),
            ),
            Expanded(child: list),
          ],
        );
      case CatalogSet.cupertino:
        return c.CupertinoPageScaffold(
          key: const Key('SHP-06-filter-sheet'),
          backgroundColor: palette.background,
          navigationBar: c.CupertinoNavigationBar(
            automaticallyImplyLeading: false,
            leading: c.CupertinoButton(
              key: const Key('SHP-06-filter-reset'),
              padding: EdgeInsets.zero,
              onPressed: _reset,
              child: const Text('Reset'),
            ),
            middle: const Text('Filters'),
            trailing: c.CupertinoButton(
              key: const Key('SHP-06-filter-apply'),
              padding: EdgeInsets.zero,
              onPressed: _apply,
              child: Text(
                showLabel,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ),
          child: SafeArea(bottom: false, child: list),
        );
    }
  }

  Widget _section({required List<Widget> children}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (final child in children) ...<Widget>[
          if (child != children.first) const SizedBox(height: 8),
          child,
        ],
      ],
    );
  }
}

/// A line with a title, an optional second line and the set's switch at the end. The whole
/// line flips the switch, as a settings row does. Null [onChanged] makes a switch that is off
/// and cannot be used. The switch has [switchKey].
class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.switchKey,
    required this.title,
    required this.value,
    required this.onChanged,
    this.detail,
  });

  final Key switchKey;
  final String title;
  final String? detail;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final enabled = onChanged != null;
    final change = onChanged;
    final Widget toggle = switch (SettingsScope.setOf(context)) {
      CatalogSet.material => m.Switch(
        key: switchKey,
        value: value,
        onChanged: change,
        thumbIcon: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? Icon(ShopIcons.check.material, size: 16)
              : null,
        ),
      ),
      CatalogSet.cupertino => c.CupertinoSwitch(
        key: switchKey,
        value: value,
        activeTrackColor: palette.accent,
        onChanged: change,
      ),
    };
    return Semantics(
      toggled: value,
      enabled: enabled,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: change == null ? null : () => change(!value),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      style: AppType.bodyLarge.copyWith(
                        color: enabled
                            ? palette.onSurface
                            : palette.onSurfaceVariant,
                      ),
                    ),
                    if (detail != null)
                      Text(
                        detail!,
                        style: AppType.bodySmall.copyWith(
                          color: palette.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              toggle,
            ],
          ),
        ),
      ),
    );
  }
}
