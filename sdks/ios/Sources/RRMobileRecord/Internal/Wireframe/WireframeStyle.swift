import CoreGraphics

struct Shadow: Equatable {
  var color: String
  var offsetX: CGFloat
  var offsetY: CGFloat
  var blur: CGFloat

  var json: JSONValue {
    var out: [String: JSONValue] = ["color": .string(color), "blur": .number(r1(blur))]
    if offsetX != 0 { out["offsetX"] = .number(r1(offsetX)) }
    if offsetY != 0 { out["offsetY"] = .number(r1(offsetY)) }
    return .object(out)
  }
}

struct Gradient: Equatable {
  var linear: Bool
  var stops: [GradientStop]
  var from = CGPoint.zero
  var to = CGPoint.zero
  var center = CGPoint.zero
  var radius: CGFloat = 0

  var json: JSONValue {
    var out: [String: JSONValue] = [
      "type": .string(linear ? "linear" : "radial"),
      "stops": .array(
        stops.map { ["offset": .number(r2($0.offset)), "color": .string($0.color)] }),
    ]
    if linear {
      out["from"] = [.number(r2(from.x)), .number(r2(from.y))]
      out["to"] = [.number(r2(to.x)), .number(r2(to.y))]
    } else {
      out["center"] = [.number(r2(center.x)), .number(r2(center.y))]
      out["radius"] = .number(r1(radius))
    }
    return .object(out)
  }
}

struct GradientStop: Equatable {
  var offset: CGFloat
  var color: String
}

struct Transform: Equatable {
  var rotation: Double = 0
  var scaleX: Double = 1
  var scaleY: Double = 1
  var originX: Double = 0.5
  var originY: Double = 0.5

  var isIdentity: Bool {
    abs(rotation) < 0.01 && abs(scaleX - 1) < 0.001 && abs(scaleY - 1) < 0.001
  }

  var json: JSONValue {
    var out: [String: JSONValue] = [:]
    if abs(rotation) >= 0.01 { out["rotation"] = .number((rotation * 100).rounded() / 100) }
    if abs(scaleX - 1) >= 0.001 { out["scaleX"] = .number((scaleX * 1000).rounded() / 1000) }
    if abs(scaleY - 1) >= 0.001 { out["scaleY"] = .number((scaleY * 1000).rounded() / 1000) }
    if abs(originX - 0.5) >= 0.001 { out["originX"] = .number((originX * 1000).rounded() / 1000) }
    if abs(originY - 0.5) >= 0.001 { out["originY"] = .number((originY * 1000).rounded() / 1000) }
    return .object(out)
  }
}

/// A line along the edge of every letter (specs/format/wireframes.md#outlined-letters).
struct TextStroke: Equatable {
  var width: CGFloat
  var color: String

  var json: JSONValue { .object(["width": .number(r2(width)), "color": .string(color)]) }
}

/// The style of a wireframe (specs/format/wireframes.md#style). A property that is nil is left out.
struct Style: Equatable {
  var backgroundColor: String?
  var opacity: Double?
  var borderWidth: CGFloat?
  var borderColor: String?
  /// One number, or four: top left, top right, bottom right, bottom left.
  var borderRadius: [CGFloat]?
  var clip = false
  var backgroundGradient: Gradient?
  var shadow: Shadow?
  var transform: Transform?
  /// What lies behind the box is blurred. Twice the standard deviation, in points.
  var backdropBlur: CGFloat?
  /// The wireframe and what it holds are blurred. Twice the standard deviation, in points.
  var blur: CGFloat?

  var color: String?
  /// The letters are filled with a gradient, in place of `color`.
  var colorGradient: Gradient?
  var fontSize: CGFloat?
  var fontWeight: Int?
  var italic: Bool?
  var fontFamily: String?
  var textAlign: String?
  var lineHeight: CGFloat?
  var letterSpacing: CGFloat?
  var textDecoration: String?
  /// `double`, `dotted`, `dashed` or `wavy`; nil for solid lines.
  var textDecorationStyle: String?
  var textDecorationColor: String?
  var textDecorationThickness: CGFloat?
  var textShadow: Shadow?
  var textStroke: TextStroke?
  /// How wide the letters are, as a percentage of their normal width.
  var fontStretch: CGFloat?
  /// `small-caps` or `all-small-caps`.
  var fontVariant: String?
  /// How far the letters are raised above their baseline. Only in a span.
  var baselineShift: CGFloat?
  var textIndent: CGFloat?
  var paragraphSpacing: CGFloat?

