import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../catalog/catalog_set.dart';
import '../../settings/app_settings.dart';
import '../../theme/palette.dart';
import '../../theme/type.dart';
import '../components/components.dart';
import '../data/search_filters.dart';
import '../data/shop_account.dart';
import '../data/shop_state.dart';

/// What the search shows while its field is open: recent and popular searches before
/// anything is typed, then suggestions with the typed part in bold. A row runs its search
/// with [onSearch]; a recent search has a button that forgets it, and a suggestion one that
/// puts it in the field with [onFill]. Under Material its rows are [m.ListTile]s, as the
/// Android app's are; under Cupertino [c.CupertinoListTile]s.
///
/// Keyed `SHP-06-suggestions`, its rows `SHP-06-suggestion-<words>`, and their buttons
/// `SHP-06-forget-<words>` and `SHP-06-fill-<words>`, as in the other apps.
class SearchSuggestions extends StatelessWidget {
  const SearchSuggestions({
    super.key,
    required this.typed,
    required this.onSearch,
    required this.onFill,
  });

  /// What is in the field now.
  final String typed;
  final ValueChanged<String> onSearch;
  final ValueChanged<String> onFill;

  @override
  Widget build(BuildContext context) {
    final shop = ShopScope.of(context);
    final palette = Palette.of(context);
    final clean = typed.trim();
    final rows = <Widget>[];
    Widget title(String text) => Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 4),
      child: Semantics(
        header: true,
        child: Text(
          text,
          style: AppType.labelLarge.copyWith(color: palette.onSurfaceVariant),
        ),
      ),
    );
    if (clean.isEmpty) {
      final recent = shop.recentSearches;
      if (recent.isNotEmpty) {
        rows.add(title('Recent searches'));
        for (final words in recent) {
          rows.add(
            _SuggestionRow(
              words: words,
              icon: _RowIcon.recent,
              label: Text(words),
              onTap: () => onSearch(words),
              trailing: _RowButton(
                key: Key('SHP-06-forget-$words'),
                icon: ShopIcons.close,
                label: 'Forget “$words”',
                onPressed: () => ShopScope.read(context).forgetSearch(words),
              ),
            ),
          );
        }
      }
      rows.add(title('Popular right now'));
      for (final words in popularSearches) {
        rows.add(
          _SuggestionRow(
            words: words,
            icon: _RowIcon.search,
            label: Text(words),
            onTap: () => onSearch(words),
          ),
        );
      }
    } else {
      final found = suggestionsFor(typed);
      if (found.isEmpty) {
        rows.add(
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'No suggestions. Press search to look anyway.',
              style: AppType.bodyMedium.copyWith(
                color: palette.onSurfaceVariant,
              ),
            ),
          ),
        );
      }
      for (final words in found) {
        rows.add(
          _SuggestionRow(
            words: words,
            icon: _RowIcon.search,
            label: Text.rich(_bold(words, clean)),
            onTap: () => onSearch(words),
            trailing: _RowButton(
              key: Key('SHP-06-fill-$words'),
              icon: ShopIcons.arrowForward,
              label: 'Put “$words” in the search field',
              // The arrow points up to the field, toward the start of the line.
              turns: Directionality.of(context) == TextDirection.ltr
                  ? -0.375
                  : 0.375,
              onPressed: () => onFill(words),
            ),
          ),
        );
      }
    }
    return Column(
      key: const Key('SHP-06-suggestions'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: rows,
    );
  }

  /// [text] with the first place it holds [part] in bold.
  static TextSpan _bold(String text, String part) {
    final at = text.toLowerCase().indexOf(part.toLowerCase());
    if (at < 0 || part.isEmpty) {
      return TextSpan(text: text);
    }
    final end = math.min(at + part.length, text.length);
    return TextSpan(
      children: <InlineSpan>[
        TextSpan(text: text.substring(0, at)),
        TextSpan(
          text: text.substring(at, end),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        TextSpan(text: text.substring(end)),
      ],
    );
  }
}

enum _RowIcon { recent, search }

class _SuggestionRow extends StatelessWidget {
  const _SuggestionRow({
    required this.words,
    required this.icon,
    required this.label,
    required this.onTap,
    this.trailing,
  });

  final String words;
  final _RowIcon icon;
  final Widget label;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final set = SettingsScope.setOf(context);
    final glyph = switch (icon) {
      _RowIcon.recent => switch (set) {
        CatalogSet.material => m.Icons.history,
        CatalogSet.cupertino => c.CupertinoIcons.clock,
      },
      _RowIcon.search => ShopIcons.search.of(set),
    };
    final leading = Icon(glyph, size: 20, color: palette.onSurfaceVariant);
    final text = DefaultTextStyle.merge(
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: AppType.bodyLarge.copyWith(color: palette.onSurface),
      child: label,
    );
    return Semantics(
      label: words,
      child: switch (set) {
        CatalogSet.material => m.ListTile(
          key: Key('SHP-06-suggestion-$words'),
          leading: leading,
          title: text,
          trailing: trailing,
          onTap: onTap,
        ),
        CatalogSet.cupertino => c.CupertinoListTile(
          key: Key('SHP-06-suggestion-$words'),
          leading: leading,
          title: text,
          trailing: trailing,
          onTap: onTap,
        ),
      },
    );
  }
}

/// A small icon button at the end of a suggestion row.
class _RowButton extends StatelessWidget {
  const _RowButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.turns = 0,
  });

  final ShopIcons icon;
  final String label;
  final VoidCallback onPressed;

  /// How far the glyph is turned, in whole turns.
  final double turns;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final glyph = Transform.rotate(
      angle: turns * 2 * math.pi,
      child: ShopIcon(icon, size: 18, color: palette.onSurfaceVariant),
    );
    return switch (SettingsScope.setOf(context)) {
      CatalogSet.material => m.IconButton(
        tooltip: label,
        onPressed: onPressed,
        icon: glyph,
      ),
      CatalogSet.cupertino => Semantics(
        label: label,
        button: true,
        excludeSemantics: true,
        child: c.CupertinoButton(
          padding: EdgeInsets.zero,
          minimumSize: const Size(44, 44),
          onPressed: onPressed,
          child: glyph,
        ),
      ),
    };
  }
}
