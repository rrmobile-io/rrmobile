import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../catalog/catalog_set.dart';

/// Light, dark, or what the system says.
enum ThemeChoice { system, light, dark }

/// Left to right, right to left, or what the locale says.
enum DirectionChoice { system, ltr, rtl }

/// The app's settings: the widget set, the theme, the text scale and the layout direction. Each
/// changes at run time, with no restart, and is kept for the next launch.
class AppSettings extends ChangeNotifier {
  AppSettings._(this._store);

  /// Settings that are not kept, for tests.
  AppSettings.inMemory({CatalogSet set = CatalogSet.material}) : _store = null {
    _set = set;
  }

  /// Reads the kept settings. A platform with no store starts from the defaults.
  static Future<AppSettings> load() async {
    SharedPreferences? store;
    try {
      store = await SharedPreferences.getInstance();
    } on Object {
      store = null;
    }
    final settings = AppSettings._(store);
    if (store != null) {
      settings._set =
          CatalogSet.named(store.getString('set')) ?? CatalogSet.material;
      settings._theme =
          _named(ThemeChoice.values, store.getString('theme')) ??
          ThemeChoice.system;
      settings._direction =
          _named(DirectionChoice.values, store.getString('direction')) ??
          DirectionChoice.system;
      settings._textScale = store.getDouble('textScale');
    }
    return settings;
  }

  static T? _named<T extends Enum>(List<T> values, String? name) {
    for (final value in values) {
      if (value.name == name) {
        return value;
      }
    }
    return null;
  }

  final SharedPreferences? _store;

  CatalogSet _set = CatalogSet.material;
  ThemeChoice _theme = ThemeChoice.system;
  DirectionChoice _direction = DirectionChoice.system;
  double? _textScale;

  /// The widget set the app is built with now.
  CatalogSet get set => _set;
  set set(CatalogSet value) {
    if (value == _set) {
      return;
    }
    _set = value;
    _store?.setString('set', value.name);
    notifyListeners();
  }

  ThemeChoice get theme => _theme;
  set theme(ThemeChoice value) {
    if (value == _theme) {
      return;
    }
    _theme = value;
    _store?.setString('theme', value.name);
    notifyListeners();
  }

  DirectionChoice get direction => _direction;
  set direction(DirectionChoice value) {
    if (value == _direction) {
      return;
    }
    _direction = value;
    _store?.setString('direction', value.name);
    notifyListeners();
  }

  /// The text scale the app sets, or null to follow the system's.
  double? get textScale => _textScale;
  set textScale(double? value) {
    if (value == _textScale) {
      return;
    }
    _textScale = value;
    if (value == null) {
      _store?.remove('textScale');
    } else {
      _store?.setDouble('textScale', value);
    }
    notifyListeners();
  }
}

/// Hands the settings down the tree. A widget that reads them is rebuilt when they change.
class SettingsScope extends InheritedNotifier<AppSettings> {
  const SettingsScope({
    super.key,
    required AppSettings settings,
    required super.child,
  }) : super(notifier: settings);

  static AppSettings of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<SettingsScope>();
    assert(scope != null, 'No SettingsScope above this widget');
    return scope!.notifier!;
  }

  /// The widget set in force.
  static CatalogSet setOf(BuildContext context) => of(context).set;
}
