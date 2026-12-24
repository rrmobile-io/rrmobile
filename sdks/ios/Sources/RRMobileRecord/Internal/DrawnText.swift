import CoreText
import UIKit

/// Reads a text that SwiftUI hands to its renderer as a drawing, which it does for a text in a style
/// that takes its color from what is behind it, such as any text over a material
/// (specs/platforms/ios.md#text, rules 10 to 15).
///
/// The drawing is an object of the renderer's, and the SDK asks it for one thing only: its
/// `debugDescription`, which every object has. The description lists what the drawing draws: for a text,
/// the font, the names of the glyphs and where each one is. Nothing here is a promise of Apple's, so
/// whatever is not understood, down to one word, gives nil, and the drawing stays a placeholder.
enum DrawnText {
    /// A drawing whose description is longer than this is not a text, and is not asked again.
    static let longest = 64_000

    // MARK: The description

    /// One part of a description: a list in round brackets, or a word, a text in quotes or a row of
    /// numbers in square brackets.
    indirect enum Part: Equatable {
        case list([Part])
        case word(String)

        var word: String? {
            if case .word(let word) = self { return word }
            return nil
        }

        var list: [Part]? {
            if case .list(let list) = self { return list }
            return nil
        }

        /// The first word of a list, which says what the list is.
        var name: String? { list?.first?.word }
    }

    /// The description as lists, or nil when it is not one list from its first character to its last.
    static func parts(of description: String) -> Part? {
        var at = description.unicodeScalars.makeIterator()
        var next = at.next()
        func skipSpace() {
            while let scalar = next, scalar.properties.isWhitespace { next = at.next() }
        }
        func until(_ end: Unicode.Scalar) -> String? {
            var out = String.UnicodeScalarView()
            next = at.next()
            while let scalar = next, scalar != end {
                out.append(scalar)
                next = at.next()
            }
            guard next == end else { return nil }
            next = at.next()
            return String(out)
        }
        func part(depth: Int) -> Part? {
            skipSpace()
            guard let scalar = next, depth < 32 else { return nil }
            switch scalar {
            case "(":
                next = at.next()
                var items: [Part] = []
                while true {
                    skipSpace()
                    guard let scalar = next else { return nil }
                    if scalar == ")" {
                        next = at.next()
                        return .list(items)
                    }
                    guard let item = part(depth: depth + 1) else { return nil }
                    items.append(item)
                }
            case ")":
                return nil
            case "\"":
                return until("\"").map(Part.word)
            case "[":
                return until("]").map(Part.word)
            default:
                var out = String.UnicodeScalarView()
                while let scalar = next, !scalar.properties.isWhitespace, scalar != "(", scalar != ")" {
                    out.append(scalar)
                    next = at.next()
                }
                return .word(String(out))
            }
        }
        guard let whole = part(depth: 0) else { return nil }
        skipSpace()
        return next == nil ? whole : nil
    }

    /// The numbers in a text such as `17 0; 0 -17; 0 16.3333` or `rgb(1, 1, 1)`, or nil when a word
    /// among them is not a number.
    static func numbers(in text: String) -> [CGFloat]? {
        var out: [CGFloat] = []
        for word in text.split(whereSeparator: { $0 == " " || $0 == ";" || $0 == "," }) {
            guard let number = Double(word), number.isFinite else { return nil }
            out.append(CGFloat(number))
        }
        return out
    }

    /// A row of glyphs in one font, as the description lists it.
    struct Run: Equatable {
        var font: String
        var size: CGFloat
        /// Where the first glyph starts, and the line it stands on.
        var x: CGFloat
        var baseline: CGFloat
        var glyphs: [String]
        /// Where each glyph starts, counted from `x` in points.
        var offsets: [CGFloat]
        var color: Tone
    }

    /// A line drawn under a text or through it.
    struct Stroke: Equatable {
        var from: CGFloat
        var to: CGFloat
        var y: CGFloat
    }

    /// A color as four numbers from 0 to 1.
    struct Tone: Hashable {
        var red: CGFloat
        var green: CGFloat
        var blue: CGFloat
        var alpha: CGFloat

        static let white = Tone(red: 1, green: 1, blue: 1, alpha: 1)

        var hex: String { Colors.hex(red: red, green: green, blue: blue, alpha: alpha) }
        var color: UIColor { UIColor(red: red, green: green, blue: blue, alpha: alpha) }
    }

