import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../markers.dart';
import '../../options.dart';

/// Counts the markers that were turned on or off, or given another identifier, since the app
/// started. On the web the guest reads the screen in the frame of such a change while an HTML
/// view is shown: rrweb records that view without waiting for the next reading (feature spec
/// 016, rule 17).
int markerChanges = 0;

/// What the widgets say about a render object, which the render object does not know itself:
/// its markers, its identifier, the address of its picture, the field it types into
/// (decision 0033, point 4).
class WidgetFacts {
  bool block = false;
  bool ignore = false;
  bool mask = false;
  bool unmask = false;

  /// Inside a `SensitiveContent` that says so.
  bool sensitive = false;
  String? identifier;

  /// How strong [identifier] is: 3 for `RRIdentifier`, 2 for `Semantics`, 1 for a string key.
  int identifierRank = 0;

  /// The address an `RRImageUrl` gives, for a `RenderImage`.
  String? imageUrl;

  /// The provider of the `Image` widget around a `RenderImage`.
  ImageProvider? provider;

  /// It holds a whole input: a text field with its hint and its counter, or a range slider. An
  /// ignore marker holds for all of it (specs/platforms/flutter.md, Markers, rule 4).
  bool wholeInput = false;

  /// For what an `OverlayPortal` shows over the page: the one render object its own child comes
  /// down to. A Material slider shows the bubble with its value so.
  RenderObject? shownFor;

  /// The painter of a `SnapshotWidget`, for its render object, which may paint a picture of its
  /// child in place of the child.
  SnapshotPainter? snapshot;

  /// The state of the `EditableText` around a `RenderEditable`.
  EditableTextState? editable;

  /// The options of the `RRWebView` around a platform view.
  WebViewOptions? web;

  /// For a `RenderEditable`: an `RRUnmask` is around this one field and no other. The render
  /// object is the first one under that marker. The marker shows a password when the reading
  /// finds the field alone in it (specs/api/privacy.md, Password inputs, rule 3).
  RenderObject? unmaskWithin;
}

/// Counts the text fields inside one `RRUnmask`.
class _UnmaskOffer {
  int fields = 0;
  WidgetFacts? first;

  /// The first render object under the marker.
  RenderObject? root;
}

/// The address an `RRImageUrl` gives to the first image inside it.
class _UrlOffer {
  _UrlOffer(this.url);

  final String url;
  bool taken = false;
}

class _WebOffer {
  _WebOffer(this.options);

  final WebViewOptions options;
  bool taken = false;
}

/// What is carried down from widgets to the first render object below them.
class _Pending {
  bool block = false;
  bool ignore = false;
  bool mask = false;
  bool unmask = false;
  bool sensitive = false;
  bool wholeInput = false;

  /// The `RRUnmask` whose first render object is the one this is carried to.
  _UnmaskOffer? offer;
  String? identifier;
  int identifierRank = 0;

  bool get isEmpty =>
      !block &&
      !ignore &&
      !mask &&
      !unmask &&
      !sensitive &&
      !wholeInput &&
      identifier == null;
}

/// Walks the element tree once per reading and notes, for each render object, what the widgets
/// around it say. The reading then asks by render object.
class WidgetScan {
  Expando<WidgetFacts> _facts = Expando<WidgetFacts>('rrmobile facts');

  /// `material`, `cupertino` or `flutter`: the app's root widget by its name. Found once.
  String toolkit = 'flutter';
  bool _toolkitKnown = false;

  /// Whether a class of widgets is Material's `RangeSlider`, by its name.
  final Map<Type, bool> _rangeSliders = <Type, bool>{};

  /// The direction of the app's first `Directionality`.
  TextDirection? direction;

  /// The title of the app's first `Title` widget.
  String? title;

  /// True when the app shows a `SensitiveContent` that says its content is sensitive, on the
  /// screen or under another page: Flutter then marks its whole native view as sensitive on
  /// Android 15 and newer.
  bool sensitive = false;

  /// How many elements the last scan visited.
  int visited = 0;

  WidgetFacts? of(RenderObject object) => _facts[object];

