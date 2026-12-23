import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../catalog/catalog_set.dart';
import '../../settings/app_settings.dart';

/// The icons the shop uses, each with a Material and a Cupertino glyph, so a screen names what
/// it means and gets the glyph of the set in force: `ShopIcon(ShopIcons.bag)`. Every screen
/// and component of the shop uses these.
enum ShopIcons {
  home(m.Icons.home_outlined, c.CupertinoIcons.house),
  homeSelected(m.Icons.home, c.CupertinoIcons.house_fill),
  search(m.Icons.search, c.CupertinoIcons.search),
  bag(m.Icons.shopping_bag_outlined, c.CupertinoIcons.bag),
  bagSelected(m.Icons.shopping_bag, c.CupertinoIcons.bag_fill),
  person(m.Icons.person_outline, c.CupertinoIcons.person),
  personSelected(m.Icons.person, c.CupertinoIcons.person_fill),
  heart(m.Icons.favorite_border, c.CupertinoIcons.heart),
  heartFilled(m.Icons.favorite, c.CupertinoIcons.heart_fill),
  star(m.Icons.star, c.CupertinoIcons.star_fill),
  starEmpty(m.Icons.star_border, c.CupertinoIcons.star),
  back(m.Icons.arrow_back, c.CupertinoIcons.chevron_back),
  close(m.Icons.close, c.CupertinoIcons.xmark),
  settings(m.Icons.tune, c.CupertinoIcons.slider_horizontal_3),
  add(m.Icons.add, c.CupertinoIcons.add),
  remove(m.Icons.remove, c.CupertinoIcons.minus),
  eye(m.Icons.visibility_outlined, c.CupertinoIcons.eye),
  eyeOff(m.Icons.visibility_off_outlined, c.CupertinoIcons.eye_slash),
  camera(m.Icons.photo_camera_outlined, c.CupertinoIcons.camera),
  filter(m.Icons.filter_list, c.CupertinoIcons.line_horizontal_3_decrease),
  sort(m.Icons.sort, c.CupertinoIcons.arrow_up_arrow_down),
  check(m.Icons.check, c.CupertinoIcons.checkmark),
  arrowForward(m.Icons.arrow_forward, c.CupertinoIcons.arrow_right),
  location(m.Icons.location_on_outlined, c.CupertinoIcons.location),
  map(m.Icons.map_outlined, c.CupertinoIcons.map),
  photo(m.Icons.image_outlined, c.CupertinoIcons.photo),
  error(m.Icons.error_outline, c.CupertinoIcons.exclamationmark_circle),
  grid(m.Icons.grid_view, c.CupertinoIcons.square_grid_2x2),
  list(m.Icons.view_list_outlined, c.CupertinoIcons.list_bullet);

  const ShopIcons(this.material, this.cupertino);

  final IconData material;
  final IconData cupertino;

  /// The glyph of a set.
  IconData of(CatalogSet set) => switch (set) {
    CatalogSet.material => material,
    CatalogSet.cupertino => cupertino,
  };
}

/// An icon of [ShopIcons] in the glyph of the set in force. Made of base widgets: an [Icon].
class ShopIcon extends StatelessWidget {
  const ShopIcon(this.icon, {super.key, this.size, this.color, this.label});

  final ShopIcons icon;
  final double? size;
  final Color? color;

  /// What a screen reader says, or null for an icon that only decorates.
  final String? label;

  @override
  Widget build(BuildContext context) {
    return Icon(
      icon.of(SettingsScope.setOf(context)),
      size: size,
      color: color,
      semanticLabel: label,
    );
  }
}