    /// What a description draws, when it draws glyphs and lines under or through them and nothing else.
    static func drawn(_ description: String) -> (runs: [Run], strokes: [Stroke])? {
        guard description.utf8.count <= longest, let root = parts(of: description),
              let top = root.list, top.count == 2, top[0].word == "display-list",
              let layer = top[1].list, layer.count == 2, layer[0].word == "layer",
              let contents = layer[1].list, contents.first?.word == "contents" else { return nil }
        var runs: [Run] = []
        var strokes: [Stroke] = []
        for draw in contents.dropFirst() {
            guard let items = draw.list, items.first?.word == "draw" else { return nil }
            var values: [String: String] = [:]
            for item in items.dropFirst() {
                guard let pair = item.list, pair.count == 2, let key = pair[0].word, let value = pair[1].word,
                      values.updateValue(value, forKey: key) == nil else { return nil }
            }
            // The glyphs or the line are placed by six numbers: a size, turned over, and a place.
            guard let matrix = values.removeValue(forKey: "CTM").flatMap(numbers), matrix.count == 6,
                  matrix[0] > 0, matrix[1] == 0, matrix[2] == 0, matrix[3] == -matrix[0],
                  let color = values.removeValue(forKey: "color").flatMap(tone) else { return nil }
            var shown = color
            if let alpha = values.removeValue(forKey: "alpha") {
                guard let number = numbers(in: alpha), number.count == 1 else { return nil }
                // Glyphs that are not drawn at all hold the place of an emoji, which is drawn as a picture.
                // They are recorded in the color of the text.
                if number[0] > 0 { shown.alpha *= number[0] }
            }
            if let path = values.removeValue(forKey: "stroked-path") {
                // A line from left to right: `0 18.8 m 45 18.8 l`.
                let words = path.split(separator: " ").map(String.init)
                guard words.count == 6, words[2] == "m", words[5] == "l", matrix[0] == 1,
                      let from = numbers(in: words[0] + " " + words[1]), let to = numbers(in: words[3] + " " + words[4]),
                      from[1] == to[1], Set(values.keys).isSubset(of: ["transform", "line-width"]) else { return nil }
                strokes.append(Stroke(from: matrix[4] + min(from[0], to[0]), to: matrix[4] + max(from[0], to[0]), y: from[1]))
                continue
            }
            guard let font = values.removeValue(forKey: "font"), font.hasPrefix("name("), font.hasSuffix(")"),
                  let names = values.removeValue(forKey: "glyphs"),
                  let places = values.removeValue(forKey: "positions").flatMap(numbers),
                  Set(values.keys).isSubset(of: ["rendering-style"]) else { return nil }
            let glyphs = names.split(separator: " ").map(String.init)
            guard !glyphs.isEmpty, places.count == 2 * glyphs.count, glyphs.allSatisfy({ $0.hasPrefix("\\") && $0.count > 1 }) else { return nil }
            var offsets: [CGFloat] = []
            for index in glyphs.indices {
                // Every glyph stands on the line.
                guard places[2 * index + 1] == 0 else { return nil }
                offsets.append(places[2 * index] * matrix[0])
            }
            runs.append(Run(
                font: String(font.dropFirst(5).dropLast()), size: matrix[0], x: matrix[4], baseline: matrix[5],
                glyphs: glyphs.map { String($0.dropFirst()) }, offsets: offsets, color: shown
            ))
        }
        return runs.isEmpty ? nil : (runs, strokes)
    }

    /// `rgb(1, 1, 1)` or `rgba(1, 1, 1, 0.5)`.
    static func tone(_ text: String) -> Tone? {
        guard text.hasPrefix("rgb"), text.hasSuffix(")"), let open = text.firstIndex(of: "("),
              let parts = numbers(in: String(text[text.index(after: open)...].dropLast())), parts.count == 3 || parts.count == 4 else { return nil }
        return Tone(red: parts[0], green: parts[1], blue: parts[2], alpha: parts.count == 4 ? parts[3] : 1)
    }

    // MARK: Fonts

    /// The weights of the system font, as the number its name carries for each, and the weight UIKit calls it.
    static let weights: [(number: CGFloat, weight: UIFont.Weight)] = [
        (30, .ultraLight), (100, .thin), (274, .light), (400, .regular), (510, .medium),
        (590, .semibold), (700, .bold), (860, .heavy), (1000, .black),
    ]

