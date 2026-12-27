// The reading asks render objects what only their parents and Flutter itself ask: to paint, and
// what they tell accessibility.
// ignore_for_file: invalid_use_of_protected_member

import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart' show SnapshotPainter;

import '../drawing/affine.dart';
import '../drawing/blur.dart';
import '../privacy/privacy_rules.dart';
import '../tree/wireframe.dart';
import 'boxes.dart';
import 'closing.dart';
import 'controls.dart';
import 'frame.dart';
import 'layer_pushes.dart';
import 'native_views.dart';
import 'paragraphs.dart';
import 'pictures.dart';
import 'reading_context.dart';
import 'widget_scan.dart';

/// The `PaintingContext` render objects paint into. It keeps what they ask for as wireframes
/// and makes no layer that reaches the engine (feature spec 011, rules 1 and 2).
class ScreenContext extends ReadingContext with LayerPushes {
  ScreenContext(super.reader, super.screenCanvas, super.frame);

  @override
  void paintChild(RenderObject child, ui.Offset offset) {
    final List<Wireframe> into = frame.children;
    final int from = into.length;
    _paintOne(child, offset);
    if (reader.offered.isEmpty) {
      return;
    }
    // The first render object under an `RRUnmask` that holds one password field: the marker
    // shows the password only when the field is alone in it (specs/platforms/flutter.md,
    // Markers, rule 6).
    final Wireframe? field = reader.offered.remove(child);
    if (field != null && _alone(into, from, field) == true) {
      field.mask = MaskScope.never;
    }
  }

  /// Whether [field] is the only content among [list] from [from] on: true when it is there
  /// and everything else is a box or a drawing, false when anything else is, and null when
  /// the field is not there. A text, another input, a picture and a placeholder are content.
  static bool? _alone(List<Wireframe> list, int from, Wireframe field) {
    bool? found;
    for (int i = from; i < list.length; i++) {
      final Wireframe wireframe = list[i];
      if (identical(wireframe, field)) {
        found = true;
        continue;
      }
      final bool drawing =
          wireframe.type == WireframeType.image &&
          wireframe.src == null &&
          (wireframe.props?.containsKey('vector') ?? false);
      if (wireframe.type != WireframeType.view && !drawing) {
        return false;
      }
      final List<Wireframe>? children = wireframe.children;
      if (children != null) {
        final bool? inside = _alone(children, 0, field);
        if (inside == false) {
          return false;
        }
        found = inside ?? found;
      }
    }
    return found;
  }

