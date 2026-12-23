import '../../options.dart';

/// The package's script for the web, `assets/rrmobile_flutter.js`, as the guest uses it
/// (specs/feature-specs/016-flutter-on-the-web.md). The script holds rrmobile's rrweb record
/// plugin, calls the converter and places the frames; this is its `rrmobileFlutter.guest`.
abstract interface class WebPort {
  /// Makes sure the scripts are in the page, in the order of rule 39: the one the options
  /// name, else the one the page has, else the package's copy. With [record], rrweb's recorder
  /// too: a page that started rrweb itself needs none.
  Future<WebLoad> load(WebScripts scripts, {required bool record});

  /// Sets the guest's functions. True when rrweb records the page with the plugin.
  bool connect(WebPortListener listener);

  void disconnect();

  bool get recording;

  /// Puts the empty frame of the Flutter view [key] into the page, under the view (rule 46).
  void addView(String key);

  void removeView(String key);

  /// A hand-over of a whole layer: `{meta, node}` as JSON. [slot] names the place of the HTML
  /// view that a layer above 0 is over. False when the layer has no place in the recording yet;
  /// the script asks for it again when it has.
  bool tree(String key, int layer, String json, String? slot);

  /// The `data` of one incremental event of a layer, as JSON.
  void change(String key, int layer, String json);

  void removeLayer(String key, int layer);

  /// Where the HTML view of [slot] stands, for a layer that waits for its place.
  WebPlace place(String slot);

  /// An event beside the screen, as JSON. With [convert] it is in the wireframe format and the
  /// stream gains what the converter makes of it; without, it is rrweb's own.
  void event(String key, String json, {required bool convert});

  /// Starts rrweb with the plugin. [options] are rrweb's own, as JSON. [emit] receives each of
  /// rrweb's events as JSON, and [error] what rrweb reports to its `errorHandler`. Returns the
  /// function that stops it. Throws when rrweb is missing or records already.
  void Function() start(
    String options,
    void Function(String json, bool isCheckout) emit,
    void Function(String message)? error,
  );

  void takeFullSnapshot(bool isCheckout);

  /// Says of the HTML view with Flutter's ID [viewId] what the markers around it ask of rrweb,
  /// on the element Flutter keeps the view in (rule 17). With [open] rrweb records the view,
  /// with [mask] its texts as stars, and with [ignore] without what is typed into it. Without
  /// [open] the word is taken back: nothing inside a view is recorded that is not open.
  void markHtml(
    int viewId, {
    required bool open,
    required bool mask,
    required bool ignore,
  });

  /// Writes one warning to the browser's log.
  void warn(String message);
}

/// Where an HTML view stands in the page and in the recording
/// (specs/feature-specs/016-flutter-on-the-web.md, rule 58).
enum WebPlace {
  /// The plugin knows its place in the recording.
  known,

  /// Flutter shows it where the plugin looks, and rrweb has yet to record that.
  coming,

  /// The page is hidden, where Flutter draws nothing.
  hidden,

  /// Flutter does not show it yet.
  none,

  /// Flutter shows it somewhere the plugin does not look.
  unknown,
}

/// What the script tells the guest.
class WebPortListener {
  const WebPortListener({
    required this.started,
    required this.stopped,
    required this.wanted,
    required this.unblocked,
    required this.failed,
  });

  /// rrweb began to record with the plugin.
  final void Function() started;
  final void Function() stopped;

  /// A replay is missing these layers of the view: the guest hands them over again from what
  /// it holds (rule 8). Null for every layer.
  final void Function(String key, List<int>? layers) wanted;

  /// rrweb recorded these elements of Flutter's own without blocking them (rule 62).
  final void Function(List<String> tags) unblocked;
  final void Function(String message) failed;
}

/// What became of loading the scripts.
class WebLoad {
  /// Every script is in the page.
  const WebLoad.ok() : problem = null, absent = false;

  /// A script could not be loaded, or is not what the SDK can work with.
  const WebLoad.failed(String this.problem) : absent = false;

  /// The app named no script, and the page has not both. Until the package ships its copies
  /// (rule 40), that is a page which was not set up for a recording of rrweb's.
  const WebLoad.absent(String this.problem) : absent = true;

  /// Null when every script is in the page.
  final String? problem;
  final bool absent;
}
