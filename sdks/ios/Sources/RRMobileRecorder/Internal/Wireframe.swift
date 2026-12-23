import CoreGraphics
import Foundation

func r1(_ value: CGFloat) -> Double { (Double(value) * 10).rounded() / 10 }
func r2(_ value: CGFloat) -> Double { (Double(value) * 100).rounded() / 100 }
func r3(_ value: Double) -> Double { (value * 1000).rounded() / 1000 }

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
            "stops": .array(stops.map { ["offset": .number(r2($0.offset)), "color": .string($0.color)] }),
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

    var isIdentity: Bool { abs(rotation) < 0.01 && abs(scaleX - 1) < 0.001 && abs(scaleY - 1) < 0.001 }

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
            out["borderRadius"] = borderRadius.count == 4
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
        if let fontWeight, !(whole && fontWeight == 400) { out["fontWeight"] = .number(Double(fontWeight)) }
        if italic == true { out["fontStyle"] = "italic" }
        if let fontFamily, !(whole && fontFamily == "sans-serif") { out["fontFamily"] = .string(fontFamily) }
        if let textAlign, !(whole && textAlign == "left") { out["textAlign"] = .string(textAlign) }
        if let lineHeight, lineHeight > 0 { out["lineHeight"] = .number(r1(lineHeight)) }
        if let letterSpacing, letterSpacing != 0 { out["letterSpacing"] = .number(r2(letterSpacing)) }
        if let textDecoration { out["textDecoration"] = .string(textDecoration) }
        if let textDecorationStyle, !(whole && textDecorationStyle == "solid") { out["textDecorationStyle"] = .string(textDecorationStyle) }
        if let textDecorationColor { out["textDecorationColor"] = .string(textDecorationColor) }
        if let textDecorationThickness, textDecorationThickness > 0 { out["textDecorationThickness"] = .number(r1(textDecorationThickness)) }
        if let textShadow { out["textShadow"] = textShadow.json }
        if let textStroke, textStroke.width > 0 { out["textStroke"] = textStroke.json }
        if let fontStretch, fontStretch > 0, !(whole && abs(fontStretch - 100) < 0.5) { out["fontStretch"] = .number(r1(fontStretch)) }
        if let fontVariant { out["fontVariant"] = .string(fontVariant) }
        if let baselineShift, r3(Double(baselineShift)) != 0 { out["baselineShift"] = .number(r3(Double(baselineShift))) }
        if let textIndent, whole, textIndent != 0 { out["textIndent"] = .number(r1(textIndent)) }
        if let paragraphSpacing, whole, paragraphs, paragraphSpacing > 0 { out["paragraphSpacing"] = .number(r1(paragraphSpacing)) }
        return out.isEmpty ? nil : .object(out)
    }
}

struct Span: Equatable {
    var start: Int
    var end: Int
    var style: Style
    var link = false

    var json: JSONValue {
        var out: [String: JSONValue] = ["start": .number(Double(start)), "end": .number(Double(end))]
        if let style = style.json(whole: false) { out["style"] = style }
        if link { out["link"] = true }
        return .object(out)
    }
}

/// Room among the letters of a text that holds other wireframes, such as a picture in a sentence
/// (specs/format/wireframes.md#inline-content).
struct InlineBox {
    /// The offset of the box's U+FFFC character in the text.
    var offset: Int
    var size: CGSize
    var verticalAlign: String?
    var children: [Node]

    var json: JSONValue {
        var out: [String: JSONValue] = [
            "offset": .number(Double(offset)), "width": .number(r1(size.width)), "height": .number(r1(size.height)),
        ]
        if let verticalAlign, verticalAlign != "baseline" { out["verticalAlign"] = .string(verticalAlign) }
        if !children.isEmpty { out["children"] = .array(children.map(\.json)) }
        return .object(out)
    }
}

enum NodeType: String {
    case root, view, text, input, slider, progress, image, web, placeholder
    case switchControl = "switch"
}

/// The letters of an icon as a drawing: its box, measured from the corner of the text's box, and
/// the outlines of the letters in their colors.
struct Glyphs {
    var frame: CGRect
    var vector: JSONValue
}