    /// The words a font's name says its weight with, when it carries no number.
    static let weightWords: [(word: String, weight: UIFont.Weight)] = [
        ("Ultralight", .ultraLight), ("Thin", .thin), ("Light", .light), ("Medium", .medium),
        ("Semibold", .semibold), ("Bold", .bold), ("Heavy", .heavy), ("Black", .black),
    ]

    /// The font a description names. The system font is named by a name of its own, which says its
    /// design and its weight, such as `.SFUI-Regular_wdth_opsz110000_GRAD_wght24E0000`: the weight is
    /// the number after `wght`, in 65,536ths. Another font of the system's is one it falls back to for a
    /// script the system font does not have. Any other name is the name an app asks for the font with.
    static func font(named name: String, size: CGFloat) -> UIFont? {
        guard name.hasPrefix(".") else { return UIFont(name: name, size: size) }
        guard name.hasPrefix(".SFUI") || name.hasPrefix(".SFNS") || name.hasPrefix(".NewYork") else { return fallback(named: name, size: size) }
        var weight = UIFont.Weight.regular
        if let range = name.range(of: "wght"),
           case let digits = name[range.upperBound...].prefix(while: \.isHexDigit), !digits.isEmpty, let fixed = Int(digits, radix: 16) {
            let number = CGFloat(fixed) / 65536
            weight = weights.min { abs($0.number - number) < abs($1.number - number) }?.weight ?? .regular
        } else if let style = name.split(separator: "-").dropFirst().first,
                  let word = weightWords.first(where: { style.hasPrefix($0.word) }) {
            weight = word.weight
        }
        var font = UIFont.systemFont(ofSize: size, weight: weight)
        let design: UIFontDescriptor.SystemDesign? = name.hasPrefix(".NewYork") ? .serif
            : name.contains("Mono") ? .monospaced : name.contains("Rounded") ? .rounded : nil
        if let design, let descriptor = font.fontDescriptor.withDesign(design) { font = UIFont(descriptor: descriptor, size: size) }
        if name.contains("Italic"), let descriptor = font.fontDescriptor.withSymbolicTraits(font.fontDescriptor.symbolicTraits.union(.traitItalic)) {
            font = UIFont(descriptor: descriptor, size: size)
        }
        return font
    }

    /// A character of each script the SDK reads that the system font has no glyphs for. Core Text says
    /// which font iOS falls back to for it.
    static let fallbackSamples = ["中", "あ", "한", "😀"]

    /// The fonts iOS falls back to, by name.
    private static var fallbacks: [String: CTFont]?

    private static func fallback(named name: String, size: CGFloat) -> UIFont? {
        if fallbacks == nil {
            var found: [String: CTFont] = [:]
            let base = UIFont.systemFont(ofSize: 17) as CTFont
            for sample in fallbackSamples {
                let font = CTFontCreateForString(base, sample as CFString, CFRange(location: 0, length: sample.utf16.count))
                found[CTFontCopyPostScriptName(font) as String] = font
            }
            fallbacks = found
        }
        guard let font = fallbacks?[name] else { return nil }
        return CTFontCreateCopyWithAttributes(font, size, nil, nil) as UIFont
    }

    // MARK: Glyphs

    /// The character each glyph of a font stands for, where one character alone gives the glyph.
    private static var characters: [String: [CGGlyph: UniChar]] = [:]

    private static func characters(of font: CTFont, key: String) -> [CGGlyph: UniChar] {
        if let known = characters[key] { return known }
        // Every character that fits one unit of UTF-16. The halves of a pair are no characters.
        var units: [UniChar] = Array(0x20...0xD7FF) + Array(0xE000...0xFFFD)
        var glyphs = [CGGlyph](repeating: 0, count: units.count)
        CTFontGetGlyphsForCharacters(font, &units, &glyphs, units.count)
        var map: [CGGlyph: UniChar] = [:]
        // Where two characters give one glyph the first is kept: a space, and not a space that does not
        // break. A character that stands in for another is kept only when nothing else gives the glyph:
        // the letter mu and not the micro sign, the character for "day" and not the radical it is made of.
        for standsIn in [true, false] {
            for index in units.indices.reversed() where glyphs[index] != 0 && isStandIn(units[index]) == standsIn {
                map[glyphs[index]] = units[index]
            }
        }
        if characters.count > 64 { characters.removeAll() }
        characters[key] = map
        return map
    }