  WidgetFacts _for(RenderObject object) => _facts[object] ??= WidgetFacts();

  /// Reads the whole element tree under [root].
  void scan(Element root) {
    _facts = Expando<WidgetFacts>('rrmobile facts');
    visited = 0;
    sensitive = false;
    _visit(root, null, null, null, null, null, null, null);
    // A name is looked for in the first scan that finds an app widget, and never again.
    if (visited > 0 && toolkit != 'flutter') {
      _toolkitKnown = true;
    }
  }

  void _visit(
    Element element,
    _Pending? pending,
    ImageProvider? provider,
    _UrlOffer? url,
    EditableTextState? editable,
    _WebOffer? web,
    _UnmaskOffer? unmask,
    RenderObject? field,
  ) {
    visited++;
    final Widget widget = element.widget;
    _Pending? carried = pending;
    _UnmaskOffer? opened;

    if (widget is RRMarker) {
      if (widget.enabled) {
        if (widget is RRIdentifier) {
          carried = _named(carried, widget.identifier, 3);
        } else if (widget is RRImageUrl) {
          url = _UrlOffer(widget.url);
        } else if (widget is RRWebView) {
          web = _WebOffer(widget.options);
        } else {
          carried ??= _Pending();
          if (widget is RRBlock) {
            carried.block = true;
          } else if (widget is RRIgnore) {
            carried.ignore = true;
          } else if (widget is RRMask) {
            // The marker nearest to the content wins over one further out.
            carried.mask = true;
            carried.unmask = false;
            carried.offer = null;
          } else if (widget is RRUnmask) {
            carried.unmask = true;
            carried.mask = false;
            unmask = _UnmaskOffer();
            opened = unmask;
            carried.offer = unmask;
          }
        }
      }
    } else if (widget is Semantics) {
      final String? identifier = widget.properties.identifier;
      if (identifier != null && identifier.isNotEmpty) {
        carried = _named(carried, identifier, 2);
      }
    } else if (widget is SensitiveContent) {
      if (widget.sensitivity == ContentSensitivity.sensitive) {
        sensitive = true;
        (carried ??= _Pending()).sensitive = true;
      }
    } else if (widget is Image) {
      provider = widget.image;
    } else if (widget is EditableText) {
      if (element is StatefulElement) {
        final State<StatefulWidget> state = element.state;
        if (state is EditableTextState) {
          editable = state;
        }
      }
      // The box nearest to the field is its own. One further out is the app's.
      if (field != null) {
        _for(field).wholeInput = true;
      }
    } else if (widget is TextFieldTapRegion) {
      // Material and Cupertino put it around a whole field, with its hint, its counter and its
      // buttons, so that a tap on one of them does not take the focus away.
      if (element is RenderObjectElement) {
        field = element.renderObject;
      }
    } else if (widget is Directionality) {
      direction ??= widget.textDirection;
    } else if (widget is Title) {
      title ??= widget.title;
    } else if (widget is OverlayPortal) {
      _linkOverlay(element);
    } else if (element is StatefulElement && _isRangeSlider(widget)) {
      (carried ??= _Pending()).wholeInput = true;
    }

    final Key? key = widget.key;
    if (key is ValueKey<String> && key.value.isNotEmpty) {
      carried = _named(carried, key.value, 1);
    }

    if (!_toolkitKnown && toolkit == 'flutter') {
      // One of the two places where a class name is read (decision 0036, points 8 and 9). A
      // build with --obfuscate has other names, and keeps `flutter`.
      final String name = widget.runtimeType.toString();
      if (name == 'MaterialApp') {
        toolkit = 'material';
      } else if (name == 'CupertinoApp') {
        toolkit = 'cupertino';
      }
    }

    if (element is RenderObjectElement) {
      final RenderObject object = element.renderObject;
      if (carried != null && !carried.isEmpty) {
        final WidgetFacts facts = _for(object);
        facts.block = facts.block || carried.block;
        facts.ignore = facts.ignore || carried.ignore;
        facts.mask = carried.mask;
        facts.unmask = carried.unmask;
        facts.sensitive = carried.sensitive;
        facts.wholeInput = facts.wholeInput || carried.wholeInput;
        carried.offer?.root = object;
        if (carried.identifier != null &&
            carried.identifierRank > facts.identifierRank) {
          facts.identifier = carried.identifier;
          facts.identifierRank = carried.identifierRank;
        }
      }
      carried = null;
      if (widget is SnapshotWidget) {
        _for(object).snapshot = widget.painter;
      }
      if (object is RenderImage) {
        if (provider != null || (url != null && !url.taken)) {
          final WidgetFacts facts = _for(object);
          facts.provider = provider;
          if (url != null && !url.taken) {
            facts.imageUrl = url.url;
            url.taken = true;
          }
        }
        provider = null;
      } else if (object is RenderEditable) {
        final WidgetFacts facts = _for(object);
        facts.editable = editable;
        if (unmask != null) {
          unmask.fields++;
          unmask.first ??= facts;
        }
      } else if (web != null && !web.taken && _showsNativeView(object)) {
        _for(object).web = web.options;
        web.taken = true;
      }
    }

    element.visitChildren((Element child) {
      _visit(child, carried, provider, url, editable, web, unmask, field);
    });
    if (opened != null && opened.fields == 1) {
      opened.first!.unmaskWithin = opened.root;
    }
  }