/// One wireframe as it was read, before masking (specs/format/wireframes.md). It is built on the main
/// thread, handed to the SDK's queue and not touched on the main thread again.
final class Node: @unchecked Sendable {
    var id: Int
    var type: NodeType
    /// The position in the parent and the size.
    var frame: CGRect
    var identifier: String?
    /// A second identifier of the same view, which is not part of the wireframe: a React Native view's
    /// `nativeID` beside its `testID`. A keyword masks the text when it is a word of either
    /// (feature spec 010, rule 12).
    var otherIdentifier: String?
    var style = Style()
    var disabled = false
    var children: [Node] = []
    /// How far a scrolling wireframe's content has moved. Nil for a wireframe that does not scroll.
    var scroll: CGPoint?
    /// How far a scrolling wireframe's content reaches, the room the platform keeps at its ends included.
    var contentSize: CGSize?

    var text: String?
    var lineBreaks: [Int]?
    var spans: [Span]?
    /// Boxes among the letters of a text, each on a U+FFFC character.
    var inline: [InlineBox]?
    var masked = false

    var inputKind: InputKind?
    var isPassword = false
    var value: String?
    /// True for the input the keyboard types into. It is not part of the wireframe; a change is a focus or blur event.
    var focused = false

    var checked: Bool?
    var number: Double?
    var minimum: Double?
    var maximum: Double?
    var shape: String?

    var src: String?
    var fit: String?
    var vector: JSONValue?
    var label: String?

    /// What the nearest marker, selector or sensitivity mark around the view says: true masks, false unmasks.
    var maskDecision: Bool?

    /// For a text written only in the letters of an icon font: the drawing of the letters' outlines.
    /// It is not part of the wireframe. Unless the text is masked, it is recorded as this drawing
    /// (feature spec 009, rule 34).
    var glyphs: Glyphs?

    /// The whole text of a text the screen cut short. It is not part of the wireframe: the patterns that
    /// mask a text are matched against it, and it is dropped once that is decided (specs/api/privacy.md#keywords-and-patterns).
    var wholeText: String?

    /// True for an input or a control inside an ignore marker, or one that `ignoreSelector` matches.
    /// Changes to its value are not recorded.
    var ignored = false
    /// True for a password input that carries an unmask marker itself.
    var unmaskedItself = false
    /// For the box around an input that draws a border or holds pictures: the input in it.
    var ownInput: Node?

    /// True for a picture that the toolkit draws in one color, as it draws an icon.
    var isOneColor = false
    /// True for a picture whose `src` is the address the image URL marker gave. `transformImageUrlFn`
    /// sees it before it is recorded.
    var hasNetworkSrc = false

    /// For one of a marker's two views while the UI is read. It is no wireframe, and is gone before
    /// the reading is handed on.
    var edge: MarkerView?
    /// For a `web` wireframe: the web view it stands for.
    var webKey: ObjectIdentifier?
    /// For the view that shows Flutter: the guest that draws inside it (feature spec 012, rule 20).
    /// What the guest shows is not read here: the guest hands it over.
    var guestKey: Guest?
    /// The host's copy of what that guest shows, which the pipeline sets on its queue. Its wireframes
    /// are written after this one's own children. The copy changes with what the guest hands over and is
    /// not compared by `Differ`: the guest's changes are emitted as they arrive.
    var guest: GuestTree?
    /// For the view that shows Flutter: the native views inside what the guest shows, as this reading
    /// found them. They are not among `children`: each goes into the guest's subtree, under the guest's
    /// wireframe that stands for it (feature spec 012, rule 33).
    var natives: [NativeNode]?

    /// True for a UIKit view that draws nothing itself. It is no wireframe: what it holds is recorded in
    /// the view around it. Set while the UI is read, and gone before the reading is handed on.
    var passes = false
    /// True for what lies over a scrolling view and does not scroll with it. It is recorded after that
    /// view, and a view that holds the two and nothing else is no wireframe either.
    var floats = false

    init(id: Int, type: NodeType, frame: CGRect) {
        self.id = id
        self.type = type
        self.frame = frame
    }

    var json: JSONValue {
        var out = properties
        var inside = children.map(\.json)
        if let shown = guest?.json { inside.append(shown) }
        if !inside.isEmpty { out["children"] = .array(inside) }
        return .object(out)
    }

