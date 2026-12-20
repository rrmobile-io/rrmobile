import UIKit

/// Reads a picture that SwiftUI hands to its renderer as filled paths in one color, such as a symbol in
/// a glass button, as a vector drawing (specs/platforms/ios.md#images, rule 10).
///
/// The SDK asks the drawing for its `debugDescription` only, as it does for a text drawn this way
/// (see `DrawnText`). Whatever is not understood, down to one word, gives nil, and the drawing stays a
/// placeholder.
enum DrawnPaths {
    /// A drawing read from its description.
    struct Picture {
        /// The drawing's `vector`.
        var vector: JSONValue
        /// The one color it is drawn in.
        var tone: DrawnText.Tone
    }

    /// The drawing, or nil when its description draws anything but paths filled in one color.
    /// - Parameter tint: the color a filled path is shown in, as the effects around the drawing change it.
    static func picture(_ description: String, size: CGSize, tint: (DrawnText.Tone) -> DrawnText.Tone) -> Picture? {
        guard size.width > 0, size.height > 0, description.utf8.count <= DrawnText.longest,
              let root = DrawnText.parts(of: description),
              let top = root.list, top.count == 2, top[0].word == "display-list",
              let layer = top[1].list, layer.count == 2, layer[0].word == "layer",
              let contents = layer[1].list, contents.first?.word == "contents", contents.count > 1 else { return nil }
        var children: [JSONValue] = []
        var tone: DrawnText.Tone?
        var length = 0
        for draw in contents.dropFirst() {
            guard let items = draw.list, items.first?.word == "draw" else { return nil }
            var clips: [(path: String, inverse: Bool)] = []
            var values: [String: String] = [:]
            for item in items.dropFirst() {
                guard let list = item.list, let name = list.first?.word else { return nil }
                if name == "clip" {
                    var rest = Array(list.dropFirst())
                    let inverse = rest.first?.word == "inverse"
                    if inverse { rest.removeFirst() }
                    guard let pairs = pairs(rest), Set(pairs.keys).isSubset(of: ["CTM", "path", "transform"]),
                          let path = pairs["path"], let data = pathData(path, placed: placement(pairs)) else { return nil }
                    clips.append((data, inverse))
                } else {
                    guard list.count == 2, let value = list[1].word, values.updateValue(value, forKey: name) == nil else { return nil }
                }
            }
            guard Set(values.keys).isSubset(of: ["CTM", "path", "transform", "color", "alpha"]),
                  let path = values["path"], let data = pathData(path, placed: placement(values)),
                  var color = values["color"].flatMap(DrawnText.tone) else { return nil }
            if let alpha = values["alpha"] {
                guard let number = DrawnText.numbers(in: alpha), number.count == 1 else { return nil }
                color.alpha *= number[0]
            }
            let shown = tint(color)
            // One color, as a symbol is drawn. A picture in several is not read.
            if let tone, tone != shown { return nil }
            tone = shown
            var node: JSONValue = ["type": "path", "d": .string(data), "fill": .string(shown.hex)]
            length += data.utf8.count
            for clip in clips.reversed() {
                var group: [String: JSONValue] = ["type": "group", "children": [node]]
                if clip.inverse {
                    // Everything but the path: a box around the whole drawing, with the path cut out of it.
                    let box = "M-1000 -1000H\(Int(size.width) + 1000)V\(Int(size.height) + 1000)H-1000Z"
                    group["clip"] = .string(box + clip.path)
                    group["clipRule"] = "evenodd"
                    length += box.utf8.count
                } else {
                    group["clip"] = .string(clip.path)
                }
                length += clip.path.utf8.count
                node = .object(group)
            }
            children.append(node)
        }
        // The path data of a drawing is limited (specs/format/wireframes.md#drawings, rule 7).
        guard let tone, !children.isEmpty, length <= 10_000 else { return nil }
        let vector: JSONValue = [
            "width": .number(r1(size.width)), "height": .number(r1(size.height)),
            "tint": .string(tone.hex), "children": .array(children),
        ]
        return Picture(vector: vector, tone: tone)
    }