    /// The micro sign, the radicals of Chinese characters, and the characters kept for old encodings.
    static func isStandIn(_ unit: UniChar) -> Bool {
        unit == 0x00B5 || (0x2E80...0x2FDF).contains(unit) || (0xF900...0xFAFF).contains(unit)
    }

    /// The character a glyph's name stands for, and the glyph. A name is one of:
    /// - `uni0041` or `u1F600`, which says the character itself;
    /// - `gid208`, the number of the glyph in a font whose glyphs have no names;
    /// - a name of the font's own, such as `eacute` or `Pe.cyrl`.
    ///
    /// A name with an ending, such as `C.sc` for a small capital, that the font gives no character for is
    /// read without its ending.
    static func character(named name: String, in font: CTFont, key: String) -> (character: Unicode.Scalar, glyph: CGGlyph)? {
        let base = name.split(separator: ".", omittingEmptySubsequences: false).first.map(String.init) ?? name
        for prefix in ["uni", "u"] where base.hasPrefix(prefix) {
            let digits = base.dropFirst(prefix.count)
            let fits = prefix == "uni" ? digits.count == 4 : (4...6).contains(digits.count)
            if fits, digits.allSatisfy({ $0.isHexDigit && !$0.isLowercase }), let value = UInt32(digits, radix: 16), let scalar = Unicode.Scalar(value) {
                return (scalar, CTFontGetGlyphWithName(font, name as CFString))
            }
        }
        let map = characters(of: font, key: key)
        if name.hasPrefix("gid"), let number = UInt16(name.dropFirst(3)) {
            return map[number].flatMap { Unicode.Scalar($0) }.map { ($0, number) }
        }
        for candidate in name == base ? [name] : [name, base] where !candidate.isEmpty {
            let glyph = CTFontGetGlyphWithName(font, candidate as CFString)
            if glyph != 0, let unit = map[glyph], let scalar = Unicode.Scalar(unit) {
                return (scalar, candidate == name ? glyph : CTFontGetGlyphWithName(font, name as CFString))
            }
        }
        return nil
    }

    /// True for a character of a script whose glyphs are drawn one after the other, in the order of the
    /// text: Latin, Greek, Cyrillic, Armenian and Georgian, signs and symbols, Chinese, Japanese and
    /// Korean, and emoji. A script that is written from right to left, or that joins or reorders its
    /// letters, is not read: the order of its glyphs is not the order of its text.
    static func isRead(_ scalar: Unicode.Scalar) -> Bool {
        switch scalar.value {
        case 0x0020...0x007E, 0x00A0...0x02FF, 0x0370...0x058F, 0x10A0...0x10FF, 0x1E00...0x2BFF,
             0x2E80...0x9FFF, 0xAC00...0xD7AF, 0xF900...0xFAFF, 0xFF00...0xFFEF, 0x1F000...0x1FAFF, 0x20000...0x3FFFF:
            return true
        default:
            return false
        }
    }

    // MARK: The text

    /// A text as a drawing showed it.
    struct Read {
        var string: NSAttributedString
        /// Where each line after the first begins.
        var lineBreaks: [Int]
        /// The side its lines sit on, when it has two lines or more that say: `left`, `right` or `center`.
        var side: String?
    }

