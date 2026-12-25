import '../../options.dart';

/// The plugins of [options] that take part in a recording. One with a reserved name is reported
/// and left out. In a [guest]'s part of a recording the event processors are not called, which is
/// reported too.
List<RecordPlugin> recordedPlugins(
  RecordOptions options,
  void Function(Object error) report, {
  required bool guest,
}) {
  final List<RecordPlugin> plugins = <RecordPlugin>[];
  for (final RecordPlugin plugin in options.plugins) {
    if (plugin.name.startsWith('rrmobile/')) {
      // A reserved name (specs/api/plugins.md, rule 2).
      report(RRMobileError('the plugin name "${plugin.name}" is reserved'));
    } else {
      plugins.add(plugin);
    }
  }
  // The events are not made in Dart (feature spec 012, rule 26).
  if (guest &&
      plugins.any((RecordPlugin plugin) => plugin.eventProcessor != null)) {
    report(
      const RRMobileError(
        'a plugin\'s eventProcessor is not called in a recording that the native SDK makes',
      ),
    );
  }
  return plugins;
}

/// The observers of a recording's plugins, from its start to its end.
class PluginObservers {
  PluginObservers(this._report);

  final void Function(Object error) _report;
  final List<void Function()> _stops = <void Function()>[];

  /// Starts the observer of each of [plugins]. What one observes goes to [observed], with the
  /// plugin's name.
  void start(
    List<RecordPlugin> plugins,
    void Function(String name, Object? payload) observed,
  ) {
    for (final RecordPlugin plugin in plugins) {
      final void Function() Function(void Function(Object? payload), Object?)?
      observer = plugin.observer;
      if (observer == null) {
        continue;
      }
      try {
        _stops.add(
          observer(
            (Object? payload) => observed(plugin.name, payload),
            plugin.options,
          ),
        );
      } catch (error) {
        _report(error);
      }
    }
  }

  void stop() {
    for (final void Function() stop in _stops) {
      try {
        stop();
      } catch (error) {
        _report(error);
      }
    }
  }
}