  void _paintOne(RenderObject child, ui.Offset offset) {
    if (child.isRepaintBoundary && offset != ui.Offset.zero) {
      // Flutter paints a repaint boundary into a layer of its own, from zero, and keeps where
      // it is on that layer. The reading hands every `paint` the offset Flutter hands it: a
      // render object that writes the offset into a layer it keeps, as the target and the
      // follower of a `LayerLink` and a shader mask do, then writes what is there already
      // (rule 2).
      final int saves = screenCanvas.getSaveCount();
      screenCanvas.save();
      screenCanvas.translate(offset.dx, offset.dy);
      try {
        paintChild(child, ui.Offset.zero);
      } finally {
        screenCanvas.restoreToCount(saves);
      }
      return;
    }
    final Frame parent = frame;
    // A widget that paints its child twice is recorded where it is painted first.
    if (reader.seen[child] == reader.stamp) {
      return;
    }
    reader.seen[child] = reader.stamp;
    reader.objects++;
    ui.Size size;
    double dx = offset.dx;
    double dy = offset.dy;
    if (child is RenderBox) {
      // A box that is not laid out is left out, with what is inside it (rule 7).
      if (!child.hasSize) {
        return;
      }
      size = child.size;
    } else {
      // A sliver has the bounds it paints in (rule 8).
      final ui.Rect bounds = child.paintBounds;
      if (bounds.isFinite) {
        size = bounds.size;
        dx += bounds.left;
        dy += bounds.top;
      } else {
        size = ui.Size.zero;
      }
    }
    if (!size.isFinite) {
      return;
    }
    final Affine opened = screenCanvas.matrix;
    final Affine at = opened.translated(dx, dy);
    final bool first = parent.painted == 0;
    settle(parent);
    parent.painted++;
    if (parent.scrolls && first && identical(child.parent, parent.object)) {
      // The content of a scrolling view: everything inside is placed in it (rule 55).
      parent.inner = at;
      parent.content = size;
    }

    final WidgetFacts? facts = reader.scan.of(child);
    final RenderObject? shownFor = facts?.shownFor;
    if (shownFor != null && reader.ignoredSliders[shownFor] == reader.stamp) {
      // The bubble of an ignored slider stands where the value puts it
      // (specs/platforms/flutter.md, Markers, rule 4). The page under it is read before it.
      return;
    }
    final String? identifier = facts?.identifier;
    final int flags = identifier == null ? 0 : reader.rules.flags(identifier);
    if (PrivacyRules.blocks(flags, marker: facts?.block ?? false)) {
      // A blocked widget is a box of its size, and its painting code is not run (rule 59).
      parent.children.add(
        wire(reader.ids.of(child), WireframeType.placeholder, at, size)
          ..identifier = identifier
          ..put('label', 'blocked'),
      );
      return;
    }
    final bool maskMarker = facts?.mask ?? false;
    final bool unmaskMarker = facts?.unmask ?? false;
    final MaskScope scope = PrivacyRules.scopeOf(
      PrivacyRules.ownScope(
        maskMarker: maskMarker,
        unmaskMarker: unmaskMarker,
        flags: flags,
        sensitive: facts?.sensitive ?? false,
      ),
      parent.scope,
    );
    final bool ignore =
        parent.ignore ||
        (facts?.ignore ?? false) ||
        flags & PrivacyRules.ignore != 0;
    final String? owner = identifier ?? parent.owner;
    // A text belongs to the identifier of the widget it is alone in.
    final int textFlags = identifier != null
        ? flags
        : (parent.object is RenderObjectWithChildMixin ? parent.flags : 0);

    if (showsNativeView(child) || child is TextureBox) {
      readNativeView(child, parent, facts, at, size, identifier, scope, ignore);
      return;
    }
    if (size.isEmpty &&
        (child is RenderParagraph ||
            child is RenderEditable ||
            child is RenderImage)) {
      return;
    }
    if (child is RenderImage) {
      final Wireframe image =
          wire(reader.ids.of(child), WireframeType.image, at, size)
            ..identifier = identifier
            ..ownerIdentifier = owner;
      final String? src = facts?.imageUrl ?? pictureUrl(facts?.provider);
      if (src != null && src.isNotEmpty) {
        image.src = src;
      }
      final String? fit = pictureFit(child.fit);
      if (fit != null) {
        image.put('fit', fit);
      }
      final double? shown = child.opacity?.value;
      if (shown != null && shown < 1) {
        if (shown <= 0) {
          return;
        }
        image.putStyle('opacity', tidy2(shown));
      }
      parent.children.add(image);
      return;
    }
    if (child is RenderEditable) {
      final Wireframe input =
          wire(reader.ids.of(child), WireframeType.input, at, size)
            ..identifier = identifier
            ..ownerIdentifier = owner;
      reader.texts.editable(child, facts?.editable, input);
      input.mask = reader.rules.inputScope(
        kind: input.inputKind,
        password: input.password,
        scope: scope,
        maskMarker: maskMarker,
        unmaskMarker: unmaskMarker,
      );
      input.ignored = ignore;
      parent.children.add(input);
      final RenderObject? within = facts?.unmaskWithin;
      if (within != null && input.password && !maskMarker && !unmaskMarker) {
        // Whether the marker shows the password is known when everything in it is read.
        reader.offered[within] = input;
      }
      return;
    }

    final Frame next = Frame(child, at, size, parent)
      ..opened = opened
      ..dx = dx
      ..dy = dy
      ..identifier = identifier
      ..scope = scope
      ..ignore = ignore
      ..owner = owner
      ..flags = textFlags
      ..inControl = parent.inControl
      // A render object with an identifier or a marker is always a wireframe (rule 12).
      ..force =
          identifier != null ||
          maskMarker ||
          unmaskMarker ||
          (facts?.ignore ?? false);

    // A transparency or a blur that the render object keeps in a layer of its own (rule 10).
    if (child.isRepaintBoundary) {
      try {
        final ContainerLayer? layer = child.layer;
        if (layer is OpacityLayer) {
          next.opacity = (layer.alpha ?? 255) / 255;
        } else if (layer is ImageFilterLayer) {
          next.blur = blurOf(layer.imageFilter);
        }
      } catch (_) {
        // No layer to read.
      }
      if (next.opacity <= 0) {
        return;
      }
    }

    if (child is RenderParagraph) {
      readParagraph(child, next, parent, textFlags);
      return;
    }
    final Type type = child.runtimeType;
    if (type == RenderDecoratedBox &&
        readDecorated(child as RenderDecoratedBox, next, offset)) {
      return;
    }
    if ((type == RenderPhysicalModel || type == RenderPhysicalShape) &&
        readPhysical(child as RenderBox, next, offset)) {
      return;
    }

    if (ignore && isWholeInput(child, facts)) {
      next.wholeInput = true;
      next.force = true;
    }

    Still? still;
    if (!parent.inControl) {
      still = readControl(child, next);
      if (still != null && !isDue(still, next)) {
        // A progress indicator keeps what it showed while only its animation moves (rule 45).
        final Wireframe kept = wire(reader.ids.of(child), next.type, at, size)
          ..identifier = identifier
          ..props = next.props
          ..children = still.children.isEmpty ? null : still.children;
        putLook(kept, next);
        parent.children.add(kept);
        return;
      }
    }
    if (ignore && (next.wholeInput || next.type == WireframeType.slider)) {
      reader.ignoredSliders[child] = reader.stamp;
    }
    if (child is RenderAbstractViewport) {
      // A view that scrolls is always a wireframe, and cuts what is inside it (rules 12, 55
      // and 56).
      next.force = true;
      next.ownClip = true;
      (next.style ??= <String, Object?>{})['clip'] = true;
      next.scrolls =
          child is! RenderViewportBase &&
          child is RenderObjectWithChildMixin<RenderBox>;
    }
    if (child is RenderAnnotatedRegion<Object>) {
      // It shows nothing itself, and its painting code makes a new layer each time and keeps
      // it in place of the one in the app's layers. What is inside it is painted without it.
      next.clipBase = screenCanvas.clipCount;
      paintInside(child.child, next, offset);
    } else if (facts?.snapshot case final SnapshotPainter painter) {
      // It may paint a picture of its child, as a page does while it opens or closes, and it
      // makes that picture when it has none. Its painter paints the child itself just as well.
      paintLive(child as RenderProxyBox, painter, next, offset);
    } else {
      paintObject(child, next, offset);
    }
    final List<Wireframe> made = <Wireframe>[];
    close(next, made);
    if (still != null && made.length == 1) {
      still.children = made.first.children ?? <Wireframe>[];
    }
    parent.children.addAll(made);
  }
}
