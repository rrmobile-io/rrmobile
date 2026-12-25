import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';

import '../drawing/affine.dart';
import '../drawing/box_reader.dart';
import '../drawing/colors.dart';
import '../drawing/corners.dart';
import '../drawing/drawing.dart';
import '../tree/wireframe.dart';
import 'closing.dart';
import 'frame.dart';
import 'pictures.dart';
import 'reading_context.dart';

/// Boxes whose look is read from their properties, and not from what they draw.
extension Boxes on ReadingContext {
  /// A box with one of Flutter's two decorations, read from the decoration (rules 20 to 24).
  /// False for any other decoration, which is recorded by what it draws.
  bool readDecorated(RenderDecoratedBox box, Frame next, ui.Offset offset) {
    final BoxLook? look = BoxReader.decoration(
      box.decoration,
      next.size,
      box.configuration.textDirection,
    );
    if (look == null) {
      return false;
    }
    final Frame parent = next.parent!;
    Wireframe? picture;
    final DecorationImage? image = look.image;
    if (image != null) {
      // A picture in a decoration is an image in the box (rule 23).
      picture = wire(
        reader.ids.part(box, 'image'),
        WireframeType.image,
        next.at,
        next.size,
      )..ownerIdentifier = next.owner;
      final String? src = pictureUrl(image.image);
      if (src != null && src.isNotEmpty) {
        picture.src = src;
      }
      final String? fit = pictureFit(image.fit);
      if (fit != null) {
        picture.put('fit', fit);
      }
    }
    final List<DrawOp>? sides = look.sides;
    if (box.position == DecorationPosition.foreground) {
      // A decoration in front is a view over the children (rule 24).
      if (look.style.isNotEmpty || picture != null || sides != null) {
        final Wireframe front = wire(
          reader.ids.part(box, 'front'),
          WireframeType.view,
          next.at,
          next.size,
        )..style = look.style.isEmpty ? null : look.style;
        final List<Wireframe> inside = <Wireframe>[
          ?picture,
          if (sides != null) ...?makeDrawing(next, sides, 'sides'),
        ];
        reader.place(inside, next.at);
        front.children = inside.isEmpty ? null : inside;
        next.last = front;
      }
    } else {
      if (look.style.isNotEmpty) {
        next.style = look.style;
      }
      if (picture != null) {
        next.children.add(picture);
        next.force = true;
      }
      if (sides != null) {
        next.over = sides;
        next.overStays = true;
        next.painted = 1;
      }
    }
    paintInside(box.child, next, offset);
    close(next, parent.children);
    return true;
  }

  /// A box with a color, a shape and a height above what is behind it, read from its
  /// properties (rule 9).
  bool readPhysical(RenderBox box, Frame next, ui.Offset offset) {
    final Map<String, Object?> style = <String, Object?>{};
    ui.Color color;
    double elevation;
    ui.Color shadow;
    Clip clip;
    RenderBox? child;
    if (box is RenderPhysicalModel) {
      color = box.color;
      elevation = box.elevation;
      shadow = box.shadowColor;
      clip = box.clipBehavior;
      child = box.child;
      if (box.shape == BoxShape.circle) {
        style['borderRadius'] = tidy(next.size.shortestSide / 2);
      } else {
        final BorderRadius? radius = box.borderRadius;
        if (radius != null) {
          final Object? value = radiusOfRRect(
            radius.toRRect(ui.Offset.zero & next.size).scaleRadii(),
          );
          if (value != null) {
            style['borderRadius'] = value;
          }
        }
      }
    } else if (box is RenderPhysicalShape) {
      color = box.color;
      elevation = box.elevation;
      shadow = box.shadowColor;
      clip = box.clipBehavior;
      child = box.child;
      final CustomClipper<ui.Path>? clipper = box.clipper;
      Map<String, Object?>? known;
      if (clipper is ShapeBorderClipper) {
        known = BoxReader.shapeStyle(
          clipper.shape,
          next.size,
          clipper.textDirection,
        );
        // The border of the shape is drawn by another render object, which records it.
        known?.remove('borderWidth');
        known?.remove('borderColor');
      }
      if (known != null) {
        style.addAll(known);
      } else if (clipper != null) {
        try {
          final ui.Path path = clipper.getClip(next.size);
          final Object? value = radiusOfPath(path, ui.Offset.zero & next.size);
          if (value != null) {
            style['borderRadius'] = value;
          }
        } catch (_) {
          // A shape that cannot be asked is recorded as its box.
        }
      }
    } else {
      return false;
    }
    if (!isClear(color)) {
      style['backgroundColor'] = colorText(color);
    }
    if (elevation > 0 && !isClear(shadow)) {
      style['elevation'] = tidy(elevation);
    }
    if (clip != Clip.none) {
      style['clip'] = true;
      next.ownClip = true;
    }
    if (style.isNotEmpty) {
      next.style = style;
    }
    paintInside(child, next, offset);
    close(next, next.parent!.children);
    return true;
  }
}