    /// Everything the wireframe says about itself, without its children.
    var properties: [String: JSONValue] {
        var out: [String: JSONValue] = [
            "id": .number(Double(id)),
            "type": .string(type.rawValue),
            "width": .number(r1(frame.width)),
            "height": .number(r1(frame.height)),
        ]
        if type != .root {
            out["x"] = .number(r1(frame.minX))
            out["y"] = .number(r1(frame.minY))
        }
        if let identifier { out["identifier"] = .string(identifier) }
        if let style = style.json(paragraphs: type != .input) { out["style"] = style }
        if disabled { out["disabled"] = true }
        if let scroll {
            out["scrollX"] = .number(r1(scroll.x))
            out["scrollY"] = .number(r1(scroll.y))
            if let contentSize, contentSize.width > 0, contentSize.height > 0 {
                out["contentWidth"] = .number(r1(contentSize.width))
                out["contentHeight"] = .number(r1(contentSize.height))
            }
        }
        switch type {
        case .text:
            out["text"] = .string(text ?? "")
            // An empty list says the text was on one line; no list says the lines are not known.
            if let lineBreaks { out["lineBreaks"] = .array(lineBreaks.map { .number(Double($0)) }) }
            if let spans, !spans.isEmpty { out["spans"] = .array(spans.map(\.json)) }
            if let inline, !inline.isEmpty { out["inline"] = .array(inline.map(\.json)) }
            // UIKit and SwiftUI make a line taller for the letters they raise or lower in it (feature spec 008).
            let shifted = { (style: Style) in style.baselineShift.map { r3(Double($0)) != 0 } ?? false }
            if shifted(style) || spans?.contains(where: { shifted($0.style) }) == true { out["shiftGrowsLines"] = true }
        case .input:
            out["inputType"] = .string(isPassword ? "password" : (inputKind ?? .text).rawValue)
            out["value"] = .string(value ?? "")
        case .switchControl:
            out["checked"] = .bool(checked ?? false)
        case .slider:
            out["value"] = .number(r3(number ?? 0))
            out["min"] = .number(r3(minimum ?? 0))
            out["max"] = .number(r3(maximum ?? 1))
        case .progress:
            if let number { out["value"] = .number(r3(number)) }
            out["shape"] = .string(shape ?? "linear")
        case .image:
            if let src { out["src"] = .string(src) } else if let vector { out["vector"] = vector }
            if let fit { out["fit"] = .string(fit) }
        case .placeholder:
            if let label { out["label"] = .string(label) }
        case .root, .view, .web:
            break
        }
        if masked { out["masked"] = true }
        return out
    }

    /// True when the other wireframe says the same about itself. Children are not compared.
    func hasSameProperties(as other: Node) -> Bool {
        id == other.id && type == other.type && frame == other.frame && identifier == other.identifier && style == other.style
            && disabled == other.disabled && scroll == other.scroll && contentSize == other.contentSize && text == other.text && lineBreaks == other.lineBreaks
            && spans == other.spans && masked == other.masked && inputKind == other.inputKind && isPassword == other.isPassword
            && value == other.value && checked == other.checked && number == other.number && minimum == other.minimum
            && maximum == other.maximum && shape == other.shape && src == other.src && fit == other.fit && vector == other.vector
            && label == other.label && TreeReaderInline.same(inline, other.inline)
    }

    /// How many wireframes this one and everything in it are. The wireframes in inline boxes belong to their text.
    var count: Int { children.reduce(1) { $0 + $1.count } }
}

/// A native view inside what a guest shows: what was read of it, and the ID of the guest's wireframe it
/// belongs in (feature spec 012, rule 33).
struct NativeNode {
    let anchor: Int
    let node: Node
}

/// Compares the inline boxes of two readings of a text by what they record.
enum TreeReaderInline {
    static func same(_ one: [InlineBox]?, _ other: [InlineBox]?) -> Bool {
        switch (one, other) {
        case (nil, nil): return true
        case let (one?, other?): return one.count == other.count && zip(one, other).allSatisfy { $0.json == $1.json }
        default: return false
        }
    }
}