  /// Material's `RangeSlider` says nothing to accessibility at its own render object, and the SDK
  /// does not use Material. Where the name is another, as in a build with --obfuscate, the
  /// reading knows it by its shape (`Controls.isWholeInput`).
  bool _isRangeSlider(Widget widget) => _rangeSliders[widget.runtimeType] ??=
      widget.runtimeType.toString() == 'RangeSlider';

  /// Notes which render object the overlay child of [portal] belongs to, while it is shown. The
  /// overlay child hangs on the portal among the elements, and is painted elsewhere: its render
  /// object has another parent.
  void _linkOverlay(Element portal) {
    final Element? holder = _onlyChild(portal);
    final RenderObject? around = holder?.renderObject;
    if (holder == null || around == null) {
      return;
    }
    Element? own;
    RenderObject? shown;
    holder.visitChildren((Element child) {
      final RenderObject? object = child.renderObject;
      if (object != null && identical(object.parent, around)) {
        own = child;
      } else {
        shown = object;
      }
    });
    final RenderObject? over = shown;
    Element? at = own;
    if (over == null || at == null) {
      return;
    }
    while (true) {
      // A portal further in is nearer to what is inside it: a tooltip around a slider is not the
      // slider's.
      if (at!.widget is OverlayPortal) {
        return;
      }
      final Element? next = _onlyChild(at);
      if (next == null) {
        break;
      }
      at = next;
    }
    _for(over).shownFor = at.renderObject;
  }

  /// The child of [element] when it has exactly one.
  static Element? _onlyChild(Element element) {
    Element? only;
    int count = 0;
    element.visitChildren((Element child) {
      only = child;
      count++;
    });
    return count == 1 ? only : null;
  }

  /// Adds an identifier to what is carried down. A stronger kind wins; of two of one kind the
  /// outer one, which came first, stays.
  static _Pending _named(_Pending? pending, String identifier, int rank) {
    final _Pending result = pending ?? _Pending();
    if (rank > result.identifierRank) {
      result.identifier = identifier;
      result.identifierRank = rank;
    }
    return result;
  }

  static bool _showsNativeView(RenderObject object) =>
      object is PlatformViewRenderBox || object is RenderDarwinPlatformView;
}

/// True for a render object that shows a native view (feature spec 012, rule 31).
bool showsNativeView(RenderObject object) =>
    object is PlatformViewRenderBox || object is RenderDarwinPlatformView;

/// Flutter's ID for the native view a render object shows, or null when it shows none.
int? nativeViewId(RenderObject object) => switch (object) {
  PlatformViewRenderBox() => object.controller.viewId,
  RenderDarwinPlatformView() => object.viewController.id,
  _ => null,
};
