import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';

import '../drawing/affine.dart';
import '../fonts/icons.dart';
import '../privacy/privacy_rules.dart';
import '../text/icon_text.dart';
import '../text/text_reader.dart';
import '../tree/wireframe.dart';
import 'closing.dart';
import 'frame.dart';
import 'reading_context.dart';

/// Texts, the widgets among their letters, and the icons of icon fonts.
extension Paragraphs on ReadingContext {
  void readParagraph(
    RenderParagraph paragraph,
    Frame next,
    Frame parent,
    int textFlags,
  ) {
    final ParagraphReading reading;
    try {
      reading = reader.texts.read(paragraph);
    } catch (_) {
      // A paragraph that cannot be asked now is left out of this reading.
      return;
    }
    final IconText? icon = reading.icon;
    if (icon != null) {
      // An icon of an icon font is a picture, not a text (rule 32). Masking does not change it.
      final Wireframe image = wire(
        reader.ids.of(paragraph),
        WireframeType.image,
        next.at,
        next.size,
      )..identifier = next.identifier;
      final IconPicture picture = reader.icons.picture(
        icon,
        next.size,
        pixelsAllowed: next.scope != MaskScope.always,
        inlineIconSize: reader.options.inlineIconSize,
        density: reader.density,
      );
      if (picture.waiting) {
        reader.waiting = true;
      }
      if (picture.vector != null) {
        image.put('vector', picture.vector);
      } else if (picture.src != null) {
        image.src = picture.src;
      }
      putLook(image, next);
      parent.children.add(image);
      return;
    }
    final Wireframe text =
        wire(reader.ids.of(paragraph), WireframeType.text, next.at, next.size)
          ..identifier = next.identifier
          ..ownerIdentifier = next.owner
          ..text = reading.text
          ..lineBreaks = reading.lineBreaks
          ..spans = reading.spans
          ..style = Map<String, Object?>.of(reading.style)
          ..mask = PrivacyRules.textScope(next.scope, textFlags);
    putLook(text, next);
    if (reading.placeholders.isNotEmpty) {
      // The widgets among the letters, each in the box the paragraph left for it (rule 30).
      final List<InlineBox> boxes = <InlineBox>[];
      final Frame before = frame;
      RenderBox? child = paragraph.firstChild;
      int index = 0;
      while (child != null && index < reading.placeholders.length) {
        final TextParentData data = child.parentData! as TextParentData;
        final ui.Offset? where = data.offset;
        final List<Wireframe> inside = <Wireframe>[];
        if (where != null && child.hasSize) {
          final Affine origin = next.at.translated(where.dx, where.dy);
          final Frame box = Frame(paragraph, origin, child.size, next)
            ..scope = next.scope
            ..ignore = next.ignore
            ..owner = next.owner
            ..inControl = next.inControl;
          frame = box;
          final int saves = screenCanvas.getSaveCount();
          screenCanvas.save();
          screenCanvas.matrix = next.at;
          try {
            paintChild(child, where);
          } catch (_) {
            // Left out.
          }
          screenCanvas.restoreToCount(saves);
          frame = before;
          inside.addAll(box.children);
          reader.place(inside, origin);
        }
        boxes.add(
          InlineBox(
            offset: reading.offsets[index],
            width: round1(child.hasSize ? child.size.width : 0),
            height: round1(child.hasSize ? child.size.height : 0),
            verticalAlign: TextReader.verticalAlign(
              reading.placeholders[index],
            ),
            children: inside,
          ),
        );
        index++;
        child = paragraph.childAfter(child);
      }
      text.inline = boxes;
    }
    parent.children.add(text);
  }
}
