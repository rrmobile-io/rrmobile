import 'dart:ui' show Rect;

import '../../options.dart';
import '../drawing/affine.dart';

/// The types of a wireframe, as `specs/format/wireframes.md` names them.
abstract final class WireframeType {
  static const String root = 'root';
  static const String view = 'view';
  static const String text = 'text';
  static const String input = 'input';
  static const String checkbox = 'checkbox';
  static const String radio = 'radio';
  static const String toggle = 'switch';
  static const String slider = 'slider';
  static const String progress = 'progress';
  static const String image = 'image';
  static const String placeholder = 'placeholder';

  /// A web view whose page is recorded. The page comes in web page events.
  static const String web = 'web';

  /// True for the types that are controls.
  static bool isControl(String type) =>
      type == checkbox ||
      type == radio ||
      type == toggle ||
      type == slider ||
      type == progress;
}

/// Whether the texts of a wireframe are masked, as the markers and selectors around it decide.
enum MaskScope {
  /// Masked when a keyword or a pattern says so.
  byDefault,

  /// Masked: a mask marker or `maskTextSelector` holds here.
  always,

  /// Not masked: an unmask marker holds here.
  never,
}

/// One thing on the screen as a reading found it. Positions and sizes are in logical pixels,
/// rounded to one decimal place. Text, values and image addresses are still as the app shows
/// them: the masker applies the privacy rules and makes the [Node] that goes into an event.
class Wireframe {
  Wireframe(this.id, this.type, this.x, this.y, this.width, this.height);

  int id;
  String type;

  /// Where it is, measured from the wireframe that holds it.
  double x;
  double y;
  double width;
  double height;

  String? identifier;
  Map<String, Object?>? style;
  List<Wireframe>? children;

  /// The text of a text wireframe.
  String? text;
  List<int>? lineBreaks;
  List<Map<String, Object?>>? spans;

  /// The places among a text's letters that hold other wireframes.
  List<InlineBox>? inline;

  /// The value of an input, as typed.
  String? value;

  /// The address of a network image, before `transformImageUrlFn`. A `data:` URL is written as
  /// it is.
  String? src;

  /// Every other property of the wireframe's type, written into the event as it is: `checked`,
  /// `fit`, `vector`, `label`, `scrollY` and the like.
  Map<String, Object?>? props;

  // The rest never reaches an event.

  /// While a reading is made: where the wireframe's box is in the root, before any transform of
  /// its own, and that transform. Its place in the wireframe around it is worked out from them.
  Affine? at;
  Affine? turn;

  /// The ID Flutter gave the native view this wireframe stands for.
  int? nativeViewId;

  /// The options of the `RRWebView` around the native view.
  WebViewOptions? web;

  /// Where it is in the root, after every transform around it, for finding the wireframe under
  /// a pointer.
  Rect? bounds;

  /// True when what is inside is cut off at [bounds]: a point outside is not inside any child.
  bool clips = false;

  /// The identifier of the widget this wireframe is a part of, when it has none of its own: the
  /// text of a button belongs to the button. The app's mask functions see it.
  String? ownerIdentifier;

  MaskScope mask = MaskScope.byDefault;

  /// Changes to this input's value, and to everything inside it, are not recorded.
  bool ignored = false;
  bool focused = false;
  InputKind? inputKind;
  bool password = false;

  void add(Wireframe child) => (children ??= <Wireframe>[]).add(child);

  void put(String key, Object? value) =>
      (props ??= <String, Object?>{})[key] = value;

  void putStyle(String key, Object? value) =>
      (style ??= <String, Object?>{})[key] = value;

  /// True when this wireframe, or one inside it, is a text or an input.
  bool get hasText {
    if (type == WireframeType.text || type == WireframeType.input) {
      return true;
    }
    final List<Wireframe>? list = children;
    if (list == null) {
      return false;
    }
    for (final Wireframe child in list) {
      if (child.hasText) {
        return true;
      }
    }
    return false;
  }
}

/// A place among the letters of a text that holds other wireframes.
class InlineBox {
  InlineBox({
    required this.offset,
    required this.width,
    required this.height,
    this.verticalAlign,
    this.children = const <Wireframe>[],
  });

  /// The offset of the box's character, U+FFFC, in the text.
  final int offset;
  final double width;
  final double height;

  /// Where the box sits in its line. Null is the baseline.
  final String? verticalAlign;
  final List<Wireframe> children;
}

/// One wireframe as it goes into an event. Made after masking, and never changed afterwards.
class Node {
  const Node({
    required this.id,
    required this.type,
    required this.props,
    required this.children,
    this.ignored = false,
    this.focused = false,
  });

  final int id;
  final String type;

  /// Every property except `id`, `type` and `children`, in the order it is written.
  final Map<String, Object?> props;
  final List<Node> children;
  final bool ignored;
  final bool focused;

  /// The JSON shape, with everything inside it.
  Map<String, Object?> toMap() => <String, Object?>{
    'id': id,
    'type': type,
    ...props,
    if (children.isNotEmpty)
      'children': <Object?>[for (final Node child in children) child.toMap()],
  };
}