  var isEmpty: Bool { self == Style() }

  /// - Parameters:
  ///   - whole: true for the style of a whole wireframe, where a value equal to the format's default is
  ///     left out, and false for a span, which names every property it changes.
  ///   - paragraphs: false for an input, which has one paragraph and no space after it
  ///     (specs/format/wireframes.md#for-text-and-inputs, rule 1).
  func json(whole: Bool = true, paragraphs: Bool = true) -> JSONValue? {
    var out: [String: JSONValue] = [:]
    if let backgroundColor { out["backgroundColor"] = .string(backgroundColor) }
    if let opacity, opacity < 1 { out["opacity"] = .number((opacity * 100).rounded() / 100) }
    if let borderWidth, borderWidth > 0 {
      out["borderWidth"] = .number(r1(borderWidth))
      if let borderColor { out["borderColor"] = .string(borderColor) }
    }
    if let borderRadius, borderRadius.contains(where: { $0 > 0 }) {
      out["borderRadius"] =
        borderRadius.count == 4
        ? .array(borderRadius.map { .number(r1($0)) })
        : .number(r1(borderRadius[0]))
    }
    if clip { out["clip"] = true }
    if let backgroundGradient { out["backgroundGradient"] = backgroundGradient.json }
    if let shadow { out["shadow"] = shadow.json }
    if let transform, !transform.isIdentity { out["transform"] = transform.json }
    if let backdropBlur, backdropBlur > 0 { out["backdropBlur"] = .number(r1(backdropBlur)) }
    if let blur, blur > 0 { out["blur"] = .number(r1(blur)) }

    if let color, !(whole && color == "#000000") { out["color"] = .string(color) }
    if let colorGradient { out["colorGradient"] = colorGradient.json }
    if let fontSize, !(whole && fontSize == 14) { out["fontSize"] = .number(r1(fontSize)) }
    if let fontWeight, !(whole && fontWeight == 400) {
      out["fontWeight"] = .number(Double(fontWeight))
    }
    if italic == true { out["fontStyle"] = "italic" }
    if let fontFamily, !(whole && fontFamily == "sans-serif") {
      out["fontFamily"] = .string(fontFamily)
    }
    if let textAlign, !(whole && textAlign == "left") { out["textAlign"] = .string(textAlign) }
    if let lineHeight, lineHeight > 0 { out["lineHeight"] = .number(r1(lineHeight)) }
    if let letterSpacing, letterSpacing != 0 { out["letterSpacing"] = .number(r2(letterSpacing)) }
    if let textDecoration { out["textDecoration"] = .string(textDecoration) }
    if let textDecorationStyle, !(whole && textDecorationStyle == "solid") {
      out["textDecorationStyle"] = .string(textDecorationStyle)
    }
    if let textDecorationColor { out["textDecorationColor"] = .string(textDecorationColor) }
    if let textDecorationThickness, textDecorationThickness > 0 {
      out["textDecorationThickness"] = .number(r1(textDecorationThickness))
    }
    if let textShadow { out["textShadow"] = textShadow.json }
    if let textStroke, textStroke.width > 0 { out["textStroke"] = textStroke.json }
    if let fontStretch, fontStretch > 0, !(whole && abs(fontStretch - 100) < 0.5) {
      out["fontStretch"] = .number(r1(fontStretch))
    }
    if let fontVariant { out["fontVariant"] = .string(fontVariant) }
    if let baselineShift, r3(Double(baselineShift)) != 0 {
      out["baselineShift"] = .number(r3(Double(baselineShift)))
    }
    if let textIndent, whole, textIndent != 0 { out["textIndent"] = .number(r1(textIndent)) }
    if let paragraphSpacing, whole, paragraphs, paragraphSpacing > 0 {
      out["paragraphSpacing"] = .number(r1(paragraphSpacing))
    }
    return out.isEmpty ? nil : .object(out)
  }
}