    /// The pairs of a list such as `(CTM [1 0; 0 1; 0 0]) (path "…")`, each name once.
    private static func pairs(_ items: [DrawnText.Part]) -> [String: String]? {
        var out: [String: String] = [:]
        for item in items {
            guard let pair = item.list, pair.count == 2, let key = pair[0].word, let value = pair[1].word,
                  out.updateValue(value, forKey: key) == nil else { return nil }
        }
        return out
    }

    /// Where a path is drawn: its own transform, then the drawing's matrix. Nil for one not understood.
    private static func placement(_ values: [String: String]) -> CGAffineTransform? {
        var placed = CGAffineTransform.identity
        if let transform = values["transform"] {
            guard let own = DrawnPaths.transform(transform) else { return nil }
            placed = own
        }
        if let matrix = values["CTM"] {
            guard let numbers = DrawnText.numbers(in: matrix), numbers.count == 6 else { return nil }
            placed = placed.concatenating(CGAffineTransform(
                a: numbers[0], b: numbers[1], c: numbers[2], d: numbers[3], tx: numbers[4], ty: numbers[5]
            ))
        }
        return placed
    }

    /// `translate(x, y)`, `scale(x, y)` or `matrix(a, b, c, d, e, f)`.
    static func transform(_ text: String) -> CGAffineTransform? {
        guard let open = text.firstIndex(of: "("), text.hasSuffix(")"),
              let numbers = DrawnText.numbers(in: String(text[text.index(after: open)...].dropLast())) else { return nil }
        switch (text[..<open], numbers.count) {
        case ("translate", 2): return CGAffineTransform(translationX: numbers[0], y: numbers[1])
        case ("translate", 1): return CGAffineTransform(translationX: numbers[0], y: 0)
        case ("scale", 2): return CGAffineTransform(scaleX: numbers[0], y: numbers[1])
        case ("scale", 1): return CGAffineTransform(scaleX: numbers[0], y: numbers[0])
        case ("matrix", 6):
            return CGAffineTransform(a: numbers[0], b: numbers[1], c: numbers[2], d: numbers[3], tx: numbers[4], ty: numbers[5])
        default: return nil
        }
    }

    /// SVG path data for a path the description writes as numbers each followed by an operator:
    /// `x y m`, `x y l`, `x1 y1 x2 y2 x y c`, `x1 y1 x y q` and `h`.
    static func pathData(_ text: String, placed: CGAffineTransform?) -> String? {
        guard let placed else { return nil }
        let path = CGMutablePath()
        var numbers: [CGFloat] = []
        var started = false
        for word in text.split(separator: " ") {
            if let number = Double(word), number.isFinite {
                numbers.append(CGFloat(number))
                continue
            }
            switch (word, numbers.count) {
            case ("m", 2):
                path.move(to: CGPoint(x: numbers[0], y: numbers[1]), transform: placed)
                started = true
            case ("l", 2) where started:
                path.addLine(to: CGPoint(x: numbers[0], y: numbers[1]), transform: placed)
            case ("c", 6) where started:
                path.addCurve(
                    to: CGPoint(x: numbers[4], y: numbers[5]), control1: CGPoint(x: numbers[0], y: numbers[1]),
                    control2: CGPoint(x: numbers[2], y: numbers[3]), transform: placed
                )
            case ("q", 4) where started:
                path.addQuadCurve(to: CGPoint(x: numbers[2], y: numbers[3]), control: CGPoint(x: numbers[0], y: numbers[1]), transform: placed)
            case ("h", 0) where started:
                path.closeSubpath()
            default:
                return nil
            }
            numbers.removeAll(keepingCapacity: true)
        }
        guard numbers.isEmpty, !path.isEmpty else { return nil }
        return Pictures.pathData(path)
    }
}
