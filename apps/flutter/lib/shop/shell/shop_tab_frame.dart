import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../catalog/catalog_set.dart';
import '../../settings/app_settings.dart';
import '../../theme/palette.dart';
import '../components/shop_icons.dart';
import '../components/shop_page.dart';
import '../data/shop_state.dart';
import '../shop_routes.dart';

/// The frame of the shop's four tabs: the tabs' stacks, and the tab bar under them, with the
/// number of things in the bag on the bag tab.
///
/// Under Material the bar is an [m.NavigationBar] in an [m.Scaffold], with a dot on the
/// profile tab while the wishlist has something in it, as the Android app has. Under
/// Cupertino it is a [c.CupertinoTabBar] under the stacks, in a frame of base widgets, with a
/// badge made of base widgets, as the iOS app has. [c.CupertinoTabScaffold] is not used: it
/// keeps a tab controller and a page per tab of its own, and builds each tab's content
/// separately, so it cannot hold the one [StatefulNavigationShell] that keeps the four stacks.
///
/// The bar hides on the screens that cover it in the other apps: details, photo search,
/// checkout and the store locator. Tapping the tab in front goes back to its first screen.
class ShopTabFrame extends StatelessWidget {
  const ShopTabFrame({super.key, required this.shell, required this.location});

  /// The four stacks, from the router.
  final StatefulNavigationShell shell;

  /// The location in front, which says whether the bar shows.
  final Uri location;

  void _select(int index) {
    shell.goBranch(index, initialLocation: index == shell.currentIndex);
  }

  @override
  Widget build(BuildContext context) {
    final shop = ShopScope.of(context);
    final palette = Palette.of(context);
    final barShows = shopTabBarShows(location);
    final bagCount = shop.bagCount;
    switch (SettingsScope.setOf(context)) {
      case CatalogSet.material:
        return m.Scaffold(
          body: shell,
          bottomNavigationBar: !barShows
              ? null
              : m.NavigationBar(
                  key: const Key('SHP-tabs'),
                  selectedIndex: shell.currentIndex,
                  onDestinationSelected: _select,
                  destinations: <Widget>[
                    const m.NavigationDestination(
                      key: Key('SHP-tab-home'),
                      icon: ShopIcon(ShopIcons.home),
                      selectedIcon: ShopIcon(ShopIcons.homeSelected),
                      label: 'Home',
                    ),
                    const m.NavigationDestination(
                      key: Key('SHP-tab-search'),
                      icon: ShopIcon(ShopIcons.search),
                      label: 'Search',
                    ),
                    m.NavigationDestination(
                      key: const Key('SHP-tab-bag'),
                      icon: ShopBadge(
                        key: const Key('SHP-tab-bag-badge'),
                        count: bagCount,
                        child: const ShopIcon(ShopIcons.bag),
                      ),
                      selectedIcon: ShopBadge(
                        key: const Key('SHP-tab-bag-badge'),
                        count: bagCount,
                        child: const ShopIcon(ShopIcons.bagSelected),
                      ),
                      label: 'Bag',
                    ),
                    m.NavigationDestination(
                      key: const Key('SHP-tab-profile'),
                      icon: ShopBadge(
                        count: 0,
                        dot: shop.favorites.isNotEmpty,
                        child: const ShopIcon(ShopIcons.person),
                      ),
                      selectedIcon: ShopBadge(
                        count: 0,
                        dot: shop.favorites.isNotEmpty,
                        child: const ShopIcon(ShopIcons.personSelected),
                      ),
                      label: 'Profile',
                    ),
                  ],
                ),
        );
      case CatalogSet.cupertino:
        final content = barShows
            ? MediaQuery.removePadding(
                context: context,
                removeBottom: true,
                child: shell,
              )
            : shell;
        return ColoredBox(
          color: palette.background,
          child: Column(
            children: <Widget>[
              Expanded(child: content),
              if (barShows)
                c.CupertinoTabBar(
                  key: const Key('SHP-tabs'),
                  currentIndex: shell.currentIndex,
                  onTap: _select,
                  backgroundColor: palette.surfaceContainerLow,
                  activeColor: palette.onSurface,
                  inactiveColor: palette.onSurfaceVariant,
                  border: Border(
                    top: BorderSide(color: palette.outlineVariant, width: 0),
                  ),
                  items: <BottomNavigationBarItem>[
                    _item(
                      'home',
                      'Home',
                      ShopIcons.home,
                      ShopIcons.homeSelected,
                    ),
                    _item(
                      'search',
                      'Search',
                      ShopIcons.search,
                      ShopIcons.search,
                    ),
                    _item(
                      'bag',
                      'Bag',
                      ShopIcons.bag,
                      ShopIcons.bagSelected,
                      badge: bagCount,
                    ),
                    _item(
                      'profile',
                      'Profile',
                      ShopIcons.person,
                      ShopIcons.personSelected,
                    ),
                  ],
                ),
            ],
          ),
        );
    }
  }

  BottomNavigationBarItem _item(
    String name,
    String label,
    ShopIcons icon,
    ShopIcons activeIcon, {
    int badge = 0,
  }) {
    Widget glyph(ShopIcons which) => KeyedSubtree(
      key: Key('SHP-tab-$name'),
      child: ShopBadge(
        key: badge > 0 ? Key('SHP-tab-$name-badge') : null,
        count: badge,
        child: Icon(which.cupertino),
      ),
    );
    return BottomNavigationBarItem(
      icon: glyph(icon),
      activeIcon: glyph(activeIcon),
      label: label,
    );
  }
}