    /// The text a description draws. `tint` gives the color that is seen for the color a glyph is drawn in.
    static func read(_ description: String, tint: (Tone) -> Tone) -> Read? {
        guard let (runs, strokes) = drawn(description) else { return nil }
        let out = NSMutableAttributedString()
        var lineBreaks: [Int] = []
        var baseline = runs[0].baseline
        // Where each line starts and ends, without the space at its end.
        var edges: [(left: CGFloat, right: CGFloat)] = []
        var edge: (left: CGFloat, right: CGFloat)?
        // Where each character starts, to find those a line was drawn under or through.
        var places: [(x: CGFloat, baseline: CGFloat)] = []
        for run in runs {
            guard let font = font(named: run.font, size: run.size) else { return nil }
            if abs(run.baseline - baseline) > 0.5 {
                // The next line. A line that the text itself ended, and not its box, ends in a line break.
                guard run.baseline > baseline else { return nil }
                if let last = out.string.unicodeScalars.last, !last.properties.isWhitespace, last != "-", last != "\u{2010}", last != "\u{2013}", last != "\u{2014}" {
                    out.append(NSAttributedString(string: "\n", attributes: out.attributes(at: out.length - 1, effectiveRange: nil)))
                    places.append((.infinity, baseline))
                }
                lineBreaks.append(out.length)
                baseline = run.baseline
                if let edge { edges.append(edge) }
                edge = nil
            }
            var text = String.UnicodeScalarView()
            // How much further each glyph stands from the one before it than the font places it.
            var wider: [CGFloat] = []
            for (index, name) in run.glyphs.enumerated() {
                guard let found = character(named: name, in: font as CTFont, key: run.font), isRead(found.character) else { return nil }
                text.append(found.character)
                let x = run.x + run.offsets[index]
                for _ in 0..<String(found.character).utf16.count { places.append((x, baseline)) }
                var glyph = found.glyph
                let advance = glyph == 0 ? nil : CGFloat(CTFontGetAdvancesForGlyphs(font as CTFont, .horizontal, &glyph, nil, 1))
                if let advance, index + 1 < run.offsets.count { wider.append(run.offsets[index + 1] - run.offsets[index] - advance) }
                guard !found.character.properties.isWhitespace else { continue }
                edge = (min(edge?.left ?? x, x), max(edge?.right ?? x, x + (advance ?? 0)))
            }
            var attributes: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: tint(run.color).color]
            // Letter spacing the app set moves every glyph by as much. The middle one of the distances is
            // taken, which two letters that the font itself moves together do not change, and only a
            // point or more: the system font is set a little tighter or wider at each size by itself.
            if wider.count >= 2, case let middle = wider.sorted()[wider.count / 2], abs(middle) >= 1 {
                attributes[.kern] = (middle * 10).rounded() / 10
            }
            out.append(NSAttributedString(string: String(text), attributes: attributes))
        }
        if let edge { edges.append(edge) }
        guard out.length == places.count else { return nil }

        for stroke in strokes {
            // The line belongs to the nearest line of text: under it, or through it.
            guard let near = places.map(\.baseline).min(by: { abs($0 - stroke.y) < abs($1 - stroke.y) }) else { return nil }
            let key: NSAttributedString.Key = stroke.y > near ? .underlineStyle : .strikethroughStyle
            for (index, place) in places.enumerated() where place.baseline == near && place.x >= stroke.from - 0.5 && place.x < stroke.to {
                out.addAttribute(key, value: NSUnderlineStyle.single.rawValue, range: NSRange(location: index, length: 1))
            }
        }

        // Two lines or more say which side they sit on: the side, or the middle, that they share.
        var side: String?
        if edges.count > 1, let first = edges.first {
            let near: CGFloat = 1.5
            let left = edges.allSatisfy { abs($0.left - first.left) < near }
            let right = edges.allSatisfy { abs($0.right - first.right) < near }
            let middle = edges.allSatisfy { abs(($0.left + $0.right) - (first.left + first.right)) < 2 * near }
            side = left && right ? nil : left ? "left" : right ? "right" : middle ? "center" : nil
        }
        return Read(string: out, lineBreaks: lineBreaks, side: side)
    }

    // MARK: Color

    /// What SwiftUI does to the color of what it draws inside an effect.
    enum Filter: Hashable {
        /// Every part of the color is multiplied.
        case multiply(Tone)
        /// The color is made from what is behind, with a matrix of four rows of five numbers.
        case vibrant([CGFloat])
    }

    /// The color that is seen for `tone` inside `filters`, from the outside in. `dark` says what is
    /// behind when the color is made from it: black in the dark appearance, white in the light one. The
    /// SDK does not read what really is behind.
    static func tinted(_ tone: Tone, by filters: [Filter], dark: Bool) -> Tone {
        var out = tone
        for filter in filters.reversed() {
            switch filter {
            case .multiply(let by):
                out = Tone(red: out.red * by.red, green: out.green * by.green, blue: out.blue * by.blue, alpha: out.alpha * by.alpha)
            case .vibrant(let matrix):
                guard matrix.count == 20 else { continue }
                let behind: [CGFloat] = dark ? [0, 0, 0, 1, 1] : [1, 1, 1, 1, 1]
                func row(_ index: Int) -> CGFloat {
                    let sum = (0..<5).reduce(CGFloat(0)) { $0 + matrix[index * 5 + $1] * behind[$1] }
                    return sum.isFinite ? min(max(sum, 0), 1) : 0
                }
                out = Tone(red: row(0), green: row(1), blue: row(2), alpha: out.alpha * row(3))
            }
        }
        return out
    }
}
